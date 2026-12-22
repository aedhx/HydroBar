//
//  SyncCoordinator.swift
//  HydroBar
//
//  Cycle de vie de la synchro (spec § 5.3) : barrière, démarrage, première
//  synchro, changements locaux, réception, erreurs, comptes, interrupteur.
//  Le moteur est derrière `SyncEngineDriving`, l'app derrière `SyncHost`.
//

import CloudKit
import Combine
import Foundation

/// Ce que la synchro demande à l'app. `HydrationManager` s'y conforme (Task 8).
///
/// Le coordinateur appelle l'hôte sur le fil principal seulement :
/// `SettingsSyncStore.applyRemote` l'exige (`dispatchPrecondition`).
protocol SyncHost: AnyObject {
    var syncLog: IntakeLog { get }
    var settingsSync: SettingsSyncStore { get }
    var journalChanges: AnyPublisher<HydrationStore.Change, Never> { get }
    /// Faux tant que le fichier du journal ne se lit pas : `syncLog` est vide
    /// sans l'être vraiment, rien ne démarre.
    var isJournalAvailable: Bool { get }
    /// Le journal vient de redevenir lisible : la synchro peut démarrer.
    var journalBecameAvailable: AnyPublisher<Void, Never> { get }
    /// Applique un lot fusionné : journal, réglages (`settingsSync.applyRemote`)
    /// et effets (spec § 5.4).
    func applyRemoteSync(_ outcome: SyncMerge.Outcome)
    /// Appelé juste après `applyRemoteSync` quand le lot portait des réglages.
    /// Ils ont été écrits directement dans UserDefaults : ni les `didSet` des
    /// `@AppStorage` ni ce qui en dépend (touches lues depuis leur JSON,
    /// rappels) n'ont suivi. L'hôte les relit et replanifie ici, sinon le
    /// prochain enregistrement local écraserait la valeur reçue.
    func remoteSettingsDidChange()
    /// Sauvegarde JSON complète avant la première synchro ; `false` si elle échoue.
    func writeSyncBackup() -> Bool
    /// Copie du journal avant qu'une réception n'en retire un total v1 en
    /// double ; `false` si elle échoue, et le double reste.
    func keepCopyBeforeDedup() -> Bool
}

@MainActor
final class SyncCoordinator: ObservableObject {
    struct Gate: Equatable {
        /// `HBCloudKitEnabled` vaut `YES` : le build est signé, avec ses entitlements.
        var cloudKitAvailable: Bool
        /// `-HBSync off` (Debug) ou tests.
        var forcedOff: Bool
        var entitlementUnlocked = SyncEntitlement.isUnlocked

        var allowsSync: Bool { cloudKitAvailable && !forcedOff && entitlementUnlocked }
    }

    static let fetchThrottle: TimeInterval = 30

    @Published private(set) var state: SyncState
    @Published private(set) var isEnabled: Bool
    /// Un autre compte iCloud attend « Fusionner » ou « Garder séparé ».
    /// La question survit à un relancement (`SyncStateStore.pendingAccountID`).
    @Published private(set) var pendingAccountQuestion: Bool

    let gate: Gate
    private let host: SyncHost
    private let driver: SyncEngineDriving
    private let store: SyncStateStore
    private let now: () -> Date
    private let calendar: () -> Calendar
    private var cancellables: Set<AnyCancellable> = []
    private var isStarting = false
    /// Change à chaque démarrage et à chaque arrêt : un démarrage qui se
    /// réveille d'une attente et ne porte plus le numéro courant abandonne.
    private var runGeneration = 0
    private var fetchAttempted = false
    private var quotaHitThisSession = false
    private var sawNewerSchema = false
    private var lastFetchRequest: Date?
    private var frozenState: SyncState?

    init(host: SyncHost, driver: SyncEngineDriving, store: SyncStateStore, gate: Gate,
         now: @escaping () -> Date = Date.init, calendar: @escaping () -> Calendar = { .current }) {
        self.host = host
        self.driver = driver
        self.store = store
        self.gate = gate
        self.now = now
        self.calendar = calendar
        isEnabled = store.isEnabled
        // Barrière fermée (build non signé, `-HBSync off`, synchro non
        // débloquée) : la question attend, son compte reste noté, et revient
        // au premier lancement où la synchro peut tourner.
        let asksAboutAccount = gate.allowsSync && store.pendingAccountID != nil
        pendingAccountQuestion = asksAboutAccount
        if gate.allowsSync && store.isEnabled {
            state = asksAboutAccount ? .accountChanged
                : store.lastSync.map { .upToDate(lastSync: $0) } ?? .syncing
        } else {
            state = Self.offState(gate: gate, store: store)
        }
        driver.onEvent = { [weak self] event in self?.handle(event) }
        driver.recordProvider = { [weak self] id in self?.makeRecord(for: id) }
        // Dès la création, pas au démarrage : une prise notée avant (widget,
        // notification, intention qui lance l'app) ne doit pas se perdre.
        subscribeToLocalChanges()
    }

    // MARK: - Démarrage

    private var canStart: Bool {
        gate.allowsSync && isEnabled && !driver.isRunning && !isStarting
            && !quotaHitThisSession && !pendingAccountQuestion
    }

    /// Au lancement de l'app : démarre en tâche de fond. `waitForFirstFetch`
    /// peut l'attendre aussitôt.
    func activate() {
        guard canStart else { return markIdle() }
        let generation = beginRun()
        Task { await run(generation) }
    }

    func start() async {
        guard canStart else { return markIdle() }
        await run(beginRun())
    }

    private func beginRun() -> Int {
        isStarting = true
        runGeneration += 1
        return runGeneration
    }

    /// Un arrêt (interrupteur, compte, quota, zone) rend caduc le démarrage
    /// en cours, et en permet un nouveau.
    private func invalidateRun() {
        runGeneration += 1
        isStarting = false
    }

    /// Ce démarrage a-t-il encore lieu d'être, au retour d'une attente ?
    private func isStillWanted(_ generation: Int) -> Bool {
        generation == runGeneration && gate.allowsSync && isEnabled
            && !pendingAccountQuestion && !quotaHitThisSession
    }

    private func markIdle() {
        if !gate.allowsSync || !isEnabled { setState(Self.offState(gate: gate, store: store)) }
    }

    /// L'état d'une synchro coupée : « données iCloud effacées » tant que
    /// l'utilisateur ne l'a pas rallumée après un effacement.
    private static func offState(gate: Gate, store: SyncStateStore) -> SyncState {
        gate.allowsSync && store.cloudDataWasDeleted ? .cloudDataDeleted : .disabled
    }

    private func run(_ generation: Int) async {
        defer { if generation == runGeneration { isStarting = false } }
        guard host.isJournalAvailable else { return setState(.error) }
        guard !host.syncLog.isFromNewerVersion else { return setState(.newerVersionElsewhere) }
        if store.journalWasLost {
            // Tout relire : l'état du moteur dit que cet appareil a déjà tout.
            // Rien ne se perd, les fiches inconnues repartent après la récupération.
            store.clear()
            store.journalWasLost = false
        }
        let status = await driver.accountStatus()
        // Pendant l'attente : interrupteur coupé, question de compte, quota,
        // autre démarrage. Rien ne démarre alors.
        guard isStillWanted(generation) else { return markIdle() }
        switch status {
        case .available:
            break
        case .noAccount, .restricted, .temporarilyUnavailable:
            return setState(.noAccount)
        case .couldNotDetermine:
            return setState(.error)
        @unknown default:
            return setState(.error)
        }
        setState(.syncing)
        if !store.firstSyncDone, !store.backupDone {
            guard host.writeSyncBackup() else { return setState(.error) }
            store.backupDone = true
        }
        driver.start(stateData: store.engineState)
        let waiting = store.takePendingRecordNames()
        driver.enqueueSaves(waiting.map { CKRecord.ID(recordName: $0, zoneID: RecordCodec.zoneID) })
        if store.takePendingOverflow() {
            // La file a débordé : tout repart, connu d'iCloud ou non.
            let all = SyncMapper.allRefs(in: host.syncLog, settingKeys: host.settingsSync.storedKeys)
            driver.enqueueSaves(all.map(RecordCodec.recordID(for:)))
        }
        if !store.firstSyncDone { driver.ensureZone() }
        await syncRound(afterStart: true)
    }

    /// Récupère puis envoie. Après la récupération d'un démarrage, tout ce
    /// qu'iCloud ne connaît pas part : à la première synchro, c'est tout le
    /// journal ; ensuite, un filet pour ce qu'aucun changement n'a annoncé.
    private func syncRound(afterStart: Bool = false) async {
        let generation = runGeneration
        let fetched = await fetch()
        // Arrêté ou relancé pendant la récupération : ce tour n'a plus cours.
        guard driver.isRunning, generation == runGeneration else { return }
        if fetched, afterStart || !store.firstSyncDone {
            uploadUnknownRecords()
            store.firstSyncDone = true
        }
        do {
            try await driver.sendChanges()
        } catch {
            if generation == runGeneration { note(error) }
        }
    }

    private func fetch() async -> Bool {
        defer { fetchAttempted = true }
        let generation = runGeneration
        do {
            try await driver.fetchChanges()
            return true
        } catch {
            // Arrêté pendant la récupération (données effacées, quota,
            // interrupteur) : l'erreur vient de cet arrêt, l'état affiché est
            // déjà le bon.
            if generation == runGeneration { note(error) }
            return false
        }
    }

    /// Les fiches dont iCloud n'a pas de champs système : jamais reçues ni
    /// envoyées. Rien d'autre ne part : un démarrage sans changement n'envoie rien.
    private func uploadUnknownRecords() {
        let known = store.knownRecordNames
        let refs = SyncMapper.allRefs(in: host.syncLog, settingKeys: host.settingsSync.storedKeys)
            .filter { !known.contains($0.recordName) }
        driver.enqueueSaves(refs.map(RecordCodec.recordID(for:)))
    }

    private func note(_ error: Error) {
        switch (error as? CKError)?.code {
        case .networkUnavailable?, .networkFailure?, .serviceUnavailable?, .requestRateLimited?,
             .zoneBusy?, .operationCancelled?:
            // Le moteur réessaie seul ; l'état reste celui de la dernière synchro.
            setState(.upToDate(lastSync: store.lastSync))
        case .quotaExceeded?:
            hitQuota()
        case .notAuthenticated?:
            stopEngine()
            setState(.noAccount)
        case .accountTemporarilyUnavailable?:
            // Compte à revérifier dans Réglages : le moteur réessaie seul
            // quand il redevient disponible. Ce n'est pas une erreur de l'app.
            setState(.noAccount)
        default:
            setState(.error)
        }
    }

    // MARK: - Événements du moteur

    private func handle(_ event: SyncEngineEvent) {
        // Le moteur rappelle hors du fil principal ; `CloudSyncEngine` repasse
        // sur le fil principal avant d'arriver ici.
        dispatchPrecondition(condition: .onQueue(.main))
        // Un moteur arrêté peut encore livrer un dernier événement : il
        // n'écrit plus rien (surtout pas un état après `store.clear()`).
        guard driver.isRunning else { return }
        switch event {
        case .stateUpdate(let data):
            store.engineState = data
        case .accountSignedIn(let user):
            if let known = store.accountID, known != user {
                accountSwitched(to: user)
            } else {
                store.accountID = user
            }
        case .accountSignedOut:
            stopEngine()
            setState(.noAccount)
        case .accountSwitched(let user):
            accountSwitched(to: user)
        case .fetchedRecords(let modified, let deletedIDs):
            receive(modified, deletedIDs: deletedIDs)
        case .zoneDeleted(let reason):
            zoneWasDeleted(reason)
        case .sentRecords(let saved, let failed):
            sent(saved: saved, failed: failed)
        case .willFetch, .willSend:
            setState(.syncing)
        case .didFetch, .didSend:
            markUpToDate()
        }
    }

    private func receive(_ modified: [CKRecord], deletedIDs: [CKRecord.ID]) {
        for record in modified {
            store.setSystemFields(RecordCodec.systemFields(of: record), forRecordName: record.recordID.recordName)
        }
        // Une fiche effacée du serveur (à la main, depuis la console) : l'état
        // local la renvoie, s'il l'a encore.
        for id in deletedIDs {
            store.setSystemFields(nil, forRecordName: id.recordName)
        }
        store.saveSystemFields()
        merge(modified.compactMap(RecordCodec.decode))
        requeue(deletedIDs)
    }

    private func merge(_ records: [SyncRecord]) {
        guard !records.isEmpty else { return }
        let settings = host.settingsSync
        var outcome = SyncMerge.apply(records, to: host.syncLog, settingKeys: SyncedSettings.keys,
                                      localSetting: { settings.syncedValue(forKey: $0) },
                                      keepingCopy: host.keepCopyBeforeDedup)
        outcome.isInitialSync = !store.firstSyncDone
        if outcome.sawNewerSchema {
            sawNewerSchema = true
            setState(.newerVersionElsewhere)
        }
        if outcome.logChanged || !outcome.settings.isEmpty {
            host.applyRemoteSync(outcome)
            if !outcome.settings.isEmpty { host.remoteSettingsDidChange() }
        }
        // Les fiches dont la version locale gagne repartent, construites sur
        // les champs système du serveur qu'on vient de mettre en cache.
        requeue(outcome.staleRemote.map(RecordCodec.recordID(for:)))
    }

    /// Remet des fiches dans la file du moteur ; moteur arrêté (quota), dans
    /// celle de UserDefaults, envoyée au prochain démarrage.
    private func requeue(_ ids: [CKRecord.ID]) {
        guard !ids.isEmpty else { return }
        if driver.isRunning {
            driver.enqueueSaves(ids)
        } else {
            store.addPendingRecordNames(ids.map(\.recordName))
        }
    }

    private func sent(saved: [CKRecord], failed: [FailedRecordSave]) {
        for record in saved {
            store.setSystemFields(RecordCodec.systemFields(of: record), forRecordName: record.recordID.recordName)
        }
        var retry: [CKRecord.ID] = []
        var refetch: [CKRecord.ID] = []
        var serverRecords: [CKRecord] = []
        var overQuota: [CKRecord.ID] = []
        for failure in failed {
            let name = failure.recordID.recordName
            switch failure.code {
            case .serverRecordChanged:
                // Jamais écrasée : la fiche du serveur passe par `SyncMerge`
                // comme une fiche reçue, et la nôtre ne repart que si elle
                // gagne, sur l'étiquette du serveur.
                guard let server = failure.serverRecord else {
                    // Sans la fiche du serveur, renvoyer tout de suite
                    // échouerait encore (même étiquette) : on récupère d'abord.
                    refetch.append(failure.recordID)
                    continue
                }
                store.setSystemFields(RecordCodec.systemFields(of: server), forRecordName: name)
                serverRecords.append(server)
            case .zoneNotFound:
                driver.ensureZone()
                store.setSystemFields(nil, forRecordName: name)
                retry.append(failure.recordID)
            case .unknownItem:
                store.setSystemFields(nil, forRecordName: name)
                retry.append(failure.recordID)
            case .quotaExceeded:
                overQuota.append(failure.recordID)
            default:
                // Réseau, service, limite de débit : le moteur réessaie seul.
                break
            }
        }
        store.saveSystemFields()
        if !overQuota.isEmpty {
            // Moteur arrêté : le reste du lot attend avec ces fiches-là.
            hitQuota()
            store.addPendingRecordNames(overQuota.map(\.recordName))
        }
        merge(serverRecords.compactMap(RecordCodec.decode))
        requeue(retry)
        if !refetch.isEmpty { fetchThenResend(refetch) }
    }

    /// Récupère avant de renvoyer : la récupération met à jour les champs
    /// système (et fusionne la version du serveur). Les fiches attendent dans
    /// UserDefaults, elles survivent donc à un arrêt.
    private func fetchThenResend(_ ids: [CKRecord.ID]) {
        store.addPendingRecordNames(ids.map(\.recordName))
        Task { [weak self] in await self?.fetchThenFlushPending() }
    }

    private func fetchThenFlushPending() async {
        guard driver.isRunning else { return }
        let generation = runGeneration
        guard await fetch(), driver.isRunning, generation == runGeneration else { return }
        driver.enqueueSaves(store.takePendingRecordNames().map { CKRecord.ID(recordName: $0, zoneID: RecordCodec.zoneID) })
    }

    private func hitQuota() {
        quotaHitThisSession = true
        stopEngine()
        setState(.quotaFull)
    }

    private func accountSwitched(to user: String) {
        let backedUp = host.writeSyncBackup()
        stopEngine()
        store.clear()
        // Sans sauvegarde, rien ne va plus loin, comme à la première synchro :
        // `backupDone` reste faux, le prochain démarrage la retente et revoit
        // le changement de compte.
        guard backedUp else { return setState(.error) }
        // La sauvegarde vient d'être écrite : la première synchro du nouveau
        // compte n'en refait pas.
        store.backupDone = true
        store.pendingAccountID = user
        pendingAccountQuestion = true
        setState(.accountChanged)
    }

    /// La zone a disparu du serveur. Le moteur s'arrête tout de suite : rien
    /// de ce qu'il livrerait encore ne compte.
    /// - `deleted` : on repart d'une première synchro, qui renvoie tout.
    /// - `purged`, `encryptedDataReset` : l'utilisateur a effacé ces données ;
    ///   Apple demande de ne pas les renvoyer. La synchro se coupe (comme
    ///   l'interrupteur) et le dit ; les données de l'appareil restent.
    private func zoneWasDeleted(_ reason: ZoneDeletionReason) {
        stopEngine()
        store.clear()
        switch reason {
        case .deleted:
            Task { await start() }
        case .purged, .encryptedDataReset:
            store.cloudDataWasDeleted = true
            switchOff()
        }
    }

    private func markUpToDate() {
        guard driver.isRunning else { return }
        let date = now()
        store.lastSync = date
        setState(.upToDate(lastSync: date))
    }

    private func stopEngine() {
        invalidateRun()
        if driver.isRunning { driver.stop() }
    }

    private func setState(_ new: SyncState) {
        guard frozenState == nil else { return }
        if sawNewerSchema {
            switch new {
            case .syncing, .upToDate: return
            default: break
            }
        }
        state = new
    }

    // MARK: - Changements locaux

    /// Pour toute la vie du coordinateur : `enqueue(refs:)` écarte ce qui
    /// arrive barrière fermée ou synchro coupée.
    private func subscribeToLocalChanges() {
        host.journalChanges
            .sink { [weak self] change in
                Self.onMain { self?.enqueue(change) }
            }
            .store(in: &cancellables)
        host.journalBecameAvailable
            .sink { [weak self] in Self.onMain { self?.journalDidReturn() } }
            .store(in: &cancellables)
        host.settingsSync.onLocalChange = { [weak self] key in
            Self.onMain { self?.enqueue(refs: [.setting(key)]) }
        }
    }

    /// Lancé avant le premier déverrouillage de l'iPhone, `init` a pu lire des
    /// réglages vides : l'interrupteur « actif » par défaut, aucune question de
    /// compte. On les relit avant de démarrer quoi que ce soit.
    private func journalDidReturn() {
        if !store.isEnabled { isEnabled = false }
        if gate.allowsSync, isEnabled, store.pendingAccountID != nil {
            pendingAccountQuestion = true
            setState(.accountChanged)
        }
        activate()
    }

    /// Presque tout arrive du fil principal ; une intention Raccourcis peut
    /// écrire un réglage d'ailleurs.
    private nonisolated static func onMain(_ work: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated(work)
        } else {
            Task { @MainActor in work() }
        }
    }

    private func enqueue(_ change: HydrationStore.Change) {
        let refs = SyncMapper.refs(for: change, calendar: calendar())
            ?? SyncMapper.allRefs(in: host.syncLog, settingKeys: host.settingsSync.storedKeys)
        enqueue(refs: refs)
    }

    private func enqueue(refs: [SyncRecordRef]) {
        guard gate.allowsSync, isEnabled, !refs.isEmpty else { return }
        if driver.isRunning {
            driver.enqueueSaves(refs.map(RecordCodec.recordID(for:)))
        } else if store.firstSyncDone || !store.knownRecordNames.isEmpty {
            store.addPendingRecordNames(refs.map(\.recordName))
        }
        // Rien encore envoyé ni reçu (pas de compte iCloud, par exemple) :
        // rien à noter, la première synchro enverra tout ce qu'iCloud ne
        // connaît pas. Une fiche déjà envoyée, elle, attend dans la file
        // même si la première récupération n'a pas abouti : le filet des
        // fiches inconnues ne la rattraperait pas.
    }

    private func makeRecord(for id: CKRecord.ID) -> CKRecord? {
        let log = host.syncLog
        let settings = host.settingsSync
        guard let ref = SyncMapper.ref(forRecordName: id.recordName, in: log, settingKeys: SyncedSettings.keys),
              let record = SyncMapper.record(for: ref, in: log, setting: { settings.syncedValue(forKey: $0) })
        else { return nil }
        let base = store.systemFields(forRecordName: id.recordName).flatMap(RecordCodec.record(fromSystemFields:))
        return RecordCodec.encode(record, onto: base)
    }

    // MARK: - Actions

    /// Passage au premier plan (iPhone), ouverture du popover (Mac) : au plus
    /// une récupération toutes les 30 s.
    @discardableResult
    func requestFetchIfStale() -> Task<Void, Never>? {
        guard gate.allowsSync, isEnabled else { return nil }
        let current = now()
        if let last = lastFetchRequest, current.timeIntervalSince(last) < Self.fetchThrottle { return nil }
        lastFetchRequest = current
        return Task { await syncNow() }
    }

    /// « Synchroniser maintenant ».
    func syncNow() async {
        if driver.isRunning {
            await syncRound()
        } else {
            await start()
        }
    }

    /// L'interrupteur « Synchroniser avec iCloud ». Coupé : moteur arrêté,
    /// état effacé, données locales et iCloud intactes. Rallumé : nouvelle
    /// première synchro, sans perte grâce aux pierres tombales.
    func setEnabled(_ enabled: Bool) async {
        guard enabled != isEnabled else { return }
        if enabled {
            isEnabled = true
            store.isEnabled = true
            store.cloudDataWasDeleted = false
            await start()
        } else {
            switchOff()
        }
    }

    /// Coupe la synchro : moteur arrêté, état effacé, plus rien de noté.
    private func switchOff() {
        isEnabled = false
        store.isEnabled = false
        stopEngine()
        store.clear()
        // Coupée, la question du nouveau compte n'a plus d'objet : le compte
        // connu reste l'ancien, elle reviendra si la synchro est rallumée.
        store.pendingAccountID = nil
        pendingAccountQuestion = false
        setState(Self.offState(gate: gate, store: store))
    }

    /// Réponse à « Nouveau compte iCloud. Fusionner vos données avec ce compte ? ».
    func resolveNewAccount(merge: Bool) async {
        guard pendingAccountQuestion else { return }
        pendingAccountQuestion = false
        store.accountID = store.pendingAccountID
        store.pendingAccountID = nil
        if merge {
            await start()
        } else {
            await setEnabled(false)
        }
    }

    /// Une synchro démarre ou tourne et n'a pas encore tenté de récupération :
    /// des données d'un autre appareil peuvent arriver. Faux dès que la
    /// barrière est fermée (build non signé, `-HBSync off`) ou la synchro coupée.
    var isAwaitingFirstFetch: Bool {
        !fetchAttempted && (isStarting || driver.isRunning)
    }

    /// Premier lancement de l'iPhone (spec § 7) : attend au plus `timeout` la
    /// première récupération. Rend la main tout de suite si rien ne tourne.
    func waitForFirstFetch(timeout: Duration) async {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: timeout)
        while isAwaitingFirstFetch, clock.now < deadline {
            try? await Task.sleep(for: .milliseconds(100))
        }
    }

    #if DEBUG
    /// `-HBSyncState <nom>` : fige l'état affiché, pour les captures.
    func freezeStateForScreenshots(_ frozen: SyncState) {
        // Comme `switchOff()` : coupée et effacée, l'interrupteur est éteint.
        switch frozen {
        case .disabled, .cloudDataDeleted: isEnabled = false
        default: break
        }
        state = frozen
        frozenState = frozen
    }
    #endif
}

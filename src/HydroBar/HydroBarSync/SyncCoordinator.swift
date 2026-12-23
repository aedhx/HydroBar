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
    let host: SyncHost
    let driver: SyncEngineDriving
    let store: SyncStateStore
    let now: () -> Date
    let calendar: () -> Calendar
    var cancellables: Set<AnyCancellable> = []
    private var isStarting = false
    /// Change à chaque démarrage et à chaque arrêt : un démarrage qui se
    /// réveille d'une attente et ne porte plus le numéro courant abandonne.
    private(set) var runGeneration = 0
    /// Récupérations et envois demandés ici et pas encore rendus. Le moteur en
    /// annonce la fin avant que l'appel ne dise s'ils ont réussi : aucune date
    /// n'est posée d'ici là.
    var callsInFlight = 0
    /// Dernière récupération ratée : tant qu'une autre n'a pas réussi, un envoi
    /// réussi ne suffit pas à se dire à jour.
    var fetchFailure: CKError.Code?
    /// La dernière récupération a réussi, preuve à l'appui : notre appel est
    /// revenu sans erreur, ou le moteur a annoncé `zoneFetched`.
    var fetchIsProven = false
    /// Échecs annoncés pour notre zone : un appel sait ainsi si l'un d'eux est
    /// arrivé pendant qu'il attendait.
    var zoneFetchFailures = 0
    /// Une récupération lancée par le moteur est en cours.
    var engineIsFetching = false
    /// De même pour l'envoi : des fiches attendent que le moteur réessaie.
    var sendFailure: CKError.Code?
    /// La zone n'est pas créée, mais elle peut l'être bientôt (réseau) : les
    /// fiches attendent `zoneSaved`.
    var zoneSaveFailure: CKError.Code?
    /// Fiches remises dans la file du moteur, sans réponse d'iCloud depuis :
    /// tant qu'il en reste, rien ne se date.
    var resending: Set<String> = []
    /// Fiches déjà renvoyées une fois tout de suite, sans succès depuis.
    var resentOnce: Set<String> = []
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
                : store.hasRefusals ? .error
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
        // La réponse d'un autre lancement ne vaut plus : `run` la relit, et une
        // touche du widget lue d'ici là attend au lieu de devenir de l'eau.
        store.accountIsMissing = false
        newGeneration()
        return runGeneration
    }

    /// Un arrêt (interrupteur, compte, quota, zone) rend caduc le démarrage
    /// en cours, et en permet un nouveau.
    private func invalidateRun() {
        newGeneration()
        isStarting = false
    }

    private func newGeneration() {
        runGeneration += 1
        callsInFlight = 0
        engineIsFetching = false
        zoneSaveFailure = nil
        resending = []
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
        let status = await driver.accountStatus()
        // Pendant l'attente : interrupteur coupé, question de compte, quota,
        // autre démarrage. Rien ne démarre alors.
        guard isStillWanted(generation) else { return markIdle() }
        switch status {
        case .available:
            store.accountIsMissing = false
        case .noAccount, .restricted:
            store.accountIsMissing = true
            return setState(.noAccount)
        case .temporarilyUnavailable:
            return setState(.noAccount)
        case .couldNotDetermine:
            return setState(.error)
        @unknown default:
            return setState(.error)
        }
        if store.journalWasLost {
            // Tout relire : l'état du moteur dit que cet appareil a déjà tout.
            // Rien ne se perd, les fiches inconnues repartent après la récupération.
            // Pas avant d'avoir un compte : sans lui, rien ne serait relu.
            store.beginRecovery()
        }
        setState(.syncing)
        if !store.firstSyncDone, !store.backupDone {
            guard host.writeSyncBackup() else { return setState(.error) }
            store.backupDone = true
        }
        prepareReread()
        driver.start(stateData: store.engineState)
        let waiting = store.takePendingRecordNames()
        driver.enqueueSaves(waiting.map { CKRecord.ID(recordName: $0, zoneID: RecordCodec.zoneID) })
        resendRefused()
        if !store.firstSyncDone { driver.ensureZone() }
        await syncRound(afterStart: true)
    }

    /// Récupère puis envoie. Après la récupération d'un démarrage, tout ce
    /// qu'iCloud ne connaît pas part : à la première synchro, c'est tout le
    /// journal ; ensuite, un filet pour ce qu'aucun changement n'a annoncé.
    func syncRound(afterStart: Bool = false) async {
        let generation = runGeneration
        let fetched = await fetch()
        // Arrêté ou relancé pendant la récupération : ce tour n'a plus cours.
        guard driver.isRunning, generation == runGeneration else { return }
        if fetched, isRereadDue { return await rereadEverything() }
        if fetched {
            flushWaiting()
            if afterStart || !store.firstSyncDone {
                uploadUnknownRecords()
                store.firstSyncDone = true
            }
        }
        await send()
    }

    /// Dans une tâche : le moteur attend la fin de l'événement en cours. Une
    /// récupération ratée s'arrête là (`fetchFailure`), sans boucle.
    func finishFirstSync() {
        Task { [weak self] in
            guard let self, driver.isRunning, callsInFlight == 0, !store.firstSyncDone || isRereadDue else { return }
            await syncRound()
        }
    }

    /// Un appel resté chez un moteur arrêté ne compte plus : chaque démarrage
    /// et chaque arrêt remettent `callsInFlight` à zéro.
    private func inFlight(_ call: @MainActor () async throws -> Void) async throws {
        let generation = runGeneration
        callsInFlight += 1
        defer { if generation == runGeneration { callsInFlight -= 1 } }
        try await call()
    }

    func fetch() async -> Bool {
        defer { fetchAttempted = true }
        let generation = runGeneration
        let failures = zoneFetchFailures
        do {
            try await inFlight(driver.fetchChanges)
            // Un échec suivi d'une réussite pendant le même appel est une réussite.
            guard generation == runGeneration, failures == zoneFetchFailures || fetchIsProven else { return false }
            fetchSucceeded()
            return true
        } catch {
            // Arrêté pendant la récupération (données effacées, quota,
            // interrupteur) : l'erreur vient de cet arrêt, l'état affiché est
            // déjà le bon.
            if generation == runGeneration {
                fetchFailure = (error as? CKError)?.code ?? .internalError
                note(error)
            }
            return false
        }
    }

    /// Toute la file part : les réponses diront ce qui n'est pas passé.
    private func sendStarts() {
        sendFailure = nil
        resending = []
    }

    private func send() async {
        let generation = runGeneration
        sendStarts()
        do {
            try await inFlight(driver.sendChanges)
        } catch {
            guard generation == runGeneration else { return }
            let code = (error as? CKError)?.code
            // Chaque fiche a déjà eu sa réponse (`sent`) : c'est elle qui compte.
            if code == .partialFailure { return settle() }
            // Une erreur sans nouvel essai n'est pas retenue : une fois réglée,
            // elle ne doit pas rester affichée.
            if let code, SyncSendFailure.of(code) == .engineRetries { sendFailure = code }
            return note(error)
        }
        if generation == runGeneration { settle() }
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
            accountSignedIn(user)
        case .accountSignedOut:
            store.accountIsMissing = true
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
        case .willFetch:
            engineIsFetching = callsInFlight == 0
            // Pendant un de nos appels, notre propre récupération fait foi.
            if engineIsFetching { fetchIsProven = false }
            setState(.syncing)
        case .willSend:
            sendStarts()
            setState(.syncing)
        case .zoneFetchFailed(let code):
            zoneFetchDidFail(code)
        case .zoneFetched:
            fetchSucceeded()
            zoneIsThere()
        case .zoneSaved:
            zoneIsThere()
        case .zoneSaveFailed(let code):
            zoneSaveDidFail(code)
        case .didFetch:
            engineDidFetch()
        case .didSend:
            settle()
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

    func merge(_ records: [SyncRecord]) {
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
        outcome.restamped.forEach(settings.adoptStamp)
        if outcome.logChanged || !outcome.settings.isEmpty {
            host.applyRemoteSync(outcome)
            if !outcome.settings.isEmpty { host.remoteSettingsDidChange() }
        }
        // Les fiches dont la version locale gagne repartent, construites sur
        // les champs système du serveur qu'on vient de mettre en cache.
        requeue(outcome.staleRemote.map(RecordCodec.recordID(for:)))
        forgetRefused(decidedBy: records)
    }

    func hitQuota() {
        quotaHitThisSession = true
        stopEngine()
        setState(.quotaFull)
    }

    private func accountSignedIn(_ user: String) {
        if let known = store.accountID, known != user {
            accountSwitched(to: user)
        } else {
            store.accountID = user
        }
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

    func stopEngine() {
        invalidateRun()
        if driver.isRunning { driver.stop() }
    }

    func setState(_ new: SyncState) {
        guard frozenState == nil else { return }
        if sawNewerSchema {
            switch new {
            case .syncing, .upToDate: return
            default: break
            }
        }
        state = new
    }

    // MARK: - Retour du journal

    /// Lancé avant le premier déverrouillage de l'iPhone, `init` a pu lire des
    /// réglages vides : l'interrupteur « actif » par défaut, aucune question de
    /// compte. On les relit avant de démarrer quoi que ce soit.
    func journalDidReturn() {
        if !store.isEnabled { isEnabled = false }
        if gate.allowsSync, isEnabled, store.pendingAccountID != nil {
            pendingAccountQuestion = true
            setState(.accountChanged)
        }
        activate()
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
        // Pas `syncNow()` : une fiche refusée repartirait à chaque passage.
        return Task {
            if driver.isRunning { await syncRound() } else { await start() }
        }
    }

    /// « Synchroniser maintenant ». Les fiches refusées repartent, et une
    /// synchro arrêtée par un iCloud plein réessaie : de la place a pu se faire.
    func syncNow() async {
        if driver.isRunning {
            resendRefused()
            await syncRound()
        } else {
            quotaHitThisSession = false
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
            quotaHitThisSession = false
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

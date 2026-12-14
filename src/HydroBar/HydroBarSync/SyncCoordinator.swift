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
    @Published private(set) var pendingAccountQuestion = false

    let gate: Gate
    private let host: SyncHost
    private let driver: SyncEngineDriving
    private let store: SyncStateStore
    private let now: () -> Date
    private let calendar: () -> Calendar
    private var cancellables: Set<AnyCancellable> = []
    private var isStarting = false
    private var fetchAttempted = false
    private var quotaHitThisSession = false
    private var sawNewerSchema = false
    private var lastFetchRequest: Date?
    private var pendingAccountID: String?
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
        if gate.allowsSync && store.isEnabled {
            state = store.lastSync.map { .upToDate(lastSync: $0) } ?? .syncing
        } else {
            state = .disabled
        }
        driver.onEvent = { [weak self] event in self?.handle(event) }
        driver.recordProvider = { [weak self] id in self?.makeRecord(for: id) }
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
        isStarting = true
        Task { await run() }
    }

    func start() async {
        guard canStart else { return markIdle() }
        isStarting = true
        await run()
    }

    private func markIdle() {
        if !gate.allowsSync || !isEnabled { setState(.disabled) }
    }

    private func run() async {
        defer { isStarting = false }
        subscribeToLocalChanges()
        guard !host.syncLog.isFromNewerVersion else { return setState(.newerVersionElsewhere) }
        switch await driver.accountStatus() {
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
        if !store.firstSyncDone { driver.ensureZone() }
        await syncRound()
    }

    /// Récupère puis envoie. La première récupération réussie termine la
    /// première synchro : tout ce qu'iCloud ne connaît pas part.
    private func syncRound() async {
        let fetched = await fetch()
        guard driver.isRunning else { return }
        if fetched, !store.firstSyncDone {
            uploadUnknownRecords()
            store.firstSyncDone = true
        }
        do {
            try await driver.sendChanges()
        } catch {
            note(error)
        }
    }

    private func fetch() async -> Bool {
        defer { fetchAttempted = true }
        do {
            try await driver.fetchChanges()
            return true
        } catch {
            note(error)
            return false
        }
    }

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
        default:
            setState(.error)
        }
    }

    // MARK: - Événements du moteur

    private func handle(_ event: SyncEngineEvent) {
        // Le moteur rappelle hors du fil principal ; `CloudSyncEngine` repasse
        // sur le fil principal avant d'arriver ici.
        dispatchPrecondition(condition: .onQueue(.main))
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
        case .zoneDeleted:
            Task { await zoneWasDeleted() }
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
        driver.enqueueSaves(deletedIDs)
    }

    private func merge(_ records: [SyncRecord]) {
        guard !records.isEmpty else { return }
        let settings = host.settingsSync
        let outcome = SyncMerge.apply(records, to: host.syncLog, settingKeys: SyncedSettings.keys,
                                      localSetting: { settings.syncedValue(forKey: $0) })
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
        driver.enqueueSaves(outcome.staleRemote.map(RecordCodec.recordID(for:)))
    }

    private func sent(saved: [CKRecord], failed: [FailedRecordSave]) {
        for record in saved {
            store.setSystemFields(RecordCodec.systemFields(of: record), forRecordName: record.recordID.recordName)
        }
        var retry: [CKRecord.ID] = []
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
                    retry.append(failure.recordID)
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
            store.addPendingRecordNames(overQuota.map(\.recordName))
            return hitQuota()
        }
        merge(serverRecords.compactMap(RecordCodec.decode))
        driver.enqueueSaves(retry)
    }

    private func hitQuota() {
        quotaHitThisSession = true
        stopEngine()
        setState(.quotaFull)
    }

    private func accountSwitched(to user: String) {
        _ = host.writeSyncBackup()
        stopEngine()
        store.clear()
        // La sauvegarde vient d'être écrite : la première synchro du nouveau
        // compte n'en refait pas.
        store.backupDone = true
        pendingAccountID = user
        pendingAccountQuestion = true
        setState(.accountChanged)
    }

    /// L'utilisateur a effacé les données iCloud de l'app. Rien n'est effacé
    /// ici : on repart d'une première synchro, qui renvoie tout.
    private func zoneWasDeleted() async {
        stopEngine()
        store.clear()
        await start()
    }

    private func markUpToDate() {
        guard driver.isRunning else { return }
        let date = now()
        store.lastSync = date
        setState(.upToDate(lastSync: date))
    }

    private func stopEngine() {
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

    private func subscribeToLocalChanges() {
        guard cancellables.isEmpty else { return }
        host.journalChanges
            .sink { [weak self] change in
                Self.onMain { self?.enqueue(change) }
            }
            .store(in: &cancellables)
        host.settingsSync.onLocalChange = { [weak self] key in
            Self.onMain { self?.enqueue(refs: [.setting(key)]) }
        }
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
        } else {
            store.addPendingRecordNames(refs.map(\.recordName))
        }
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
        isEnabled = enabled
        store.isEnabled = enabled
        if enabled {
            await start()
        } else {
            stopEngine()
            store.clear()
            cancellables.removeAll()
            host.settingsSync.onLocalChange = nil
            setState(.disabled)
        }
    }

    /// Réponse à « Nouveau compte iCloud. Fusionner vos données avec ce compte ? ».
    func resolveNewAccount(merge: Bool) async {
        guard pendingAccountQuestion else { return }
        pendingAccountQuestion = false
        store.accountID = pendingAccountID
        pendingAccountID = nil
        if merge {
            await start()
        } else {
            await setEnabled(false)
        }
    }

    /// Premier lancement de l'iPhone (spec § 7) : attend au plus `timeout` la
    /// première récupération. Rend la main tout de suite si rien ne tourne.
    func waitForFirstFetch(timeout: Duration) async {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: timeout)
        while !fetchAttempted, isStarting || driver.isRunning, clock.now < deadline {
            try? await Task.sleep(for: .milliseconds(100))
        }
    }

    #if DEBUG
    /// `-HBSyncState <nom>` : fige l'état affiché, pour les captures.
    func freezeStateForScreenshots(_ frozen: SyncState) {
        state = frozen
        frozenState = frozen
    }
    #endif
}

//
//  SyncTestDoubles.swift
//  HydroBarTests
//
//  Moteur et hôte simulés pour les tests du coordinateur de synchro.
//

import Foundation
import Combine
import CloudKit
@testable import HydroBar

/// L'instant de départ des tests de synchro.
let syncTestEpoch = Date(timeIntervalSince1970: 1_790_000_000)

func syncCKRecord(_ record: SyncRecord) -> CKRecord {
    RecordCodec.encode(record, onto: nil)
}

@MainActor
final class SyncFakeDriver: SyncEngineDriving {
    var onEvent: (@MainActor (SyncEngineEvent) -> Void)?
    var recordProvider: (@MainActor (CKRecord.ID) -> CKRecord?)?
    var status: CKAccountStatus = .available
    /// Ce que le « serveur » livre pendant `fetchChanges`.
    var onFetch: (@MainActor () -> Void)?
    private(set) var isRunning = false
    private(set) var startCount = 0
    /// L'état du moteur remis au dernier démarrage.
    private(set) var startedWithState: Data?
    private(set) var zoneRequests = 0
    private(set) var fetchCount = 0
    private(set) var sendCount = 0
    private(set) var pending: [CKRecord.ID] = []
    var pendingSaves: [CKRecord.ID] { pending }
    /// La file rangée dans l'état du moteur : reprise avec lui, une fois.
    var queueInState: [CKRecord.ID] = []
    /// La vraie implémentation ouvre le conteneur ici : une barrière fermée
    /// ne doit jamais y arriver.
    private(set) var statusChecks = 0
    /// `true` : `accountStatus()` attend `releaseStatus(_:)`, pour agir
    /// pendant le démarrage.
    var holdsStatus = false
    private(set) var heldStatus: CheckedContinuation<CKAccountStatus, Never>?
    /// Erreur levée par la prochaine récupération.
    var fetchError: Error?
    /// Erreur levée par la prochaine récupération, après `onFetch`.
    var errorAfterFetch: Error?

    func accountStatus() async -> CKAccountStatus {
        statusChecks += 1
        guard holdsStatus else { return status }
        return await withCheckedContinuation { heldStatus = $0 }
    }

    func releaseStatus(_ status: CKAccountStatus) {
        let held = heldStatus
        heldStatus = nil
        held?.resume(returning: status)
    }

    func start(stateData: Data?) {
        isRunning = true
        startCount += 1
        startedWithState = stateData
        if stateData != nil { enqueueSaves(queueInState) }
        queueInState = []
    }
    func stop() { isRunning = false; pending.removeAll() }
    func ensureZone() { zoneRequests += 1 }
    func enqueueSaves(_ ids: [CKRecord.ID]) {
        for id in ids where !pending.contains(id) { pending.append(id) }
    }
    /// Le moteur retire de sa file ce qu'il envoie : à vider avant de vérifier
    /// ce qui repart.
    func clearPending() { pending.removeAll() }

    private(set) var batchReductions = 0
    /// `false` : la taille des lots est au plancher.
    var canReduceBatch = true

    func reduceBatchSize() -> Bool {
        guard canReduceBatch else { return false }
        batchReductions += 1
        return true
    }

    /// `true` : la prochaine récupération attend `releaseFetch(throwing:)`.
    var holdsNextFetch = false
    private(set) var heldFetch: CheckedContinuation<Void, Error>?

    func releaseFetch(throwing error: Error) {
        let held = heldFetch
        heldFetch = nil
        held?.resume(throwing: error)
    }

    func fetchChanges() async throws {
        fetchCount += 1
        if holdsNextFetch {
            holdsNextFetch = false
            try await withCheckedThrowingContinuation { heldFetch = $0 }
        }
        if let error = fetchError {
            fetchError = nil
            throw error
        }
        onFetch?()
        // Erreur levée après la livraison, comme une récupération annulée par
        // l'arrêt du moteur.
        if let error = errorAfterFetch {
            errorAfterFetch = nil
            throw error
        }
    }
    /// Ce qui arrive pendant `sendChanges`, puis l'erreur qu'il lève.
    var onSend: (@MainActor () -> Void)?
    var sendError: Error?

    func sendChanges() async throws {
        sendCount += 1
        onSend?()
        if let error = sendError {
            sendError = nil
            throw error
        }
    }
}

/// Laisse tourner les tâches lancées par le coordinateur jusqu'à `condition`
/// (au plus une seconde).
@MainActor
func settleSync(until condition: @MainActor () -> Bool) async {
    for _ in 0..<100 where !condition() {
        try? await Task.sleep(for: .milliseconds(10))
    }
}

final class SyncFakeHost: SyncHost {
    var syncLog = IntakeLog()
    let settingsSync: SettingsSyncStore
    let changes = PassthroughSubject<HydrationStore.Change, Never>()
    var journalChanges: AnyPublisher<HydrationStore.Change, Never> { changes.eraseToAnyPublisher() }
    var isJournalAvailable = true
    let availability = PassthroughSubject<Void, Never>()
    var journalBecameAvailable: AnyPublisher<Void, Never> { availability.eraseToAnyPublisher() }
    let defaults: UserDefaults
    var backupSucceeds = true
    private(set) var backups = 0
    private(set) var applied = 0
    /// Les lots reçus, dans l'ordre.
    private(set) var outcomes: [SyncMerge.Outcome] = []
    private(set) var settingsReloads = 0
    /// Chaque appel à l'hôte se fait sur le fil principal (spec § 6.1).
    private(set) var calledOffMain = false

    init() {
        let name = "HydroBarTests.host.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        settingsSync = SettingsSyncStore(defaults: defaults)
    }

    func applyRemoteSync(_ outcome: SyncMerge.Outcome) {
        if !Thread.isMainThread { calledOffMain = true }
        applied += 1
        outcomes.append(outcome)
        syncLog = outcome.log
        for update in outcome.settings { settingsSync.applyRemote(update) }
    }

    func remoteSettingsDidChange() {
        if !Thread.isMainThread { calledOffMain = true }
        settingsReloads += 1
    }

    func writeSyncBackup() -> Bool {
        backups += 1
        return backupSucceeds
    }

    var dedupCopySucceeds = true
    private(set) var dedupCopies = 0

    func keepCopyBeforeDedup() -> Bool {
        dedupCopies += 1
        return dedupCopySucceeds
    }
}

final class SyncTestClock {
    var now = syncTestEpoch
}

@MainActor
final class SyncHarness {
    let host = SyncFakeHost()
    let driver = SyncFakeDriver()
    let clock = SyncTestClock()
    let defaults: UserDefaults
    let store: SyncStateStore
    let coordinator: SyncCoordinator

    init(gate: SyncCoordinator.Gate = SyncCoordinator.Gate(cloudKitAvailable: true, forcedOff: false)) {
        let name = "HydroBarTests.coordinator.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        store = SyncStateStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true),
                               defaults: defaults)
        let clock = self.clock
        coordinator = SyncCoordinator(host: host, driver: driver, store: store, gate: gate, now: { clock.now })
    }

    func deliver(_ records: [SyncRecord]) {
        driver.onEvent?(.fetchedRecords(modified: records.map(syncCKRecord), deletedIDs: []))
    }
}

// MARK: - Scénarios

/// Une synchro démarrée, avec une prise déjà partie dans la file du moteur.
@MainActor
func startedSync(with event: IntakeEvent) async -> (SyncHarness, CKRecord.ID) {
    let h = SyncHarness()
    h.host.syncLog = IntakeLog(events: [event])
    await h.coordinator.start()
    // Le moteur a pris la fiche : ce qui y revient a été renvoyé.
    h.driver.clearPending()
    return (h, RecordCodec.recordID(for: .intake(event.id)))
}

@MainActor
func refuse(_ h: SyncHarness, _ ids: [CKRecord.ID], _ code: CKError.Code) {
    h.driver.onEvent?(.willSend)
    h.driver.onEvent?(.sentRecords(saved: [], failed: ids.map { FailedRecordSave(recordID: $0, code: code, serverRecord: nil) }))
    h.driver.onEvent?(.didSend)
}

@MainActor
func accept(_ h: SyncHarness, _ event: IntakeEvent) {
    h.driver.onEvent?(.willSend)
    h.driver.onEvent?(.sentRecords(saved: [syncCKRecord(SyncMapper.record(for: event))], failed: []))
    h.driver.onEvent?(.didSend)
}

/// Une récupération lancée par le moteur. `outcome` : ce qu'il dit de notre
/// zone, `nil` s'il n'en dit rien (rien de neuf, ou panne avant la zone).
@MainActor
func engineFetch(_ h: SyncHarness, _ outcome: SyncEngineEvent?) {
    h.driver.onEvent?(.willFetch)
    if let outcome { h.driver.onEvent?(outcome) }
    h.driver.onEvent?(.didFetch)
}

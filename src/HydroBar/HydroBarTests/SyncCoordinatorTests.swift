//
//  SyncCoordinatorTests.swift
//  HydroBarTests
//
//  Le coordinateur derrière un moteur simulé (spec § 9) : démarrage,
//  première synchro, interrupteur, comptes, erreurs.
//

import Testing
import Foundation
import Combine
import CloudKit
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)

private func ck(_ record: SyncRecord) -> CKRecord {
    RecordCodec.encode(record, onto: nil)
}

@MainActor
private final class FakeDriver: SyncEngineDriving {
    var onEvent: (@MainActor (SyncEngineEvent) -> Void)?
    var recordProvider: (@MainActor (CKRecord.ID) -> CKRecord?)?
    var status: CKAccountStatus = .available
    /// Ce que le « serveur » livre pendant `fetchChanges`.
    var onFetch: (@MainActor () -> Void)?
    private(set) var isRunning = false
    private(set) var startCount = 0
    private(set) var zoneRequests = 0
    private(set) var fetchCount = 0
    private(set) var sendCount = 0
    private(set) var pending: [CKRecord.ID] = []
    /// La vraie implémentation ouvre le conteneur ici : une barrière fermée
    /// ne doit jamais y arriver.
    private(set) var statusChecks = 0

    func accountStatus() async -> CKAccountStatus {
        statusChecks += 1
        return status
    }
    func start(stateData: Data?) { isRunning = true; startCount += 1 }
    func stop() { isRunning = false; pending.removeAll() }
    func ensureZone() { zoneRequests += 1 }
    func enqueueSaves(_ ids: [CKRecord.ID]) {
        for id in ids where !pending.contains(id) { pending.append(id) }
    }
    func fetchChanges() async throws { fetchCount += 1; onFetch?() }
    func sendChanges() async throws { sendCount += 1 }
}

private final class FakeHost: SyncHost {
    var syncLog = IntakeLog()
    let settingsSync: SettingsSyncStore
    let changes = PassthroughSubject<HydrationStore.Change, Never>()
    var journalChanges: AnyPublisher<HydrationStore.Change, Never> { changes.eraseToAnyPublisher() }
    let defaults: UserDefaults
    var backupSucceeds = true
    private(set) var backups = 0
    private(set) var applied = 0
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
}

private final class TestClock {
    var now = t0
}

@MainActor
private final class Harness {
    let host = FakeHost()
    let driver = FakeDriver()
    let clock = TestClock()
    let store: SyncStateStore
    let coordinator: SyncCoordinator

    init(gate: SyncCoordinator.Gate = SyncCoordinator.Gate(cloudKitAvailable: true, forcedOff: false)) {
        let name = "HydroBarTests.coordinator.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        store = SyncStateStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true),
                               defaults: defaults)
        let clock = self.clock
        coordinator = SyncCoordinator(host: host, driver: driver, store: store, gate: gate, now: { clock.now })
    }

    func deliver(_ records: [SyncRecord]) {
        driver.onEvent?(.fetchedRecords(modified: records.map(ck), deletedIDs: []))
    }
}

@MainActor @Test func aClosedGateKeepsSyncOff() async {
    for gate in [SyncCoordinator.Gate(cloudKitAvailable: false, forcedOff: false),
                 SyncCoordinator.Gate(cloudKitAvailable: true, forcedOff: true)] {
        let h = Harness(gate: gate)
        await h.coordinator.start()
        #expect(h.coordinator.state == .disabled)
        #expect(h.driver.startCount == 0)
        #expect(h.driver.statusChecks == 0)
    }
}

@MainActor @Test func noICloudAccountPausesWithoutStartingTheEngine() async {
    let h = Harness()
    h.driver.status = .noAccount
    await h.coordinator.start()
    #expect(h.coordinator.state == .noAccount)
    #expect(h.driver.startCount == 0)
    #expect(h.host.backups == 0)
}

@MainActor @Test func aLogFromANewerVersionNeverStartsTheEngine() async {
    let h = Harness()
    h.host.syncLog = IntakeLog.placeholder(forNewerVersion: 4)
    await h.coordinator.start()
    #expect(h.coordinator.state == .newerVersionElsewhere)
    #expect(h.driver.startCount == 0)
}

@MainActor @Test func theFirstSyncBacksUpFetchesThenSendsOnlyWhatICloudLacks() async {
    let h = Harness()
    let mine = IntakeEvent(date: t0, amountMl: 250)
    let shared = IntakeEvent(date: t0.addingTimeInterval(60), amountMl: 330)
    h.host.syncLog.add(mine)
    h.host.syncLog.add(shared)
    // iCloud connaît déjà `shared`, envoyée par l'autre appareil.
    h.driver.onFetch = { [unowned h] in h.deliver([SyncMapper.record(for: shared)]) }
    await h.coordinator.start()
    #expect(h.host.backups == 1)
    #expect(h.driver.startCount == 1)
    #expect(h.driver.zoneRequests == 1)
    #expect(h.driver.pending == [RecordCodec.recordID(for: .intake(mine.id))])
    #expect(h.driver.sendCount == 1)
    #expect(h.store.firstSyncDone)
}

@MainActor @Test func aFailedBackupStopsTheFirstSync() async {
    let h = Harness()
    h.host.backupSucceeds = false
    await h.coordinator.start()
    #expect(h.coordinator.state == .error)
    #expect(h.driver.startCount == 0)
    #expect(!h.store.firstSyncDone)
}

@MainActor @Test func laterLaunchesSkipTheBackupAndTheFullUpload() async {
    let h = Harness()
    h.store.firstSyncDone = true
    h.host.syncLog.add(IntakeEvent(date: t0, amountMl: 250))
    await h.coordinator.start()
    #expect(h.host.backups == 0)
    #expect(h.driver.zoneRequests == 0)
    #expect(h.driver.pending.isEmpty)
    #expect(h.driver.fetchCount == 1)
    #expect(h.driver.sendCount == 1)
}

@MainActor @Test func localChangesAreQueuedAndKeptWhileStopped() async {
    let h = Harness()
    h.store.firstSyncDone = true
    h.driver.status = .noAccount
    await h.coordinator.start()
    let event = IntakeEvent(date: t0, amountMl: 250)
    h.host.changes.send(.added(event))
    #expect(h.driver.pending.isEmpty)

    h.driver.status = .available
    await h.coordinator.start()
    #expect(h.driver.pending.contains(RecordCodec.recordID(for: .intake(event.id))))
    h.host.changes.send(.drinksChanged([DrinkDemo.kombucha]))
    #expect(h.driver.pending.contains(RecordCodec.recordID(for: .drink(DrinkDemo.kombucha.id))))
    h.host.settingsSync.noteLocalWrite("targetMl")
    #expect(h.driver.pending.contains(RecordCodec.recordID(for: .setting("targetMl"))))
}

@MainActor @Test func receivedRecordsReachTheAppAndStaleOnesGoBack() async {
    let h = Harness()
    h.store.firstSyncDone = true
    let alive = IntakeEvent(date: t0, amountMl: 250)
    let deletedHere = IntakeEvent(date: t0, amountMl: 500)
    h.host.syncLog.add(alive)
    h.host.syncLog.add(deletedHere)
    h.host.syncLog.remove(id: deletedHere.id, at: t0.addingTimeInterval(5))
    h.driver.onFetch = { [unowned h] in
        h.deliver([SyncMapper.tombstone(id: alive.id, deletedAt: t0.addingTimeInterval(9)),
                   SyncMapper.record(for: deletedHere)])
    }
    await h.coordinator.start()
    #expect(h.host.syncLog.events.isEmpty)
    #expect(h.host.applied == 1)
    #expect(h.driver.pending == [RecordCodec.recordID(for: .intake(deletedHere.id))])
    #expect(h.store.systemFields(forRecordName: alive.id.uuidString) != nil)
}

@MainActor @Test func aServerConflictKeepsTheNewestAndResends() async {
    let h = Harness()
    h.store.firstSyncDone = true
    h.host.syncLog.setGoal(2200, on: t0, calendar: .current, setAt: t0.addingTimeInterval(120))
    let key = IntakeLog.dayKey(for: t0, calendar: .current)
    await h.coordinator.start()
    let server = ck(SyncMapper.record(for: DayGoal(ml: 1800, setAt: t0), dayKey: key))
    h.driver.onEvent?(.sentRecords(saved: [], failed: [
        FailedRecordSave(recordID: server.recordID, code: .serverRecordChanged, serverRecord: server),
    ]))
    #expect(h.host.syncLog.dayGoal(forKey: key)?.ml == 2200)
    #expect(h.driver.pending == [server.recordID])
    #expect(h.store.systemFields(forRecordName: key) != nil)
}

@MainActor @Test func aFullICloudStopsUntilTheNextLaunch() async {
    let h = Harness()
    h.store.firstSyncDone = true
    await h.coordinator.start()
    let id = RecordCodec.recordID(for: .intake(UUID()))
    h.driver.onEvent?(.sentRecords(saved: [], failed: [FailedRecordSave(recordID: id, code: .quotaExceeded, serverRecord: nil)]))
    #expect(h.coordinator.state == .quotaFull)
    #expect(!h.driver.isRunning)
    await h.coordinator.syncNow()
    #expect(h.driver.startCount == 1)
    #expect(h.store.takePendingRecordNames() == [id.recordName])
}

@MainActor @Test func aMissingZoneIsRecreatedAndTheRecordResent() async {
    let h = Harness()
    h.store.firstSyncDone = true
    await h.coordinator.start()
    let id = RecordCodec.recordID(for: .goal("2026-09-15"))
    h.driver.onEvent?(.sentRecords(saved: [], failed: [FailedRecordSave(recordID: id, code: .zoneNotFound, serverRecord: nil)]))
    #expect(h.driver.zoneRequests == 1)
    #expect(h.driver.pending == [id])
}

@MainActor @Test func signingOutPauses() async {
    let h = Harness()
    h.store.firstSyncDone = true
    await h.coordinator.start()
    h.driver.onEvent?(.accountSignedOut)
    #expect(h.coordinator.state == .noAccount)
    #expect(!h.driver.isRunning)
}

@MainActor @Test func anotherAccountAsksBeforeMerging() async {
    let h = Harness()
    h.store.firstSyncDone = true
    h.store.accountID = "_old"
    await h.coordinator.start()
    h.driver.onEvent?(.accountSwitched(userRecordName: "_new"))
    #expect(h.coordinator.pendingAccountQuestion)
    #expect(h.coordinator.state == .accountChanged)
    #expect(h.host.backups == 1)
    #expect(!h.driver.isRunning)
    #expect(!h.store.firstSyncDone)

    await h.coordinator.resolveNewAccount(merge: true)
    #expect(!h.coordinator.pendingAccountQuestion)
    #expect(h.store.accountID == "_new")
    #expect(h.driver.startCount == 2)
    // La sauvegarde du changement de compte suffit.
    #expect(h.host.backups == 1)
    #expect(h.store.firstSyncDone)
}

@MainActor @Test func keepingSeparateTurnsSyncOff() async {
    let h = Harness()
    h.store.firstSyncDone = true
    h.store.accountID = "_old"
    await h.coordinator.start()
    // Connexion à un autre compte pendant que l'app était fermée.
    h.driver.onEvent?(.accountSignedIn(userRecordName: "_new"))
    #expect(h.coordinator.pendingAccountQuestion)
    await h.coordinator.resolveNewAccount(merge: false)
    #expect(!h.coordinator.isEnabled)
    #expect(!h.store.isEnabled)
    #expect(h.coordinator.state == .disabled)
    #expect(h.store.accountID == "_new")
}

@MainActor @Test func turningSyncOffClearsItsStateAndBackOnStartsOver() async {
    let h = Harness()
    await h.coordinator.start()
    h.driver.onEvent?(.stateUpdate(Data([1, 2])))
    #expect(h.store.engineState == Data([1, 2]))
    await h.coordinator.setEnabled(false)
    #expect(h.coordinator.state == .disabled)
    #expect(!h.driver.isRunning)
    #expect(h.store.engineState == nil)
    #expect(!h.store.firstSyncDone)
    // Coupée : plus rien n'est noté.
    h.host.changes.send(.added(IntakeEvent(date: t0, amountMl: 250)))
    #expect(h.store.takePendingRecordNames().isEmpty)

    await h.coordinator.setEnabled(true)
    #expect(h.driver.startCount == 2)
    #expect(h.host.backups == 2)
    #expect(h.store.firstSyncDone)
}

@MainActor @Test func fetchRequestsAreThrottledToOneEveryThirtySeconds() async {
    let h = Harness()
    h.store.firstSyncDone = true
    await h.coordinator.start()
    await h.coordinator.requestFetchIfStale()?.value
    #expect(h.driver.fetchCount == 2)
    h.clock.now = t0.addingTimeInterval(10)
    #expect(h.coordinator.requestFetchIfStale() == nil)
    h.clock.now = t0.addingTimeInterval(31)
    await h.coordinator.requestFetchIfStale()?.value
    #expect(h.driver.fetchCount == 3)
}

@MainActor @Test func aRecordFromANewerVersionShowsTheUpdateState() async {
    let h = Harness()
    h.store.firstSyncDone = true
    var newer = SyncMapper.record(for: IntakeEvent(date: t0, amountMl: 250))
    newer.schema = 4
    h.driver.onFetch = { [unowned h] in
        h.deliver([newer])
        h.driver.onEvent?(.didFetch)
    }
    await h.coordinator.start()
    #expect(h.coordinator.state == .newerVersionElsewhere)
    #expect(h.host.syncLog.events.isEmpty)
}

@MainActor @Test func waitingForTheFirstFetchReturnsAtOnceWhenSyncIsOff() async {
    let h = Harness(gate: SyncCoordinator.Gate(cloudKitAvailable: false, forcedOff: false))
    h.coordinator.activate()
    let clock = ContinuousClock()
    let start = clock.now
    await h.coordinator.waitForFirstFetch(timeout: .seconds(3))
    #expect(clock.now - start < .seconds(1))
}

@MainActor @Test func receivedSettingsAreWrittenThenTheHostReloads() async {
    let h = Harness()
    h.store.firstSyncDone = true
    h.driver.onFetch = { [unowned h] in
        h.deliver([SyncMapper.settingRecord(key: "targetMl", json: "2500", modifiedAt: t0)])
    }
    await h.coordinator.start()
    #expect(h.host.defaults.double(forKey: "targetMl") == 2500)
    #expect(h.host.settingsSync.stamp(forKey: "targetMl") == t0)
    #expect(h.host.settingsReloads == 1)
    #expect(!h.host.calledOffMain)
    // Une écriture reçue n'est pas une modification locale : rien ne repart.
    #expect(h.driver.pending.isEmpty)
}

@MainActor @Test func receivedIntakesAloneDoNotReloadTheSettings() async {
    let h = Harness()
    h.store.firstSyncDone = true
    h.driver.onFetch = { [unowned h] in h.deliver([SyncMapper.record(for: IntakeEvent(date: t0, amountMl: 250))]) }
    await h.coordinator.start()
    #expect(h.host.applied == 1)
    #expect(h.host.settingsReloads == 0)
}

@MainActor @Test func aServerConflictTakesANewerServerValueWithoutResending() async {
    let h = Harness()
    h.store.firstSyncDone = true
    h.host.syncLog.setGoal(2200, on: t0, calendar: .current, setAt: t0)
    let key = IntakeLog.dayKey(for: t0, calendar: .current)
    await h.coordinator.start()
    let server = ck(SyncMapper.record(for: DayGoal(ml: 1800, setAt: t0.addingTimeInterval(120)), dayKey: key))
    h.driver.onEvent?(.sentRecords(saved: [], failed: [
        FailedRecordSave(recordID: server.recordID, code: .serverRecordChanged, serverRecord: server),
    ]))
    #expect(h.host.syncLog.dayGoal(forKey: key)?.ml == 1800)
    #expect(h.driver.pending.isEmpty)
    #expect(h.store.systemFields(forRecordName: key) != nil)
}

@MainActor @Test func theRecordToResendIsBuiltFromTheLocalWinner() async {
    let h = Harness()
    h.store.firstSyncDone = true
    h.host.syncLog.setGoal(2200, on: t0, calendar: .current, setAt: t0.addingTimeInterval(120))
    let key = IntakeLog.dayKey(for: t0, calendar: .current)
    await h.coordinator.start()
    let server = ck(SyncMapper.record(for: DayGoal(ml: 1800, setAt: t0), dayKey: key))
    h.driver.onEvent?(.sentRecords(saved: [], failed: [
        FailedRecordSave(recordID: server.recordID, code: .serverRecordChanged, serverRecord: server),
    ]))
    let resent = h.driver.recordProvider?(server.recordID)
    #expect(resent?.recordID == server.recordID)
    #expect(resent?.object(forKey: "ml") as? Double == 2200)
    #expect(resent?.object(forKey: "setAt") as? Date == t0.addingTimeInterval(120))
    // Une donnée qui n'existe plus ici quitte la file.
    #expect(h.driver.recordProvider?(RecordCodec.recordID(for: .intake(UUID()))) == nil)
}

@MainActor @Test func aSettingWrittenOffTheMainThreadIsQueuedOnIt() async {
    let h = Harness()
    h.store.firstSyncDone = true
    await h.coordinator.start()
    // Une intention Raccourcis peut écrire un réglage hors du fil principal.
    nonisolated(unsafe) let settings = h.host.settingsSync
    await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
        DispatchQueue.global().async {
            settings.noteLocalWrite("selectedUnit")
            done.resume()
        }
    }
    for _ in 0..<50 where h.driver.pending.isEmpty {
        try? await Task.sleep(for: .milliseconds(10))
    }
    #expect(h.driver.pending == [RecordCodec.recordID(for: .setting("selectedUnit"))])
}

@MainActor @Test func aClosedGateNeverAsksForAFetch() async {
    let h = Harness(gate: SyncCoordinator.Gate(cloudKitAvailable: false, forcedOff: false))
    #expect(h.coordinator.requestFetchIfStale() == nil)
    await h.coordinator.syncNow()
    #expect(h.driver.startCount == 0)
    #expect(h.driver.fetchCount == 0)
    #expect(h.driver.statusChecks == 0)
}

//
//  SyncRereadTests.swift
//  HydroBarTests
//
//  Après une mise à jour qui synchronise de nouveaux réglages : l'ancienne
//  version les a reçus et ignorés, iCloud ne les redonnera pas de lui-même.
//

import CloudKit
import Foundation
import Testing
@testable import HydroBar

private let t0 = syncTestEpoch
private let cueJSON = #""{\"minuteOfDay\":480,\"moment\":\"breakfast\",\"startDay\":\"2026-09-21\"}""#

/// iCloud, vu d'un appareil : sans état du moteur, il livre tout ; sinon,
/// seulement ce qui est nouveau.
@MainActor
private final class FakeCloud {
    var all: [SyncRecord]
    var news: [SyncRecord] = []
    /// L'état du moteur à chaque récupération, `nil` : lecture complète.
    private(set) var fetches: [Data?] = []

    init(_ all: [SyncRecord]) { self.all = all }

    func serve(_ h: SyncHarness, _ driver: SyncFakeDriver) {
        var servedStart = 0
        driver.onFetch = { [unowned driver] in
            // Le moteur garde son repère d'une récupération à l'autre.
            let state = driver.startCount == servedStart ? Data([2]) : driver.startedWithState
            servedStart = driver.startCount
            self.fetches.append(state)
            let records = state == nil ? self.all : self.news
            if !records.isEmpty {
                driver.onEvent?(.fetchedRecords(modified: records.map(syncCKRecord), deletedIDs: []))
            }
            driver.onEvent?(.stateUpdate(Data([2])))
        }
    }

    var fullReads: Int { fetches.filter { $0 == nil }.count }
}

@MainActor
@Suite struct SyncRereadTests {
    private let coachOff = SyncMapper.settingRecord(key: "coachEnabled", json: "false", modifiedAt: t0)
    private let cue = SyncMapper.settingRecord(key: "habitCue", json: cueJSON, modifiedAt: t0)

    /// Un appareil mis à jour depuis une version qui a reçu ces fiches, et en
    /// a ignoré les réglages inconnus. Aucune liste de clés : elle n'en notait pas.
    private func updated(_ received: [SyncRecord]) -> SyncHarness {
        let h = SyncHarness()
        h.host.settingsSync.startObserving()
        h.store.firstSyncDone = true
        h.store.lastSync = t0.addingTimeInterval(-3600)
        h.store.engineState = Data([1])
        for record in received { h.store.setSystemFields(Data([1]), forRecordName: record.name) }
        return h
    }

    private func relaunched(_ h: SyncHarness) -> (SyncCoordinator, SyncFakeDriver) {
        let driver = SyncFakeDriver()
        return (SyncCoordinator(host: h.host, driver: driver, store: h.store,
                                gate: SyncCoordinator.Gate(cloudKitAvailable: true, forcedOff: false)), driver)
    }

    @Test func settingsAnOlderVersionIgnoredAreReadAfterTheUpdate() async {
        let cloud = FakeCloud([coachOff, cue])
        let h = updated(cloud.all)
        cloud.serve(h, h.driver)
        await h.coordinator.start()
        #expect(h.host.defaults.object(forKey: "coachEnabled") as? Bool == false)
        #expect(HabitCue.decode(h.host.defaults.string(forKey: "habitCue") ?? "")?.moment == .breakfast)
        // D'abord la récupération ordinaire, puis une seule lecture complète.
        #expect(cloud.fetches == [Data([1]), nil])
        #expect(h.driver.pending.isEmpty)
        #expect(h.host.backups == 0)
        #expect(h.host.outcomes.map(\.isInitialSync) == [false])
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    @Test func aWideningIsReadOnceAndTheNextOneToo() async {
        let cloud = FakeCloud([coachOff, cue])
        let h = updated(cloud.all)
        cloud.serve(h, h.driver)
        await h.coordinator.start()
        await h.coordinator.syncNow()
        #expect(cloud.fullReads == 1)

        let (second, secondDriver) = relaunched(h)
        cloud.serve(h, secondDriver)
        await second.start()
        #expect(cloud.fullReads == 1)
        #expect(secondDriver.startCount == 1)

        // Une prochaine version connaît une clé de plus : lecture, une fois.
        h.store.knownSettingKeys = SyncedSettings.keys.subtracting(["habitCue"])
        for _ in 0..<2 {
            let (next, nextDriver) = relaunched(h)
            cloud.serve(h, nextDriver)
            await next.start()
        }
        #expect(cloud.fullReads == 2)

        // Une version plus ancienne n'oublie rien, mais ne lit plus ces clés :
        // la liste redevient la sienne.
        h.store.knownSettingKeys = SyncedSettings.keys.union(["later"])
        let (older, olderDriver) = relaunched(h)
        cloud.serve(h, olderDriver)
        await older.start()
        #expect(cloud.fullReads == 2)
        #expect(h.store.knownSettingKeys == SyncedSettings.keys)
    }

    @Test func aNewInstallReadsEverythingOnlyOnce() async {
        let cloud = FakeCloud([coachOff])
        let h = SyncHarness()
        cloud.serve(h, h.driver)
        await h.coordinator.start()
        #expect(cloud.fetches == [nil])
        #expect(h.driver.startCount == 1)
        #expect(h.store.knownSettingKeys == SyncedSettings.keys)
    }

    // MARK: Ce qui n'est pas encore parti

    /// Quatre modifications faites avant la mise à jour, encore dans la file du
    /// moteur ; `queued` faux : même la file est perdue, la fusion les retrouve.
    @Test(arguments: [true, false])
    func unsentLocalChangesSurvive(queued: Bool) async {
        let deleted = IntakeEvent(date: t0, amountMl: 250), added = IntakeEvent(date: t0.addingTimeInterval(60), amountMl: 330)
        let key = "2026-09-15", late = t0.addingTimeInterval(120)
        let cloud = FakeCloud([
            coachOff, cue, SyncMapper.record(for: deleted),
            SyncMapper.record(for: DayGoal(ml: 1800, setAt: t0), dayKey: key),
            SyncMapper.settingRecord(key: "selectedUnit", json: "\"ml\"", modifiedAt: t0),
        ])
        let h = updated(cloud.all)
        cloud.serve(h, h.driver)
        h.host.syncLog = IntakeLog(events: [added], dailyGoals: [key: DayGoal(ml: 2200, setAt: late)],
                                   deletedIDs: [deleted.id.uuidString: late])
        h.host.settingsSync.write(together: ["selectedUnit"], at: late) { h.host.defaults.set("oz", forKey: "selectedUnit") }
        _ = h.store.takePendingRecordNames()
        let ids = [SyncRecordRef.intake(deleted.id), .intake(added.id), .goal(key), .setting("selectedUnit")]
            .map(RecordCodec.recordID(for:))
        if queued { h.driver.queueInState = ids }

        await h.coordinator.start()
        #expect(Set(h.driver.pending) == Set(ids))
        #expect(h.host.syncLog.events == [added])
        #expect(h.host.syncLog.dayGoal(forKey: key)?.ml == 2200)
        #expect(h.host.defaults.string(forKey: "selectedUnit") == "oz")
        #expect(h.host.defaults.object(forKey: "coachEnabled") as? Bool == false)
    }

    /// Le réseau tombe entre les deux lectures, puis l'app est quittée : la
    /// file est dans les réglages, et la lecture complète reste à faire.
    @Test func aRereadCutShortIsFinishedAtTheNextLaunch() async {
        let cloud = FakeCloud([coachOff, cue])
        let h = updated(cloud.all)
        let added = IntakeEvent(date: t0, amountMl: 330)
        h.host.syncLog.add(added)
        let id = RecordCodec.recordID(for: .intake(added.id))
        h.driver.queueInState = [id]
        h.driver.onFetch = { [unowned h] in h.driver.fetchError = CKError(.networkFailure) }
        await h.coordinator.start()
        #expect(h.driver.startCount == 2)
        #expect(h.store.engineState == nil)
        #expect(h.store.hasPendingRecords)
        #expect(h.coordinator.state == .upToDate(lastSync: t0.addingTimeInterval(-3600)))

        let (next, driver) = relaunched(h)
        cloud.serve(h, driver)
        await next.start()
        #expect(cloud.fetches == [nil])
        #expect(driver.pending == [id])
        #expect(h.host.defaults.object(forKey: "coachEnabled") as? Bool == false)
    }

    // MARK: Qui l'emporte

    /// Une valeur d'ici jamais datée (personne ne l'a choisie) perd ; un choix
    /// plus récent gagne et repart ; un choix plus ancien perd.
    @Test func onlyANewerChoiceWinsOverICloud() async {
        for (stamp, wins) in [(nil, false), (t0.addingTimeInterval(-60), false), (t0.addingTimeInterval(60), true)] as [(Date?, Bool)] {
            let cloud = FakeCloud([coachOff])
            let h = updated(cloud.all)
            h.host.settingsSync.stopObserving()
            h.host.defaults.set(true, forKey: "coachEnabled")
            if let stamp { h.host.settingsSync.adoptStamp(.init(key: "coachEnabled", json: "true", modifiedAt: stamp)) }
            cloud.serve(h, h.driver)
            await h.coordinator.start()
            #expect(h.host.defaults.bool(forKey: "coachEnabled") == wins)
            #expect(h.driver.pending == (wins ? [RecordCodec.recordID(for: .setting("coachEnabled"))] : []))
        }
    }

    /// Tant que tout n'est pas relu, l'étiquette d'une fiche jamais lue ne sert
    /// pas : avec elle, iCloud accepterait une valeur d'ici sans la comparer.
    @Test func anUnreadSettingIsNeverOverwrittenBlindly() async {
        let cloud = FakeCloud([coachOff, cue])
        let h = updated(cloud.all + [SyncMapper.settingRecord(key: "selectedUnit", json: "\"ml\"", modifiedAt: t0)])
        h.store.knownSettingKeys = SyncedSettings.keys.subtracting(["coachEnabled", "habitCue"])
        h.driver.fetchError = CKError(.networkFailure)
        await h.coordinator.start()
        #expect(h.store.systemFields(forRecordName: "coachEnabled") == nil)
        #expect(h.store.systemFields(forRecordName: "selectedUnit") != nil)
    }

    // MARK: Rien d'autre ne bouge

    /// Tout est déjà pareil : aucune écriture, aucun envoi, aucune prise
    /// supprimée qui revient.
    @Test func aRereadOfWhatIsAlreadyHereChangesNothing() async {
        let kept = IntakeEvent(date: t0, amountMl: 250), gone = UUID(), key = "2026-09-15"
        let goal = DayGoal(ml: 2000, setAt: t0)
        let cloud = FakeCloud([SyncMapper.record(for: kept), SyncMapper.tombstone(id: gone, deletedAt: t0),
                               SyncMapper.record(for: goal, dayKey: key), coachOff])
        let h = updated(cloud.all)
        h.host.settingsSync.applyRemote(.init(key: "coachEnabled", json: "false", modifiedAt: t0))
        let log = IntakeLog(events: [kept], dailyGoals: [key: goal], deletedIDs: [gone.uuidString: t0])
        h.host.syncLog = log
        cloud.serve(h, h.driver)
        await h.coordinator.start()
        #expect(cloud.fullReads == 1)
        #expect(h.host.applied == 0)
        #expect(h.host.syncLog == log)
        #expect(h.driver.pending.isEmpty)
    }

    /// Données iCloud effacées avant la mise à jour : seul l'ancien état
    /// l'apprend. Rien n'est renvoyé.
    @Test func aPurgeSeenByTheOldStateStopsEverything() async {
        let h = updated([])
        h.host.syncLog.add(IntakeEvent(date: t0, amountMl: 250))
        h.driver.onFetch = { [unowned h] in h.driver.onEvent?(.zoneDeleted(.purged)) }
        await h.coordinator.start()
        #expect(h.coordinator.state == .cloudDataDeleted)
        #expect(h.driver.startCount == 1)
        #expect(h.driver.pending.isEmpty)
    }

    /// Hors ligne au premier lancement : l'état reste, et la lecture se fait
    /// quand le moteur retrouve le réseau.
    @Test func offlineAtFirstTheRereadWaitsForTheNetwork() async {
        let cloud = FakeCloud([coachOff, cue])
        let h = updated(cloud.all)
        cloud.serve(h, h.driver)
        h.driver.fetchError = CKError(.networkUnavailable)
        await h.coordinator.start()
        #expect(h.driver.startCount == 1)
        #expect(h.store.engineState == Data([1]))
        engineFetch(h, .zoneFetched)
        await settleSync { cloud.fullReads == 1 && h.store.lastSync == h.clock.now }
        #expect(cloud.fullReads == 1)
        #expect(h.host.defaults.object(forKey: "coachEnabled") as? Bool == false)
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    @Test func nothingIsReadWhileSyncIsOffThenEverythingOnce() async {
        let cloud = FakeCloud([coachOff, cue])
        let h = SyncHarness()
        cloud.serve(h, h.driver)
        // Coupée par l'ancienne version, qui a effacé son état.
        h.store.isEnabled = false
        let (coordinator, driver) = relaunched(h)
        cloud.serve(h, driver)
        await coordinator.start()
        #expect(driver.startCount == 0)
        #expect(h.store.knownSettingKeys == nil)
        await coordinator.setEnabled(true)
        #expect(cloud.fetches == [nil])
        #expect(h.host.defaults.object(forKey: "coachEnabled") as? Bool == false)
        #expect(h.store.knownSettingKeys == SyncedSettings.keys)
    }

    /// Barrière fermée (`-HBSync off`) : l'état reste, la lecture attend.
    @Test func aClosedGatePostponesTheReread() async {
        let cloud = FakeCloud([coachOff, cue])
        let h = updated(cloud.all)
        let closed = SyncCoordinator(host: h.host, driver: SyncFakeDriver(), store: h.store,
                                     gate: SyncCoordinator.Gate(cloudKitAvailable: true, forcedOff: true))
        await closed.start()
        #expect(h.store.knownSettingKeys == nil)
        let (reopened, driver) = relaunched(h)
        cloud.serve(h, driver)
        await reopened.start()
        #expect(cloud.fetches == [Data([1]), nil])
        #expect(h.host.defaults.object(forKey: "coachEnabled") as? Bool == false)
    }
}

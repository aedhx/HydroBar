//
//  SyncCoordinatorRecoveryTests.swift
//  HydroBarTests
//
//  Le coordinateur face aux cas limites (revue de la Task 7) : arrêt pendant
//  le démarrage, zone supprimée ou effacée, événements d'un moteur arrêté,
//  quota, conflit sans fiche du serveur, erreurs de compte.
//

import Testing
import Foundation
import Combine
import CloudKit
@testable import HydroBar

private let t0 = syncTestEpoch

@MainActor @Test func turningSyncOffWhileItStartsStopsTheStart() async {
    let h = SyncHarness()
    h.driver.holdsStatus = true
    let starting = Task { await h.coordinator.start() }
    await settleSync { h.driver.heldStatus != nil }
    await h.coordinator.setEnabled(false)
    h.driver.releaseStatus(.available)
    await starting.value
    #expect(h.driver.startCount == 0)
    #expect(h.host.backups == 0)
    #expect(h.driver.pending.isEmpty)
    #expect(h.coordinator.state == .disabled)
}

@MainActor @Test func aStaleStartGivesWayToANewerOne() async {
    let h = SyncHarness()
    h.store.firstSyncDone = true
    h.driver.holdsStatus = true
    let first = Task { await h.coordinator.start() }
    await settleSync { h.driver.heldStatus != nil }
    let held = h.driver.heldStatus
    await h.coordinator.setEnabled(false)
    h.driver.holdsStatus = false
    await h.coordinator.setEnabled(true)
    #expect(h.driver.startCount == 1)
    // Le premier démarrage se réveille : il ne fait plus rien.
    held?.resume(returning: .available)
    await first.value
    #expect(h.driver.startCount == 1)
    #expect(h.driver.fetchCount == 1)
    #expect(h.driver.isRunning)
}

@MainActor @Test func aDeletedZoneStartsAFirstSyncAgain() async {
    let h = SyncHarness()
    h.store.firstSyncDone = true
    let mine = IntakeEvent(date: t0, amountMl: 250)
    h.host.syncLog.add(mine)
    await h.coordinator.start()
    h.driver.onEvent?(.zoneDeleted(.deleted))
    #expect(!h.driver.isRunning)
    await settleSync { h.driver.startCount == 2 && h.store.firstSyncDone }
    #expect(h.driver.startCount == 2)
    #expect(h.driver.zoneRequests == 1)
    #expect(h.store.firstSyncDone)
    #expect(h.driver.pending.contains(RecordCodec.recordID(for: .intake(mine.id))))
    #expect(h.coordinator.isEnabled)
}

@MainActor @Test func purgedOrResetICloudDataTurnsSyncOffWithoutResending() async {
    for reason in [ZoneDeletionReason.purged, .encryptedDataReset] {
        let h = SyncHarness()
        h.store.firstSyncDone = true
        let mine = IntakeEvent(date: t0, amountMl: 250)
        h.host.syncLog.add(mine)
        await h.coordinator.start()
        h.driver.onEvent?(.stateUpdate(Data([1])))
        h.driver.onEvent?(.zoneDeleted(reason))
        // Un événement de l'ancien moteur arrive encore : il est ignoré.
        h.driver.onEvent?(.stateUpdate(Data([2])))
        await settleSync { h.driver.startCount > 1 }
        #expect(h.driver.startCount == 1)
        #expect(!h.driver.isRunning)
        #expect(h.driver.pending.isEmpty)
        #expect(!h.coordinator.isEnabled)
        #expect(!h.store.isEnabled)
        #expect(h.store.engineState == nil)
        #expect(h.store.knownRecordNames.isEmpty)
        #expect(h.coordinator.state == .cloudDataDeleted)
        // Les données locales restent.
        #expect(h.host.syncLog.events == [mine])
        // Rien ne repart tant que l'utilisateur ne rallume pas.
        h.host.changes.send(.added(IntakeEvent(date: t0, amountMl: 100)))
        #expect(h.store.takePendingRecordNames().isEmpty)
        await h.coordinator.syncNow()
        #expect(h.driver.startCount == 1)
    }
}

@MainActor @Test func theDeletedDataNoticeSurvivesARelaunchUntilSyncIsBackOn() async {
    let h = SyncHarness()
    await h.coordinator.start()
    h.driver.onEvent?(.zoneDeleted(.purged))
    let relaunched = SyncCoordinator(host: h.host, driver: SyncFakeDriver(), store: h.store,
                                     gate: SyncCoordinator.Gate(cloudKitAvailable: true, forcedOff: false))
    #expect(relaunched.state == .cloudDataDeleted)
    await relaunched.setEnabled(true)
    #expect(relaunched.state != .cloudDataDeleted)
    #expect(!h.store.cloudDataWasDeleted)
}

@MainActor @Test func eventsFromAStoppedEngineAreIgnored() async {
    let h = SyncHarness()
    await h.coordinator.start()
    await h.coordinator.setEnabled(false)
    h.driver.onEvent?(.stateUpdate(Data([9])))
    h.driver.onEvent?(.fetchedRecords(modified: [syncCKRecord(SyncMapper.record(for: IntakeEvent(date: t0, amountMl: 250)))],
                                      deletedIDs: []))
    #expect(h.store.engineState == nil)
    #expect(h.store.knownRecordNames.isEmpty)
    #expect(h.host.applied == 0)
}

@MainActor @Test func aFullICloudKeepsTheRestOfTheBatch() async {
    let h = SyncHarness()
    h.store.firstSyncDone = true
    h.host.syncLog.setGoal(2200, on: t0, calendar: .current, setAt: t0.addingTimeInterval(120))
    let key = IntakeLog.dayKey(for: t0, calendar: .current)
    await h.coordinator.start()
    let full = RecordCodec.recordID(for: .intake(UUID()))
    let gone = RecordCodec.recordID(for: .intake(UUID()))
    let server = syncCKRecord(SyncMapper.record(for: DayGoal(ml: 1800, setAt: t0), dayKey: key))
    h.driver.onEvent?(.sentRecords(saved: [], failed: [
        FailedRecordSave(recordID: full, code: .quotaExceeded, serverRecord: nil),
        FailedRecordSave(recordID: server.recordID, code: .serverRecordChanged, serverRecord: server),
        FailedRecordSave(recordID: gone, code: .unknownItem, serverRecord: nil),
    ]))
    #expect(h.coordinator.state == .quotaFull)
    #expect(!h.driver.isRunning)
    #expect(h.host.syncLog.dayGoal(forKey: key)?.ml == 2200)
    #expect(h.store.systemFields(forRecordName: key) != nil)
    #expect(Set(h.store.takePendingRecordNames()) == [full.recordName, key, gone.recordName])
}

@MainActor @Test func aConflictWithoutTheServerRecordFetchesBeforeResending() async {
    let h = SyncHarness()
    h.store.firstSyncDone = true
    await h.coordinator.start()
    let id = RecordCodec.recordID(for: .goal("2026-09-15"))
    h.driver.onEvent?(.sentRecords(saved: [], failed: [
        FailedRecordSave(recordID: id, code: .serverRecordChanged, serverRecord: nil),
    ]))
    // Pas de renvoi immédiat sur l'étiquette périmée.
    #expect(h.driver.pending.isEmpty)
    await settleSync { !h.driver.pending.isEmpty }
    #expect(h.driver.fetchCount == 2)
    #expect(h.driver.pending == [id])
}

@MainActor @Test func anUnknownItemIsResentWithoutItsSystemFields() async {
    let h = SyncHarness()
    h.store.firstSyncDone = true
    let id = RecordCodec.recordID(for: .goal("2026-09-15"))
    h.store.setSystemFields(Data([1]), forRecordName: id.recordName)
    await h.coordinator.start()
    h.driver.onEvent?(.sentRecords(saved: [], failed: [
        FailedRecordSave(recordID: id, code: .unknownItem, serverRecord: nil),
    ]))
    #expect(h.store.systemFields(forRecordName: id.recordName) == nil)
    #expect(h.driver.pending == [id])
}

@MainActor @Test func aTombstoneFromICloudRemovesTheIntakeAndIsKept() async {
    let h = SyncHarness()
    h.store.firstSyncDone = true
    let here = IntakeEvent(date: t0, amountMl: 250)
    let neverSeen = UUID()
    h.host.syncLog.add(here)
    h.driver.onFetch = { [unowned h] in
        h.deliver([SyncMapper.tombstone(id: here.id, deletedAt: t0.addingTimeInterval(60)),
                   SyncMapper.tombstone(id: neverSeen, deletedAt: t0)])
    }
    await h.coordinator.start()
    #expect(h.host.syncLog.events.isEmpty)
    #expect(h.host.syncLog.deletedIDs[here.id.uuidString] == t0.addingTimeInterval(60))
    #expect(h.host.syncLog.deletedIDs[neverSeen.uuidString] == t0)
    #expect(h.driver.pending.isEmpty)
    #expect(h.store.knownRecordNames.isSuperset(of: [here.id.uuidString, neverSeen.uuidString]))
}

@MainActor @Test func aTemporarilyUnavailableAccountIsNotAnError() async {
    let h = SyncHarness()
    h.store.firstSyncDone = true
    h.driver.fetchError = CKError(.accountTemporarilyUnavailable)
    await h.coordinator.start()
    #expect(h.coordinator.state == .noAccount)
    // Le moteur réessaie seul : il n'est pas arrêté.
    #expect(h.driver.isRunning)
}

@MainActor @Test func aFetchCancelledByAPurgeKeepsTheDeletedDataState() async {
    let h = SyncHarness()
    h.store.firstSyncDone = true
    h.driver.onFetch = { [unowned h] in h.driver.onEvent?(.zoneDeleted(.purged)) }
    h.driver.errorAfterFetch = CKError(.operationCancelled)
    await h.coordinator.start()
    #expect(h.coordinator.state == .cloudDataDeleted)
    #expect(!h.coordinator.isEnabled)
    #expect(h.driver.sendCount == 0)
}

@MainActor @Test func aFetchCancelledByAFullICloudKeepsTheQuotaState() async {
    let h = SyncHarness()
    h.store.firstSyncDone = true
    let id = RecordCodec.recordID(for: .intake(UUID()))
    h.driver.onFetch = { [unowned h] in
        h.driver.onEvent?(.sentRecords(saved: [], failed: [
            FailedRecordSave(recordID: id, code: .quotaExceeded, serverRecord: nil),
        ]))
    }
    h.driver.errorAfterFetch = CKError(.operationCancelled)
    await h.coordinator.start()
    #expect(h.coordinator.state == .quotaFull)
    #expect(h.driver.sendCount == 0)
}

@MainActor @Test func aSendFailingAfterAPurgeKeepsTheDeletedDataState() async {
    let h = SyncHarness()
    h.store.firstSyncDone = true
    await h.coordinator.start()
    h.driver.onSend = { [unowned h] in h.driver.onEvent?(.zoneDeleted(.purged)) }
    h.driver.sendError = CKError(.networkFailure)
    await h.coordinator.syncNow()
    #expect(h.coordinator.state == .cloudDataDeleted)
}

/// Premier lancement de l'iPhone (spec § 7) : l'accueil n'attend que si une
/// synchro démarre vraiment ; barrière fermée, la décision est immédiate.
@MainActor @Test func onlyAStartingSyncIsWorthWaitingFor() async {
    let closed = SyncHarness(gate: SyncCoordinator.Gate(cloudKitAvailable: false, forcedOff: false))
    closed.coordinator.activate()
    #expect(!closed.coordinator.isAwaitingFirstFetch)

    let h = SyncHarness()
    h.driver.holdsStatus = true
    h.coordinator.activate()
    #expect(h.coordinator.isAwaitingFirstFetch)
    await settleSync { h.driver.heldStatus != nil }
    h.driver.releaseStatus(.available)
    await settleSync { h.driver.fetchCount > 0 }
    await h.coordinator.waitForFirstFetch(timeout: .seconds(3))
    #expect(!h.coordinator.isAwaitingFirstFetch)
}

/// Le lot de la première synchro (ou d'une réactivation) est un import en
/// bloc : l'hôte le sait, et n'y fête pas l'objectif après coup.
@MainActor @Test func onlyTheFirstSyncIsMarkedInitial() async {
    let h = SyncHarness()
    h.driver.onFetch = { [unowned h] in
        h.deliver([SyncMapper.record(for: IntakeEvent(date: t0, amountMl: 250))])
    }
    await h.coordinator.start()
    #expect(h.store.firstSyncDone)
    #expect(h.host.outcomes.map(\.isInitialSync) == [true])

    h.driver.onFetch = { [unowned h] in
        h.deliver([SyncMapper.record(for: IntakeEvent(date: t0.addingTimeInterval(60), amountMl: 200))])
    }
    await h.coordinator.syncNow()
    #expect(h.host.outcomes.map(\.isInitialSync) == [true, false])
}

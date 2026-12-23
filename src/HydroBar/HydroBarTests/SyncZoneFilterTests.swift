//
//  SyncZoneFilterTests.swift
//  HydroBarTests
//
//  La base privée peut porter d'autres zones que la nôtre, créées par une
//  version plus récente. Leurs fiches ne sont ni des prises ni des réglages :
//  aucune n'atteint le coordinateur, et aucune des nôtres ne se perd.
//

import CloudKit
import Foundation
import Testing
@testable import HydroBar

@Suite struct SyncZoneFilterTests {
    private static let otherZone = CKRecordZone.ID(zoneName: "Duo", ownerName: CKCurrentUserDefaultName)
    /// Les deux façons de nommer le propriétaire d'une zone de la base privée.
    private static let ourZones = [CKCurrentUserDefaultName, "_0123456789abcdef0123456789abcdef"]
        .map { CKRecordZone.ID(zoneName: "HydroBar", ownerName: $0) }

    private func record(_ name: String, in zone: CKRecordZone.ID) -> CKRecord {
        CKRecord(recordType: SyncRecordKind.intake.rawValue, recordID: CKRecord.ID(recordName: name, zoneID: zone))
    }

    private func failure(_ name: String, in zone: CKRecordZone.ID) -> FailedRecordSave {
        FailedRecordSave(recordID: CKRecord.ID(recordName: name, zoneID: zone), code: .unknownItem, serverRecord: nil)
    }

    private struct NoEvent: Error {}

    private func fetched(_ modified: [CKRecord], _ deletedIDs: [CKRecord.ID]) throws -> (modified: [CKRecord], deletedIDs: [CKRecord.ID]) {
        guard case .fetchedRecords(let modified, let deletedIDs)? = SyncEngineEvent.fetched(modified: modified, deletedIDs: deletedIDs)
        else { throw NoEvent() }
        return (modified, deletedIDs)
    }

    private func sent(_ saved: [CKRecord], _ failed: [FailedRecordSave]) throws -> (saved: [CKRecord], failedIDs: [CKRecord.ID]) {
        guard case .sentRecords(let saved, let failed)? = SyncEngineEvent.sent(saved: saved, failed: failed) else { throw NoEvent() }
        return (saved, failed.map(\.recordID))
    }

    // MARK: - Réception

    /// Même nom, même type : seule la zone les distingue.
    @Test func onlyOurRecordsAreReceived() throws {
        let ours = record("a", in: RecordCodec.zoneID)
        let last = record("b", in: RecordCodec.zoneID)
        let received = try fetched([record("a", in: Self.otherZone), ours, record("c", in: Self.otherZone), last], [])
        #expect(received.modified == [ours, last])
        #expect(received.deletedIDs.isEmpty)
    }

    @Test func onlyOurDeletionsAreReceived() throws {
        let ours = CKRecord.ID(recordName: "a", zoneID: RecordCodec.zoneID)
        let others = ["a", "b"].map { CKRecord.ID(recordName: $0, zoneID: Self.otherZone) }
        let received = try fetched([], [others[0], ours, others[1]])
        #expect(received.modified.isEmpty)
        #expect(received.deletedIDs == [ours])
    }

    @Test func anotherZoneAloneSaysNothing() {
        #expect(SyncEngineEvent.fetched(modified: [record("a", in: Self.otherZone)],
                                        deletedIDs: [CKRecord.ID(recordName: "b", zoneID: Self.otherZone)]) == nil)
        #expect(SyncEngineEvent.fetched(modified: [record("a", in: .default)], deletedIDs: []) == nil)
        #expect(SyncEngineEvent.fetched(modified: [], deletedIDs: []) == nil)
    }

    /// Rien ne promet sous quelle forme CloudKit rend le propriétaire : nos
    /// fiches passent sous les deux.
    @Test(arguments: ourZones)
    func ourZoneIsRecognizedWhateverItsOwnerName(zone: CKRecordZone.ID) throws {
        let ours = record("a", in: zone)
        let gone = CKRecord.ID(recordName: "b", zoneID: zone)
        let received = try fetched([ours], [gone])
        #expect(received.modified == [ours])
        #expect(received.deletedIDs == [gone])
        let answered = try sent([ours], [failure("b", in: zone)])
        #expect(answered.saved == [ours])
        #expect(answered.failedIDs == [gone])
    }

    // MARK: - Envoi

    @Test func onlyAnswersAboutOurRecordsCount() throws {
        let ours = record("a", in: RecordCodec.zoneID)
        let answered = try sent([record("a", in: Self.otherZone), ours],
                                [failure("b", in: Self.otherZone), failure("c", in: RecordCodec.zoneID)])
        #expect(answered.saved == [ours])
        #expect(answered.failedIDs.map(\.recordName) == ["c"])
        #expect(SyncEngineEvent.sent(saved: [record("a", in: Self.otherZone)], failed: [failure("b", in: Self.otherZone)]) == nil)
    }

    /// Reçus d'une version plus récente, avec l'état du moteur : ils attendent
    /// son retour. Le même nom de fiche existe aussi chez nous.
    @Test func pendingSavesOfAnotherZoneAreNotOurs() {
        let ours = Self.ourZones.map { CKRecord.ID(recordName: "a", zoneID: $0) }
        let other = CKRecord.ID(recordName: "a", zoneID: Self.otherZone)
        let pending: [CKSyncEngine.PendingRecordZoneChange] =
            [.saveRecord(other), .saveRecord(ours[0]), .deleteRecord(ours[0]), .saveRecord(ours[1])]
        #expect(CloudSyncEngine.savesToSend(pending, scope: .all) == ours)
        #expect(CloudSyncEngine.savesToSend(pending, scope: .recordIDs([other, ours[1]])) == [ours[1]])
        #expect(CloudSyncEngine.savesToSend([.saveRecord(other)], scope: .all).isEmpty)
    }

    // MARK: - La zone elle-même

    /// Supprimée, récupérée, créée : elle se reconnaît partout de même.
    @Test func aZoneIsRecognizedByItsNameAlone() {
        #expect(Self.ourZones.allSatisfy(RecordCodec.isOurZone))
        #expect(!RecordCodec.isOurZone(Self.otherZone))
        #expect(!RecordCodec.isOurZone(.default))
    }

    // MARK: - État affiché

    /// Le moteur ne livre que l'autre zone : aucune fiche ne passe, l'état du
    /// moteur s'enregistre quand même, et l'app ne reste pas « en cours ».
    @Test @MainActor func aFetchOfAnotherZoneStillAdvancesAndEnds() async {
        let (h, _) = await startedSync(with: IntakeEvent(date: syncTestEpoch, amountMl: 250))
        let before = h.host.syncLog
        h.driver.onEvent?(.willFetch)
        #expect(h.coordinator.state == .syncing)
        if let event = SyncEngineEvent.fetched(modified: [record("a", in: Self.otherZone)], deletedIDs: []) { h.driver.onEvent?(event) }
        h.driver.onEvent?(.stateUpdate(Data("suite".utf8)))
        h.driver.onEvent?(.didFetch)
        #expect(h.store.engineState == Data("suite".utf8))
        #expect(h.host.syncLog == before)
        #expect(h.coordinator.state != .syncing)
    }
}

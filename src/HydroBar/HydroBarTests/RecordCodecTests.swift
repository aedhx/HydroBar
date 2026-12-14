//
//  RecordCodecTests.swift
//  HydroBarTests
//
//  SyncRecord ↔ CKRecord avec de vrais CKRecord (ils se construisent hors
//  ligne, sans conteneur), et le magasin d'état de la synchro.
//

import Testing
import Foundation
import CloudKit
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)

@MainActor
private func freshStore() -> (SyncStateStore, URL, UserDefaults) {
    let name = "HydroBarTests.syncstore.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true)
    return (SyncStateStore(directory: directory, defaults: defaults), directory, defaults)
}

@Test func everyKindSurvivesACKRecordRoundTrip() {
    let records = [
        SyncMapper.record(for: IntakeEvent(date: t0, amountMl: 330, bottle: 1, drinkID: "tea", factor: 0.9)),
        SyncMapper.tombstone(id: UUID(), deletedAt: t0),
        SyncMapper.record(for: DayGoal(ml: 2100, setAt: t0), dayKey: "2026-09-15"),
        SyncMapper.record(for: DrinkDemo.kombucha),
        SyncMapper.settingRecord(key: "quickPresets", json: "\"[]\"", modifiedAt: t0),
    ]
    for record in records {
        let ckRecord = RecordCodec.encode(record, onto: nil)
        #expect(ckRecord.recordType == record.kind.rawValue)
        #expect(ckRecord.recordID.recordName == record.name)
        #expect(ckRecord.recordID.zoneID == RecordCodec.zoneID)
        #expect(RecordCodec.decode(ckRecord) == record)
    }
}

@Test func encodingOntoAKnownRecordClearsWhatItNoLongerHas() {
    let event = IntakeEvent(date: t0, amountMl: 250)
    let tombstone = RecordCodec.encode(SyncMapper.tombstone(id: event.id, deletedAt: t0), onto: nil)
    let restored = RecordCodec.encode(SyncMapper.record(for: event.withRestoredAt(t0.addingTimeInterval(1))), onto: tombstone)
    #expect(restored === tombstone)
    #expect(restored.object(forKey: "deletedAt") == nil)
    #expect(restored.object(forKey: "restoredAt") as? Date == t0.addingTimeInterval(1))
    #expect(restored.object(forKey: "amountMl") as? Double == 250)
}

@Test func aLiveRecordWrittenOverATombstoneLosesItsDeletion() {
    let event = IntakeEvent(date: t0, amountMl: 250, drinkID: "tea", factor: 0.9)
    let tombstone = RecordCodec.encode(SyncMapper.tombstone(id: event.id, deletedAt: t0), onto: nil)
    let live = RecordCodec.encode(SyncMapper.record(for: event), onto: tombstone)
    #expect(live.object(forKey: "deletedAt") == nil)
    #expect(live.object(forKey: "restoredAt") == nil)
    #expect(RecordCodec.decode(live) == SyncMapper.record(for: event))
    // Et l'inverse : la pierre tombale ne garde rien du corps de la prise.
    let dead = RecordCodec.encode(SyncMapper.tombstone(id: event.id, deletedAt: t0), onto: live)
    for key in SyncRecordKind.intake.fieldKeys where key != "deletedAt" {
        #expect(dead.object(forKey: key) == nil)
    }
}

@Test func aCachedRecordOfAnotherTypeIsNotReused() {
    let goal = RecordCodec.encode(SyncMapper.record(for: DayGoal(ml: 2000, setAt: t0), dayKey: "2026-09-15"), onto: nil)
    let setting = SyncMapper.settingRecord(key: "targetMl", json: "2000", modifiedAt: t0)
    let encoded = RecordCodec.encode(setting, onto: goal)
    #expect(encoded !== goal)
    #expect(encoded.recordType == "Setting")
    #expect(RecordCodec.decode(encoded) == setting)
}

@Test func theSchemaTravelsWithTheRecord() {
    var record = SyncMapper.record(for: IntakeEvent(date: t0, amountMl: 250))
    record.schema = 4
    let ckRecord = RecordCodec.encode(record, onto: nil)
    #expect(ckRecord.object(forKey: SyncRecord.schemaKey) as? Int == 4)
    #expect(RecordCodec.decode(ckRecord)?.schema == 4)
    #expect(RecordCodec.decode(CKRecord(recordType: "Other")) == nil)
}

@Test func systemFieldsSurviveArchiving() {
    let ckRecord = RecordCodec.encode(SyncMapper.record(for: DrinkDemo.kombucha), onto: nil)
    let restored = RecordCodec.record(fromSystemFields: RecordCodec.systemFields(of: ckRecord))
    #expect(restored?.recordID == ckRecord.recordID)
    #expect(restored?.recordType == "Drink")
}

@MainActor @Test func theStateStoreKeepsTheSwitchAndAccountWhenCleared() {
    let (store, _, _) = freshStore()
    #expect(store.isEnabled)
    store.isEnabled = false
    store.accountID = "_abc"
    store.firstSyncDone = true
    store.backupDone = true
    store.lastSync = t0
    store.engineState = Data([1, 2, 3])
    store.setSystemFields(Data([4]), forRecordName: "targetMl")
    store.addPendingRecordNames(["2026-09-15"])
    store.clear()
    #expect(!store.isEnabled)
    #expect(store.accountID == "_abc")
    #expect(!store.firstSyncDone)
    #expect(!store.backupDone)
    #expect(store.lastSync == nil)
    #expect(store.engineState == nil)
    #expect(store.knownRecordNames.isEmpty)
    #expect(store.takePendingRecordNames().isEmpty)
}

@MainActor @Test func systemFieldsAndPendingNamesPersist() {
    let (store, directory, defaults) = freshStore()
    store.setSystemFields(Data([7]), forRecordName: "targetMl")
    store.saveSystemFields()
    store.addPendingRecordNames(["a", "b"])
    store.addPendingRecordNames(["b", "c"])
    let reopened = SyncStateStore(directory: directory, defaults: defaults)
    #expect(reopened.systemFields(forRecordName: "targetMl") == Data([7]))
    #expect(reopened.takePendingRecordNames() == ["a", "b", "c"])
    #expect(reopened.takePendingRecordNames().isEmpty)
}

@MainActor @Test func theGateNeedsTheCloudKitFlagAndHonoursOverrides() {
    let name = "HydroBarTests.gate.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    #expect(!AppSync.gate(cloudKitFlag: "NO", defaults: defaults, environment: [:]).allowsSync)
    #expect(!AppSync.gate(cloudKitFlag: nil, defaults: defaults, environment: [:]).allowsSync)
    #expect(AppSync.gate(cloudKitFlag: "YES", defaults: defaults, environment: [:]).allowsSync)
    #expect(!AppSync.gate(cloudKitFlag: "YES", defaults: defaults,
                          environment: ["XCTestConfigurationFilePath": "/tmp/x"]).allowsSync)
    defaults.set("off", forKey: "HBSync")
    #expect(!AppSync.gate(cloudKitFlag: "YES", defaults: defaults, environment: [:]).allowsSync)
}

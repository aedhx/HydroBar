//
//  SyncMapperTests.swift
//  HydroBarTests
//
//  Conversion des données en fiches neutres (spec § 5.1, § 5.2), sans iCloud.
//

import Testing
import Foundation
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private let noSetting: (String) -> (json: String, modifiedAt: Date)? = { _ in nil }

@Test func anIntakeSurvivesTheRoundTrip() {
    let event = IntakeEvent(date: t0, amountMl: 330, bottle: 2, drinkID: "coffee", factor: 0.8,
                            restoredAt: t0.addingTimeInterval(60))
    let record = SyncMapper.record(for: event)
    #expect(record.kind == .intake)
    #expect(record.name == event.id.uuidString)
    #expect(record.schema == 3)
    #expect(SyncMapper.decode(record) == .intake(event))
}

@Test func aWaterIntakeCarriesNoDrinkFields() {
    let record = SyncMapper.record(for: IntakeEvent(date: t0, amountMl: 250))
    #expect(Set(record.fields.keys) == ["date", "amountMl", "isAggregate"])
    #expect(record.modifiedAt == t0)
}

@Test func aTombstoneCarriesOnlyItsDeletionDate() {
    let id = UUID()
    let record = SyncMapper.tombstone(id: id, deletedAt: t0)
    #expect(Set(record.fields.keys) == ["deletedAt"])
    #expect(record.modifiedAt == t0)
    #expect(SyncMapper.decode(record) == .intakeTombstone(id, deletedAt: t0))
}

@Test func goalsDrinksAndSettingsSurviveTheRoundTrip() {
    let goal = DayGoal(ml: 2200, setAt: t0)
    #expect(SyncMapper.decode(SyncMapper.record(for: goal, dayKey: "2026-09-15")) == .goal(dayKey: "2026-09-15", goal))

    let drink = DrinkKind(id: UUID().uuidString, name: "Kombucha", symbol: "leaf.fill", tint: DrinkPalette.violet,
                          factor: 0.9, archived: true, modifiedAt: t0)
    #expect(SyncMapper.decode(SyncMapper.record(for: drink)) == .drink(drink))

    let setting = SyncMapper.settingRecord(key: "targetMl", json: "2500", modifiedAt: t0)
    #expect(SyncMapper.decode(setting) == .setting(key: "targetMl", json: "2500", modifiedAt: t0))
}

@Test func aRecordFromANewerVersionIsFlagged() {
    var record = SyncMapper.record(for: IntakeEvent(date: t0, amountMl: 250))
    record.schema = 4
    #expect(SyncMapper.decode(record) == .newerSchema)
}

@Test func malformedRecordsAreRejected() {
    let records = [
        SyncRecord(kind: .intake, name: UUID().uuidString, fields: ["amountMl": .number(250)]),
        SyncRecord(kind: .intake, name: "not-a-uuid", fields: ["date": .date(t0), "amountMl": .number(250)]),
        SyncRecord(kind: .intake, name: UUID().uuidString,
                   fields: ["date": .date(t0), "amountMl": .number(250), "factor": .number(3)]),
        SyncRecord(kind: .intake, name: UUID().uuidString, fields: ["date": .date(t0), "amountMl": .number(.nan)]),
        SyncRecord(kind: .goal, name: "15/09/2026", fields: ["ml": .number(2000), "setAt": .date(t0)]),
        SyncMapper.record(for: DrinkCatalog.water),
        SyncRecord(kind: .setting, name: "targetMl", fields: ["value": .string("2500")]),
    ]
    for record in records {
        #expect(SyncMapper.decode(record) == .malformed)
    }
}

@Test func eachLocalChangeNamesTheRecordsToSend() throws {
    let morning = try #require(utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 10)))
    let event = IntakeEvent(date: morning, amountMl: 250)
    #expect(SyncMapper.refs(for: .added(event), calendar: utc) == [.intake(event.id), .goal("2026-09-15")])
    #expect(SyncMapper.refs(for: .removed([event], deletedAt: t0), calendar: utc) == [.intake(event.id)])
    #expect(SyncMapper.refs(for: .restored([event]), calendar: utc) == [.intake(event.id)])
    #expect(SyncMapper.refs(for: .goalChanged(dayKey: "2026-09-15", goalMl: 2000), calendar: utc) == [.goal("2026-09-15")])
    #expect(SyncMapper.refs(for: .drinksChanged([DrinkDemo.kombucha]), calendar: utc) == [.drink(DrinkDemo.kombucha.id)])
    // Un import touche n'importe quoi : tout est remis en attente.
    #expect(SyncMapper.refs(for: .merged(count: 3), calendar: utc) == nil)
}

@Test func recordNamesResolveToTheirKind() {
    let log = IntakeLog(customDrinks: [DrinkDemo.kombucha])
    let id = UUID()
    let keys: Set<String> = ["targetMl"]
    #expect(SyncMapper.ref(forRecordName: "targetMl", in: log, settingKeys: keys) == .setting("targetMl"))
    #expect(SyncMapper.ref(forRecordName: "2026-09-15", in: log, settingKeys: keys) == .goal("2026-09-15"))
    // L'identifiant d'une boisson perso est aussi un UUID : la boisson passe d'abord.
    #expect(SyncMapper.ref(forRecordName: DrinkDemo.kombucha.id, in: log, settingKeys: keys) == .drink(DrinkDemo.kombucha.id))
    #expect(SyncMapper.ref(forRecordName: id.uuidString, in: log, settingKeys: keys) == .intake(id))
    #expect(SyncMapper.ref(forRecordName: "menuBarIconStyle", in: log, settingKeys: keys) == nil)
}

@Test func aRefBuildsItsRecordFromTheLog() {
    var log = IntakeLog()
    let alive = IntakeEvent(date: t0, amountMl: 250)
    let gone = IntakeEvent(date: t0, amountMl: 500)
    log.add(alive)
    log.add(gone)
    log.remove(id: gone.id, at: t0.addingTimeInterval(10))

    #expect(SyncMapper.record(for: .intake(alive.id), in: log, setting: noSetting) == SyncMapper.record(for: alive))
    #expect(SyncMapper.record(for: .intake(gone.id), in: log, setting: noSetting)
            == SyncMapper.tombstone(id: gone.id, deletedAt: t0.addingTimeInterval(10)))
    #expect(SyncMapper.record(for: .intake(UUID()), in: log, setting: noSetting) == nil)
    #expect(SyncMapper.record(for: .setting("targetMl"), in: log, setting: { _ in ("2500", t0) })
            == SyncMapper.settingRecord(key: "targetMl", json: "2500", modifiedAt: t0))
}

@Test func allRefsCoverTheWholeLog() {
    var log = IntakeLog(customDrinks: [DrinkDemo.kombucha])
    let alive = IntakeEvent(date: t0, amountMl: 250)
    let gone = IntakeEvent(date: t0, amountMl: 500)
    log.add(alive)
    log.add(gone)
    log.remove(id: gone.id, at: t0)
    log.setGoal(2000, on: t0, calendar: utc, setAt: t0)
    let refs = SyncMapper.allRefs(in: log, settingKeys: ["targetMl"])
    #expect(Set(refs) == [.intake(alive.id), .intake(gone.id), .goal(IntakeLog.dayKey(for: t0, calendar: utc)),
                          .drink(DrinkDemo.kombucha.id), .setting("targetMl")])
}

@Test func aRestoreRecordedOverATombstoneKeepsBothDates() {
    let event = IntakeEvent(date: t0, amountMl: 250, restoredAt: t0.addingTimeInterval(20))
    var record = SyncMapper.record(for: event)
    record.fields["deletedAt"] = .date(t0.addingTimeInterval(10))
    #expect(SyncMapper.decode(record) == .intakeOverTombstone(event, deletedAt: t0.addingTimeInterval(10)))
    #expect(record.modifiedAt == t0.addingTimeInterval(20))
    // Sans corps lisible, il ne reste que la pierre tombale.
    record.fields["amountMl"] = nil
    #expect(SyncMapper.decode(record) == .intakeTombstone(event.id, deletedAt: t0.addingTimeInterval(10)))
}

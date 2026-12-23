//
//  SyncMergeTests.swift
//  HydroBarTests
//
//  Application d'un lot distant (spec § 5.2, § 9) : journaux croisés,
//  doublons, suppression contre ajout, conflit serveur, réglages.
//

import Testing
import Foundation
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)
private let settingKeys = SyncedSettings.keys
private let noLocalSetting: (String) -> (json: String, modifiedAt: Date)? = { _ in nil }

/// Toutes les fiches d'un journal, comme un appareil les enverrait.
private func records(of log: IntakeLog) -> [SyncRecord] {
    SyncMapper.allRefs(in: log, settingKeys: []).compactMap { SyncMapper.record(for: $0, in: log, setting: noLocalSetting) }
}

private func apply(_ records: [SyncRecord], to log: IntakeLog,
                   local: @escaping (String) -> (json: String, modifiedAt: Date)? = noLocalSetting) -> SyncMerge.Outcome {
    SyncMerge.apply(records, to: log, settingKeys: settingKeys, localSetting: local)
}

@Test func twoCrossedLogsConverge() {
    var mac = IntakeLog()
    var phone = IntakeLog()
    mac.add(IntakeEvent(date: t0, amountMl: 250))
    phone.add(IntakeEvent(date: t0.addingTimeInterval(60), amountMl: 330, drinkID: "coffee", factor: 0.8))
    let macAfter = apply(records(of: phone), to: mac).log
    let phoneAfter = apply(records(of: mac), to: phone).log
    #expect(macAfter.events == phoneAfter.events)
    #expect(macAfter.events.count == 2)
}

@Test func aBatchReceivedTwiceChangesNothingTheSecondTime() {
    var remote = IntakeLog()
    remote.add(IntakeEvent(date: t0, amountMl: 250))
    let first = apply(records(of: remote), to: IntakeLog())
    #expect(first.logChanged)
    #expect(first.addedEvents.count == 1)
    let second = apply(records(of: remote), to: first.log)
    #expect(!second.logChanged)
    #expect(second.addedEvents.isEmpty)
    #expect(second.staleRemote.isEmpty)
}

@Test func aRemoteDeletionRemovesTheLocalIntake() {
    let event = IntakeEvent(date: t0, amountMl: 250)
    var local = IntakeLog()
    local.add(event)
    let outcome = apply([SyncMapper.tombstone(id: event.id, deletedAt: t0.addingTimeInterval(30))], to: local)
    #expect(outcome.log.events.isEmpty)
    #expect(outcome.log.deletedIDs[event.id.uuidString] == t0.addingTimeInterval(30))
    #expect(outcome.staleRemote.isEmpty)
}

@Test func aLiveRecordNeverResurrectsALocalDeletion() {
    let event = IntakeEvent(date: t0, amountMl: 250)
    var local = IntakeLog()
    local.add(event)
    local.remove(id: event.id, at: t0.addingTimeInterval(30))
    // Un appareil resté hors ligne renvoie la prise vivante.
    let outcome = apply([SyncMapper.record(for: event)], to: local)
    #expect(outcome.log.events.isEmpty)
    #expect(!outcome.logChanged)
    // La pierre tombale repart vers iCloud.
    #expect(outcome.staleRemote == [.intake(event.id)])
}

@Test func aRemoteRestoreBeatsAnOlderLocalDeletion() {
    let event = IntakeEvent(date: t0, amountMl: 250)
    var local = IntakeLog()
    local.add(event)
    local.remove(id: event.id, at: t0.addingTimeInterval(30))
    let restored = event.withRestoredAt(t0.addingTimeInterval(31))
    let outcome = apply([SyncMapper.record(for: restored)], to: local)
    #expect(outcome.log.events == [restored])
    #expect(outcome.log.deletedIDs.isEmpty)
    #expect(outcome.addedEvents == [restored])
}

@Test func goalsKeepTheMostRecentAndFlagTheStaleSide() {
    var local = IntakeLog()
    local.setGoal(2000, on: t0, calendar: .current, setAt: t0)
    let key = IntakeLog.dayKey(for: t0, calendar: .current)

    let older = apply([SyncMapper.record(for: DayGoal(ml: 1500, setAt: t0.addingTimeInterval(-60)), dayKey: key)], to: local)
    #expect(older.log.dayGoal(forKey: key)?.ml == 2000)
    #expect(older.staleRemote == [.goal(key)])

    let newer = apply([SyncMapper.record(for: DayGoal(ml: 2500, setAt: t0.addingTimeInterval(60)), dayKey: key)], to: local)
    #expect(newer.log.dayGoal(forKey: key)?.ml == 2500)
    #expect(newer.staleRemote.isEmpty)
}

@Test func customDrinksKeepTheMostRecent() {
    var renamed = DrinkDemo.kombucha
    renamed.name = "Kéfir"
    renamed.modifiedAt = DrinkDemo.kombucha.modifiedAt.addingTimeInterval(60)
    let local = IntakeLog(customDrinks: [DrinkDemo.kombucha])
    let outcome = apply([SyncMapper.record(for: renamed)], to: local)
    #expect(outcome.log.customDrinks == [renamed])
    let back = apply([SyncMapper.record(for: DrinkDemo.kombucha)], to: outcome.log)
    #expect(back.log.customDrinks == [renamed])
    #expect(back.staleRemote == [.drink(renamed.id)])
}

/// `serverRecordChanged` : la fiche du serveur passe par la même règle ; si
/// la version locale gagne, elle est marquée à renvoyer.
@Test func aServerConflictResolvesWithTheSameRules() {
    var local = IntakeLog()
    local.setGoal(2200, on: t0, calendar: .current, setAt: t0.addingTimeInterval(120))
    let key = IntakeLog.dayKey(for: t0, calendar: .current)
    let server = SyncMapper.record(for: DayGoal(ml: 1800, setAt: t0), dayKey: key)
    let outcome = apply([server], to: local)
    #expect(outcome.log.dayGoal(forKey: key)?.ml == 2200)
    #expect(outcome.staleRemote == [.goal(key)])
}

@Test func aNewerSchemaIsSkippedAndReported() {
    var record = SyncMapper.record(for: IntakeEvent(date: t0, amountMl: 250))
    record.schema = 4
    let outcome = apply([record], to: IntakeLog())
    #expect(outcome.sawNewerSchema)
    #expect(outcome.log.events.isEmpty)
}

@Test func aNewerRemoteSettingIsTakenAnOlderOneIsStale() {
    let local: (String) -> (json: String, modifiedAt: Date)? = { _ in ("2000", t0) }
    let newer = apply([SyncMapper.settingRecord(key: "targetMl", json: "2500", modifiedAt: t0.addingTimeInterval(5))],
                      to: IntakeLog(), local: local)
    #expect(newer.settings == [SyncMerge.SettingUpdate(key: "targetMl", json: "2500", modifiedAt: t0.addingTimeInterval(5))])
    #expect(newer.staleRemote.isEmpty)

    let older = apply([SyncMapper.settingRecord(key: "targetMl", json: "2500", modifiedAt: t0.addingTimeInterval(-5))],
                      to: IntakeLog(), local: local)
    #expect(older.settings.isEmpty)
    #expect(older.staleRemote == [.setting("targetMl")])
}

@Test func settingTiesAndMissingValuesResolveTheSameWayEverywhere() {
    let tie = SyncMapper.settingRecord(key: "selectedUnit", json: "\"oz\"", modifiedAt: t0)
    // Même tampon : le JSON le plus grand gagne ("oz" > "ml").
    let taken = apply([tie], to: IntakeLog(), local: { _ in ("\"ml\"", t0) })
    #expect(taken.settings.map(\.json) == ["\"oz\""])
    // Jamais écrit ici : la valeur reçue est prise, quel que soit son tampon.
    let fresh = apply([SyncMapper.settingRecord(key: "selectedUnit", json: "\"ml\"", modifiedAt: .distantPast)], to: IntakeLog())
    #expect(fresh.settings.map(\.json) == ["\"ml\""])
    // Même valeur, même tampon : rien à faire.
    let same = apply([tie], to: IntakeLog(), local: { _ in ("\"oz\"", t0) })
    #expect(same.settings.isEmpty && same.restamped.isEmpty)
    #expect(same.staleRemote.isEmpty)
    // Même valeur, tampons différents : le plus récent passe d'un côté à
    // l'autre, sans rien réécrire. L'union n'en a pas besoin.
    let ours = apply([tie], to: IntakeLog(), local: { _ in ("\"oz\"", t0.addingTimeInterval(9)) })
    #expect(ours.settings.isEmpty && ours.restamped.isEmpty)
    #expect(ours.staleRemote == [.setting("selectedUnit")])
    let theirs = apply([tie], to: IntakeLog(), local: { _ in ("\"oz\"", t0.addingTimeInterval(-9)) })
    #expect(theirs.settings.isEmpty && theirs.staleRemote.isEmpty)
    #expect(theirs.restamped == [SyncMerge.SettingUpdate(key: "selectedUnit", json: "\"oz\"", modifiedAt: t0)])
    let union = apply([SyncMapper.settingRecord(key: MilestoneTracker.celebratedKey, json: "[\"days7\"]", modifiedAt: t0)],
                      to: IntakeLog(), local: { _ in ("[\"days7\"]", t0.addingTimeInterval(9)) })
    #expect(union.staleRemote.isEmpty)
}

@Test func anUnknownSettingKeyIsIgnored() {
    let outcome = apply([SyncMapper.settingRecord(key: "menuBarIconStyle", json: "\"drop\"", modifiedAt: t0)], to: IntakeLog())
    #expect(outcome.settings.isEmpty)
    #expect(outcome.staleRemote.isEmpty)
}

/// Un lot peut porter deux versions d'une même fiche : la dernière décide,
/// comme sur le serveur.
@Test func twoVersionsOfARecordInOneBatchEndOnTheLastOne() {
    var local = IntakeLog()
    local.setGoal(2000, on: t0, calendar: .current, setAt: t0)
    let key = IntakeLog.dayKey(for: t0, calendar: .current)
    let goals = apply([SyncMapper.record(for: DayGoal(ml: 1500, setAt: t0.addingTimeInterval(-60)), dayKey: key),
                       SyncMapper.record(for: DayGoal(ml: 2500, setAt: t0.addingTimeInterval(60)), dayKey: key)], to: local)
    #expect(goals.log.dayGoal(forKey: key)?.ml == 2500)
    #expect(goals.staleRemote.isEmpty)

    let settings = apply([SyncMapper.settingRecord(key: "targetMl", json: "2600", modifiedAt: t0.addingTimeInterval(9)),
                          SyncMapper.settingRecord(key: "targetMl", json: "2500", modifiedAt: t0.addingTimeInterval(5))],
                         to: IntakeLog(), local: { _ in ("2000", t0) })
    #expect(settings.settings == [SyncMerge.SettingUpdate(key: "targetMl", json: "2600", modifiedAt: t0.addingTimeInterval(9))])
    #expect(settings.staleRemote == [.setting("targetMl")])
}

/// Une valeur du mauvais type ne s'écrirait pas : elle perd, et la valeur
/// locale repart pour la remplacer.
@Test func aRemoteSettingOfTheWrongTypeLoses() {
    let wrong = SyncMapper.settingRecord(key: "targetMl", json: "\"many\"", modifiedAt: t0.addingTimeInterval(60))
    let withLocal = apply([wrong], to: IntakeLog(), local: { _ in ("2000", t0) })
    #expect(withLocal.settings.isEmpty)
    #expect(withLocal.staleRemote == [.setting("targetMl")])
    // Rien d'écrit ici : rien à renvoyer non plus.
    let withoutLocal = apply([wrong], to: IntakeLog())
    #expect(withoutLocal.settings.isEmpty)
    #expect(withoutLocal.staleRemote.isEmpty)
}

/// Une fiche qui porte à la fois `deletedAt` et `restoredAt` : la plus
/// récente des deux décide.
@Test func aRecordWithBothDatesMergesByTheLaterOne() {
    let event = IntakeEvent(date: t0, amountMl: 250)
    var restoredLast = SyncMapper.record(for: event.withRestoredAt(t0.addingTimeInterval(20)))
    restoredLast.fields["deletedAt"] = .date(t0.addingTimeInterval(10))
    let alive = apply([restoredLast], to: IntakeLog())
    #expect(alive.log.events == [event.withRestoredAt(t0.addingTimeInterval(20))])
    #expect(alive.log.deletedIDs.isEmpty)
    #expect(alive.addedEvents == [event.withRestoredAt(t0.addingTimeInterval(20))])

    var deletedLast = SyncMapper.record(for: event.withRestoredAt(t0.addingTimeInterval(10)))
    deletedLast.fields["deletedAt"] = .date(t0.addingTimeInterval(20))
    let deleted = apply([deletedLast], to: IntakeLog())
    #expect(deleted.log.events.isEmpty)
    #expect(deleted.log.deletedIDs == [event.id.uuidString: t0.addingTimeInterval(20)])
}

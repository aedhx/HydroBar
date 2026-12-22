//
//  IntakeLogV3Tests.swift
//  HydroBarTests
//
//  Journal v3 (spec § 4) : lecture du v2, écriture en v3, coefficient dans la
//  prise, pierres tombales, fusions au plus récent, fichier d'une version plus
//  récente jamais réécrit.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func at(day: Int = 15, _ hour: Int, _ minute: Int = 0) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute))!
}

private func temporaryStore() -> IntakeLogStore {
    IntakeLogStore(directory: FileManager.default.temporaryDirectory
        .appendingPathComponent("IntakeLogV3Tests-\(UUID().uuidString)", isDirectory: true))
}

private func write(_ json: String, to store: IntakeLogStore) throws {
    try FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
    try Data(json.utf8).write(to: store.fileURL)
}

private let versionTwoJSON = #"""
{"dailyGoals":{"2026-09-15":2200},"events":[{"amountMl":250,"date":"2026-09-15T09:00:00Z","id":"6F9619FF-8B86-D011-B42D-00C04FC964FF",\#
"isAggregate":false}],"version":2}
"""#

// MARK: - Format

@Test func readsAVersionTwoLogWithBareGoals() throws {
    let log = try IntakeLogStore.decoder.decode(IntakeLog.self, from: Data(versionTwoJSON.utf8))
    #expect(log.version == 2)
    #expect(log.events.count == 1)
    #expect(log.goal(on: at(12), calendar: utc) == 2200)
    #expect(log.dayGoal(forKey: "2026-09-15")?.setAt == DayGoal.unknownDate)
    #expect(log.deletedIDs.isEmpty)
    #expect(log.customDrinks.isEmpty)
    #expect(!log.isFromNewerVersion)
}

@Test func alwaysWritesVersionThree() throws {
    let log = try IntakeLogStore.decoder.decode(IntakeLog.self, from: Data(versionTwoJSON.utf8))
    let data = try IntakeLogStore.encoder.encode(log)
    let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    #expect(object["version"] as? Int == 3)
    let goals = try #require(object["dailyGoals"] as? [String: [String: Any]])
    #expect(goals["2026-09-15"]?["ml"] as? Double == 2200)
    #expect(goals["2026-09-15"]?["setAt"] as? String == "1970-01-01T00:00:00Z")
}

@Test func anEventCarriesItsDrinkAndFrozenFactor() throws {
    let coffee = IntakeEvent(date: at(9), amountMl: 250, drinkID: "coffee", factor: 0.8)
    #expect(coffee.hydratedMl == 200)
    #expect(IntakeEvent(date: at(9), amountMl: 250).hydratedMl == 250)
    let decoded = try IntakeLogStore.decoder.decode(IntakeEvent.self,
                                                    from: IntakeLogStore.encoder.encode(coffee))
    #expect(decoded == coffee)
    #expect([coffee, IntakeEvent(date: at(10), amountMl: 300)].totalHydratedMl == 500)
    #expect([coffee, IntakeEvent(date: at(10), amountMl: 300)].totalVolumeMl == 550)
}

@Test func waterEventsWriteNoDrinkFields() throws {
    let water = IntakeEvent(date: at(9), amountMl: 250)
    let json = try #require(String(data: IntakeLogStore.encoder.encode(water), encoding: .utf8))
    #expect(!json.contains("drinkID"))
    #expect(!json.contains("factor"))
    #expect(!json.contains("restoredAt"))
}

// MARK: - Pierres tombales

@Test func removingAnEventLeavesATombstone() throws {
    let glass = IntakeEvent(date: at(9), amountMl: 250)
    var log = IntakeLog(events: [glass])
    #expect(log.remove(id: glass.id, at: at(10)) == glass)
    #expect(log.events.isEmpty)
    #expect(log.deletedIDs[glass.id.uuidString] == at(10))
}

@Test func restoringClearsTheTombstoneAndStampsTheRestore() throws {
    let glass = IntakeEvent(date: at(9), amountMl: 250)
    var log = IntakeLog(events: [glass])
    log.remove(id: glass.id, at: at(10))
    // Annulé dans la même seconde : la restauration passe une seconde après.
    let back = log.restore([glass], at: at(10))
    #expect(back.map(\.id) == [glass.id])
    #expect(log.deletedIDs.isEmpty)
    #expect(log.events.first?.restoredAt == at(10).addingTimeInterval(1))
}

@Test func anImportedEventDeletedHereStaysDeleted() {
    let glass = IntakeEvent(date: at(9), amountMl: 250)
    var log = IntakeLog(events: [glass])
    log.remove(id: glass.id, at: at(10))
    let oldBackup = IntakeLog(events: [glass])
    #expect(log.merge(oldBackup) == 0)
    #expect(log.events.isEmpty)
}

@Test func aDeviceBackFromOfflineResurrectsNothing() {
    // Le Mac a supprimé la prise ; l'iPhone, resté hors ligne, l'a encore.
    let glass = IntakeEvent(date: at(9), amountMl: 250)
    var phone = IntakeLog(events: [glass])
    var mac = IntakeLog(events: [glass])
    mac.remove(id: glass.id, at: at(11))

    let toMac = mac.mergeIntake(id: glass.id, incoming: glass, deletedAt: nil)
    #expect(!toMac.changed)
    #expect(toMac.remoteIsStale)
    #expect(mac.events.isEmpty)

    let toPhone = phone.mergeIntake(id: glass.id, incoming: nil, deletedAt: at(11))
    #expect(toPhone.changed)
    #expect(!toPhone.remoteIsStale)
    #expect(phone.events.isEmpty)
    #expect(phone.deletedIDs[glass.id.uuidString] == at(11))
}

@Test func aLaterRestoreBeatsAnOlderDeletion() throws {
    let glass = IntakeEvent(date: at(9), amountMl: 250)
    var other = IntakeLog()
    other.mergeIntake(id: glass.id, incoming: nil, deletedAt: at(10))
    let restored = glass.withRestoredAt(at(10, 1))
    let result = other.mergeIntake(id: glass.id, incoming: restored, deletedAt: nil)
    #expect(result.changed)
    #expect(result.added == restored)
    #expect(other.deletedIDs.isEmpty)
    #expect(other.events == [restored])
}

// MARK: - Objectifs et boissons

@Test func goalsMergeToTheMostRecent() {
    var log = IntakeLog()
    log.setGoal(2500, on: at(8), calendar: utc, setAt: at(8))
    #expect(log.mergeGoal(DayGoal(ml: 1800, setAt: at(7)), forKey: "2026-09-15") == .keptLocal)
    #expect(log.goal(on: at(12), calendar: utc) == 2500)
    #expect(log.mergeGoal(DayGoal(ml: 3000, setAt: at(9)), forKey: "2026-09-15") == .tookIncoming)
    #expect(log.goal(on: at(12), calendar: utc) == 3000)
    #expect(log.mergeGoal(DayGoal(ml: 3000, setAt: at(9)), forKey: "2026-09-15") == .identical)
}

@Test func goalTiesResolveTheSameWayOnBothDevices() {
    var a = IntakeLog(), b = IntakeLog()
    a.setGoal(2000, on: at(8), calendar: utc, setAt: DayGoal.unknownDate)
    b.setGoal(2400, on: at(8), calendar: utc, setAt: DayGoal.unknownDate)
    let fromB = b.dayGoal(forKey: "2026-09-15")!, fromA = a.dayGoal(forKey: "2026-09-15")!
    a.mergeGoal(fromB, forKey: "2026-09-15")
    b.mergeGoal(fromA, forKey: "2026-09-15")
    #expect(a.goal(on: at(8), calendar: utc) == 2400)
    #expect(b.goal(on: at(8), calendar: utc) == 2400)
}

@Test func customDrinksMergeToTheMostRecent() throws {
    let kombucha = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                      tint: DrinkPalette.amber, factor: 0.9, now: at(8)))
    var log = IntakeLog()
    #expect(log.mergeCustomDrink(kombucha) == .tookIncoming)
    var renamed = kombucha
    renamed.name = "Kombucha maison"
    renamed.modifiedAt = at(9)
    #expect(log.mergeCustomDrink(renamed) == .tookIncoming)
    #expect(log.mergeCustomDrink(kombucha) == .keptLocal)
    #expect(log.customDrinks == [renamed])
}

// MARK: - Fichier

@Test func aNewerFileIsNeverRewrittenNorSetAside() throws {
    let store = temporaryStore()
    // Un format futur que cette version ne sait pas lire.
    try write(#"{"version":4,"events":[],"dailyGoals":{"2026-09-15":{"ml":"?"}}}"#, to: store)
    guard case .newerVersion(let log) = store.load() else {
        Issue.record("Un fichier v4 doit être signalé comme plus récent")
        return
    }
    #expect(log.isFromNewerVersion)
    #expect(throws: IntakeLogStore.WriteError.newerVersion) { try store.save(log) }
    #expect(FileManager.default.fileExists(atPath: store.fileURL.path))
}

@Test func keepsTheVersionTwoFileOnceBeforeTheFirstV3Write() throws {
    let store = temporaryStore()
    try write(versionTwoJSON, to: store)
    guard case .loaded(let log) = store.load() else {
        Issue.record("Le v2 doit se lire")
        return
    }
    let backup = store.directory.appendingPathComponent(IntakeLogStore.previousVersionBackupFileName)
    #expect(try String(contentsOf: backup, encoding: .utf8) == versionTwoJSON)

    try store.save(log)
    // Relu en v3 : la copie du v2 ne bouge plus.
    _ = store.load()
    #expect(try String(contentsOf: backup, encoding: .utf8) == versionTwoJSON)
}

// MARK: - Correctifs (revue)

@Test func deleteRestoreDeleteInTheSameSecondStaysDeleted() {
    let glass = IntakeEvent(date: at(9), amountMl: 250)
    var log = IntakeLog(events: [glass])
    log.remove(id: glass.id, at: at(10))
    let back = log.restore([glass], at: at(10))          // restoredAt = 10:00:01
    log.remove(id: glass.id, at: at(10))                 // même seconde que la première
    #expect(log.deletedIDs[glass.id.uuidString] == at(10).addingTimeInterval(1))

    var other = IntakeLog(events: back)
    #expect(other.mergeIntake(id: glass.id, incoming: nil, deletedAt: log.deletedIDs[glass.id.uuidString]).changed)
    #expect(other.events.isEmpty)
    var local = log
    local.mergeIntake(id: glass.id, incoming: back[0], deletedAt: nil)
    #expect(local.events.isEmpty)
}

@Test func aLossyCustomDrinkDoesNotSpoilTheLog() throws {
    let json = #"""
    {"version":3,"events":[{"amountMl":250,"date":"2026-09-15T09:00:00Z","id":"6F9619FF-8B86-D011-B42D-00C04FC964FF"}],"dailyGoals":{},
    "customDrinks":[{"id":"bad","name":5},
    {"id":"c1","name":"Kombucha","symbol":"leaf.fill","tint":2,"factor":0.9,"archived":false,"modifiedAt":"2026-09-15T08:00:00Z"}]}
    """#
    let log = try IntakeLogStore.decoder.decode(IntakeLog.self, from: Data(json.utf8))
    #expect(log.events.count == 1)
    #expect(log.customDrinks.map(\.id) == ["c1"])
}

@Test func saveFailsRatherThanOverwriteAV2FileWithoutBackup() throws {
    let store = temporaryStore()
    try write(versionTwoJSON, to: store)
    // Dossier en lecture seule : la copie ne peut pas s'écrire.
    try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: store.directory.path)
    defer { try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: store.directory.path) }
    #expect(throws: (any Error).self) { try store.save(IntakeLog()) }
    #expect(try String(contentsOf: store.fileURL, encoding: .utf8) == versionTwoJSON)
}

@Test func saveTakesTheBackupAndNeverRefreshesIt() throws {
    let store = temporaryStore()
    try write(versionTwoJSON, to: store)
    try store.save(IntakeLog())
    let backup = store.directory.appendingPathComponent(IntakeLogStore.previousVersionBackupFileName)
    #expect(try String(contentsOf: backup, encoding: .utf8) == versionTwoJSON)
    try store.save(IntakeLog(events: [IntakeEvent(date: at(9), amountMl: 100)]))
    #expect(try String(contentsOf: backup, encoding: .utf8) == versionTwoJSON)
}

/// Ordre canonique des boissons perso (nom sans casse ni accent, puis
/// identifiant) : à la création, à la modification et à la lecture.
@Test func customDrinksKeepACanonicalOrder() throws {
    func drink(_ id: String, _ name: String) -> DrinkKind {
        DrinkKind(id: id, name: name, symbol: "leaf.fill", tint: DrinkPalette.violet, factor: 1,
                  archived: false, modifiedAt: Date(timeIntervalSince1970: 0))
    }
    let zeta = drink("00000000-0000-4000-8000-000000000001", "Zeste")
    let alpha = drink("00000000-0000-4000-8000-000000000002", "Açaí")
    let twinB = drink("00000000-0000-4000-8000-00000000000B", "Thé")
    let twinA = drink("00000000-0000-4000-8000-00000000000A", "the")
    var log = IntakeLog(customDrinks: [zeta, twinB, alpha, twinA])
    // Même nom à la casse et à l'accent près : l'identifiant départage.
    #expect(log.customDrinks == [alpha, twinA, twinB, zeta])

    var renamed = zeta
    renamed.name = "Agrumes"
    log.upsertCustomDrink(renamed)
    #expect(log.customDrinks.map(\.id) == [alpha.id, renamed.id, twinA.id, twinB.id])

    // Un fichier écrit dans un autre ordre est relu dans l'ordre canonique.
    let data = try JSONEncoder().encode(IntakeLog(customDrinks: [zeta, alpha]))
    var object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    let stored = try #require(object["customDrinks"] as? [Any])
    object["customDrinks"] = Array(stored.reversed())
    let reversed = try JSONSerialization.data(withJSONObject: object)
    let decoded = try JSONDecoder().decode(IntakeLog.self, from: reversed)
    #expect(stored.count == 2)
    #expect(decoded.customDrinks == [alpha, zeta])
}

@Test func onlyTheFirstSaveReadsTheFileToLookForAnOlderVersion() throws {
    // Installation neuve : jamais de copie v2, la première écriture regarde.
    let store = temporaryStore()
    try store.save(IntakeLog())
    let firstReads = store.previousVersionProbeReads
    #expect(firstReads <= 1)
    for minute in 0..<5 {
        try store.save(IntakeLog(events: [IntakeEvent(date: at(9, minute), amountMl: 100)]))
    }
    #expect(store.previousVersionProbeReads == firstReads)

    // Relancement sur un fichier v3 : la lecture du lancement suffit, et la
    // copie du store (celle du journal) le sait aussi.
    let relaunched = IntakeLogStore(directory: store.directory)
    _ = relaunched.load()
    let journalCopy = relaunched
    try journalCopy.save(IntakeLog())
    try journalCopy.save(IntakeLog())
    #expect(relaunched.previousVersionProbeReads == 0)
}

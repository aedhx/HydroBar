//
//  DataPortabilityV3Tests.swift
//  HydroBarTests
//
//  Export et import v3 (spec § 4) : CSV en part comptée avec `volume_ml`,
//  sauvegarde complète, version plus récente refusée, pierres tombales respectées.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func at(day: Int = 14, _ hour: Int) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
}

@Test func theCSVCountsTheHydratedPartAndAddsTheVolume() throws {
    var log = IntakeLog(events: [
        IntakeEvent(date: at(9), amountMl: 250, drinkID: "coffee", factor: 0.8),
        IntakeEvent(date: at(10), amountMl: 300),
    ])
    log.setGoal(500, on: at(0), calendar: utc, setAt: at(0))
    #expect(try DataPortability.dailyCSV(from: log, calendar: utc, defaultGoal: 2000) == """
        date,amount_ml,target_ml,goal_reached,volume_ml
        2026-09-14,500,500,true,550

        """)
}

@Test func anImportFromANewerVersionIsRefused() {
    let data = Data(#"{"version":4,"events":[]}"#.utf8)
    #expect(throws: DataPortability.ImportError.newerVersion) {
        try DataPortability.readBackup(data, calendar: utc, defaultGoal: 2000)
    }
}

@Test func anImportWithAnInvalidFactorIsRefused() throws {
    let log = IntakeLog(events: [IntakeEvent(date: at(9), amountMl: 250, drinkID: "x", factor: 5)])
    let data = try DataPortability.backupJSON(from: log)
    #expect(throws: DataPortability.ImportError.invalidAmounts) {
        try DataPortability.readBackup(data, calendar: utc, defaultGoal: 2000)
    }
}

@Test func anImportDoesNotBringBackADeletedEntry() throws {
    let store = HydrationStore(calendar: utc, now: { at(day: 15, 10) })
    let event = try #require(store.add(amountMl: 250, goalMl: 2000))
    store.remove(id: event.id)
    #expect(store.importBackup(IntakeLog(events: [event])) == 0)
    #expect(store.log.events.isEmpty)
}

@Test func aBackupKeepsDrinksGoalsAndTombstones() throws {
    let kombucha = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                      tint: DrinkPalette.amber, factor: 0.9, now: at(8)))
    var log = IntakeLog(events: [IntakeEvent(date: at(9), amountMl: 250, drinkID: kombucha.id, factor: 0.9),
                                 IntakeEvent(date: at(10), amountMl: 300)],
                        customDrinks: [kombucha])
    log.setGoal(2400, on: at(0), calendar: utc, setAt: at(7))
    log.remove(id: log.events[1].id, at: at(11))
    let restored = try DataPortability.readBackup(DataPortability.backupJSON(from: log),
                                                  calendar: utc, defaultGoal: 2000)
    #expect(restored == log)
}

@Test func exportRefusesALogFromANewerVersion() {
    let log = IntakeLog.placeholder(forNewerVersion: 4)
    #expect(throws: DataPortability.ExportError.newerVersion) {
        try DataPortability.backupJSON(from: log)
    }
    #expect(throws: DataPortability.ExportError.newerVersion) {
        try DataPortability.dailyCSV(from: log, calendar: utc, defaultGoal: 2000)
    }
}

@Test func anImportSkipsCustomDrinksOutsideTheEditorRules() throws {
    let kombucha = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                      tint: DrinkPalette.amber, factor: 0.9, now: at(8)))
    func custom(_ id: String, name: String, factor: Double) -> DrinkKind {
        DrinkKind(id: id, name: name, symbol: "leaf.fill", tint: 0, factor: factor, archived: false, modifiedAt: at(8))
    }
    let log = IntakeLog(events: [IntakeEvent(date: at(9), amountMl: 250, drinkID: kombucha.id, factor: 0.9)],
                        customDrinks: [kombucha,
                                       custom("tooStrong", name: "Rhum", factor: 5),
                                       custom("negative", name: "Sel", factor: -1),
                                       custom("blank", name: "   ", factor: 1),
                                       custom("long", name: String(repeating: "x", count: 31), factor: 1),
                                       custom(DrinkCatalog.waterID, name: "Eau", factor: 1)])
    let restored = try DataPortability.readBackup(DataPortability.backupJSON(from: log),
                                                  calendar: utc, defaultGoal: 2000)
    #expect(restored.customDrinks == [kombucha])
    #expect(restored.events == log.events)
}

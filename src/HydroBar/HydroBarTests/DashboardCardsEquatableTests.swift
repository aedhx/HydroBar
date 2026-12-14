//
//  DashboardCardsEquatableTests.swift
//  HydroBarTests
//
//  Cartes du tableau de bord (revue finale, I-1) : elles ne suivent plus le
//  manager et se comparent sur leurs seules données, pour que SwiftUI les
//  saute quand le manager publie sans les changer (ajout maintenu à 20 Hz).
//  Les fermetures n'entrent pas dans la comparaison.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

/// Mardi 15 septembre 2026, 18 h, en UTC.
private let now = utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 18))!

private func event(_ back: Int, _ ml: Double, _ drinkID: String? = nil) -> IntakeEvent {
    let day = utc.date(byAdding: .day, value: -back, to: utc.startOfDay(for: now))!
    return IntakeEvent(date: utc.date(byAdding: .hour, value: 10, to: day)!, amountMl: ml,
                       drinkID: drinkID, factor: nil)
}

private func snapshot(_ events: [IntakeEvent]) -> DashboardSnapshot {
    Dashboard.snapshot(log: IntakeLog(events: events), query: DashboardQuery(period: .year),
                       now: now, calendar: utc, defaultGoalMl: 2000)
}

private let base = [event(0, 500), event(1, 1200, "coffee"), event(40, 2100)]

@MainActor @Test func dashboardCardsCompareEqualOnSameDataWhateverTheClosures() {
    let first = snapshot(base), second = snapshot(base)
    #expect(DashboardVolumeChart(snapshot: first, unit: .cl, onOpenDay: { _ in })
            == DashboardVolumeChart(snapshot: second, unit: .cl, onOpenDay: { _ in }))
    #expect(DashboardCalendarView(snapshot: first, unit: .cl, onOpenDay: { _ in })
            == DashboardCalendarView(snapshot: second, unit: .cl, onOpenDay: { _ in }))
    #expect(DashboardFigures(snapshot: first, unit: .cl) == DashboardFigures(snapshot: second, unit: .cl))
    #expect(HourlyPatternView(pattern: first.hourly, unit: .cl, activeStartHour: 8, activeEndHour: 22)
            == HourlyPatternView(pattern: second.hourly, unit: .cl, activeStartHour: 8, activeEndHour: 22))
    #expect(DrinkBreakdownView(slices: first.drinks, unit: .cl, customDrinks: [])
            == DrinkBreakdownView(slices: second.drinks, unit: .cl, customDrinks: []))
}

@MainActor @Test func dashboardCardsDifferWhenTheSnapshotChanges() {
    // Un jour passé : la carte des heures laisse aujourd'hui de côté.
    let before = snapshot(base), after = snapshot(base + [event(2, 250, "tea")])
    #expect(before != after)
    #expect(DashboardVolumeChart(snapshot: before, unit: .cl, onOpenDay: { _ in })
            != DashboardVolumeChart(snapshot: after, unit: .cl, onOpenDay: { _ in }))
    #expect(DashboardCalendarView(snapshot: before, unit: .cl, onOpenDay: { _ in })
            != DashboardCalendarView(snapshot: after, unit: .cl, onOpenDay: { _ in }))
    #expect(DashboardFigures(snapshot: before, unit: .cl) != DashboardFigures(snapshot: after, unit: .cl))
    #expect(HourlyPatternView(pattern: before.hourly, unit: .cl, activeStartHour: 8, activeEndHour: 22)
            != HourlyPatternView(pattern: after.hourly, unit: .cl, activeStartHour: 8, activeEndHour: 22))
    #expect(DrinkBreakdownView(slices: before.drinks, unit: .cl, customDrinks: [])
            != DrinkBreakdownView(slices: after.drinks, unit: .cl, customDrinks: []))
}

@MainActor @Test func dashboardCardsDifferWhenTheUnitOrSettingsChange() {
    let data = snapshot(base)
    #expect(DashboardVolumeChart(snapshot: data, unit: .cl, onOpenDay: { _ in })
            != DashboardVolumeChart(snapshot: data, unit: .oz, onOpenDay: { _ in }))
    #expect(DashboardCalendarView(snapshot: data, unit: .cl, onOpenDay: { _ in })
            != DashboardCalendarView(snapshot: data, unit: .liter, onOpenDay: { _ in }))
    #expect(DashboardFigures(snapshot: data, unit: .cl) != DashboardFigures(snapshot: data, unit: .ml))
    #expect(HourlyPatternView(pattern: data.hourly, unit: .cl, activeStartHour: 8, activeEndHour: 22)
            != HourlyPatternView(pattern: data.hourly, unit: .cl, activeStartHour: 9, activeEndHour: 22))
    #expect(HourlyPatternView(pattern: data.hourly, unit: .cl, activeStartHour: 8, activeEndHour: 22)
            != HourlyPatternView(pattern: data.hourly, unit: .ml, activeStartHour: 8, activeEndHour: 22))
    let custom = DrinkCatalog.newCustom(name: "Kombucha", symbol: DrinkCatalog.customSymbols[0],
                                        tint: DrinkPalette.amber, factor: 1, now: now)!
    #expect(DrinkBreakdownView(slices: data.drinks, unit: .cl, customDrinks: [])
            != DrinkBreakdownView(slices: data.drinks, unit: .cl, customDrinks: [custom]))
}

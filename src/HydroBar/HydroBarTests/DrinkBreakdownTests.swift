//
//  DrinkBreakdownTests.swift
//  HydroBarTests
//
//  Carte « Boissons » des statistiques (spec § 3.5) : répartition en part
//  comptée sur 30 jours, absente si seule l'eau a été bue.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private let now = utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 18))!

private func daysAgo(_ days: Int, _ ml: Double, _ drinkID: String? = nil, factor: Double? = nil) -> IntakeEvent {
    IntakeEvent(date: now.addingTimeInterval(-Double(days) * 86_400), amountMl: ml, drinkID: drinkID, factor: factor)
}

@Test func slicesSumTheHydratedPartPerDrink() {
    let events = [daysAgo(0, 500), daysAgo(1, 250, "coffee", factor: 0.8), daysAgo(2, 250, "coffee", factor: 0.8)]
    let slices = DrinkBreakdown.slices(events: events, now: now, calendar: utc)
    #expect(slices.map(\.drinkID) == ["water", "coffee"])
    #expect(slices.map(\.hydratedMl) == [500, 400])
    #expect(abs(slices[0].share - 500.0 / 900) < 0.000_1)
}

@Test func noSlicesWhenOnlyWaterWasDrunk() {
    #expect(DrinkBreakdown.slices(events: [daysAgo(0, 500), daysAgo(3, 250)], now: now, calendar: utc).isEmpty)
}

@Test func drinksOlderThanThirtyDaysAreLeftOut() {
    let events = [daysAgo(0, 500), daysAgo(40, 250, "coffee", factor: 0.8)]
    #expect(DrinkBreakdown.slices(events: events, now: now, calendar: utc).isEmpty)
}

@Test func theDemoLogHasVariedDrinksInThePast() {
    let log = DrinkDemo.log(now: now, calendar: utc)
    let drinkIDs = Set(log.events.map { $0.drinkID ?? DrinkCatalog.waterID })
    #expect(drinkIDs.count >= 5)
    let allInThePast = log.events.allSatisfy { $0.date <= now }
    #expect(allInThePast)
    #expect(log.customDrinks.count == 1)
    #expect(!DrinkBreakdown.slices(events: log.events, now: now, calendar: utc).isEmpty)
}

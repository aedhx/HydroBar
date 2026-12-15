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

// MARK: - Ligne des boissons de la carte de partage « Ce mois-ci »

private func slice(_ drinkID: String, _ ml: Double) -> IntakeEvent {
    IntakeEvent(date: now, amountMl: ml, drinkID: drinkID == "water" ? nil : drinkID)
}

private func parts(_ events: [IntakeEvent]) -> [DrinkBreakdown.SharePart] {
    DrinkBreakdown.shareParts(DrinkBreakdown.slices(of: events))
}

@Test func sharePartsAreEmptyForWaterOnly() {
    #expect(parts([slice("water", 500), slice("water", 250)]).isEmpty)
    #expect(parts([]).isEmpty)
}

@Test func sharePartsListUpToThreeDrinks() {
    let line = parts([slice("water", 800), slice("coffee", 150), slice("tea", 50)])
    #expect(line == [.init(drinkID: "water", percent: 80), .init(drinkID: "coffee", percent: 15),
                     .init(drinkID: "tea", percent: 5)])
}

@Test func sharePartsGroupTheRestAsOthers() {
    let line = parts([slice("water", 500), slice("coffee", 200), slice("tea", 150), slice("juice", 100),
                      slice("sparkling", 50)])
    #expect(line == [.init(drinkID: "water", percent: 50), .init(drinkID: "coffee", percent: 20),
                     .init(drinkID: "tea", percent: 15), .init(drinkID: nil, percent: 15)])
}

@Test func sharePartsRoundToExactlyOneHundred() {
    // Trois tiers : 33,3 % chacun, le reste d'arrondi va au premier.
    let thirds = parts([slice("water", 300), slice("coffee", 300), slice("tea", 300)])
    #expect(thirds.map(\.percent).reduce(0, +) == 100)
    #expect(thirds.map(\.percent) == [34, 33, 33])
    let odd = parts([slice("water", 667), slice("coffee", 167), slice("tea", 166)])
    #expect(odd.map(\.percent).reduce(0, +) == 100)
    // Une part non nulle arrondie à 0 % reste (affichée « < 1 % ») et compte 0.
    let tiny = parts([slice("water", 996), slice("coffee", 3), slice("tea", 1)])
    #expect(tiny == [.init(drinkID: "water", percent: 100), .init(drinkID: "coffee", percent: 0),
                     .init(drinkID: "tea", percent: 0)])
    let small = parts([slice("water", 990), slice("coffee", 9), slice("tea", 1)])
    #expect(small == [.init(drinkID: "water", percent: 99), .init(drinkID: "coffee", percent: 1),
                      .init(drinkID: "tea", percent: 0)])
}

@Test func drinksCardAndShareLineRoundTheSameWay() {
    // Recette : la carte Boissons lisait « Eau gazeuse 16 % », la ligne de
    // partage « 15 % » pour les mêmes prises (arrondi par part / plus fort
    // reste sur des groupes différents).
    let slices = DrinkBreakdown.slices(of: [slice("water", 9_000), slice("sparkling", 3_630), slice("kombucha", 2_970),
                                            slice("juice", 2_904), slice("tea", 2_475), slice("coffee", 2_200)])
    let card = DrinkBreakdown.percents(of: slices)
    #expect(card.reduce(0, +) == 100)
    let line = DrinkBreakdown.shareParts(slices)
    #expect(line.prefix(3).map(\.percent) == Array(card.prefix(3)))
    #expect(line.last == .init(drinkID: nil, percent: card.dropFirst(3).reduce(0, +)))
    #expect(line.map(\.percent).reduce(0, +) == 100)
}

@Test func percentTextShowsTracesAsLessThanOnePercent() {
    let trace = DrinkBreakdown.percentText(0)
    #expect(trace != DrinkBreakdown.percentText(1))
    #expect(trace.contains("1") && trace.contains("<"))
    #expect(DrinkBreakdown.percentText(15) == 15.formatted(.percent))
}

@Test func monthEventsStayInTheirMonth() {
    let september = utc.date(from: DateComponents(year: 2026, month: 9, day: 1))!
    let events = [IntakeEvent(date: utc.date(from: DateComponents(year: 2026, month: 8, day: 31, hour: 23))!,
                              amountMl: 500, drinkID: "coffee"),
                  IntakeEvent(date: utc.date(from: DateComponents(year: 2026, month: 9, day: 1, hour: 8))!, amountMl: 500),
                  IntakeEvent(date: utc.date(from: DateComponents(year: 2026, month: 9, day: 30, hour: 23))!,
                              amountMl: 500, drinkID: "tea")]
    let month = DrinkBreakdown.slices(month: september, events: events, calendar: utc)
    #expect(month.map(\.drinkID) == ["tea", "water"] || month.map(\.drinkID) == ["water", "tea"])
    #expect(DrinkBreakdown.shareParts(month).map(\.percent) == [50, 50])
}

//
//  DashboardQueryTests.swift
//  HydroBarTests
//
//  Requête du tableau de bord (spec § 3.1) : codage, repli sur 30 jours,
//  mémoire sur l'appareil seulement, filtres normalisés.
//

import Testing
import Foundation
@testable import HydroBar

@Test func dashboardQueryRoundTripsThroughJSON() throws {
    let query = DashboardQuery(period: .quarter, drinkIDs: ["coffee", "tea"], weekdays: DashboardQuery.workdays)
    let decoded = try JSONDecoder().decode(DashboardQuery.self, from: JSONEncoder().encode(query))
    #expect(decoded == query)
}

@Test func dashboardQueryFallsBackToThirtyDays() throws {
    let json = Data(#"{"period":"decade","drinkIDs":["coffee"],"weekdays":[0,3,9]}"#.utf8)
    let decoded = try JSONDecoder().decode(DashboardQuery.self, from: json)
    #expect(decoded.period == .month)
    #expect(decoded.drinkIDs == ["coffee"])
    #expect(decoded.weekdays == [3])
    let empty = try JSONDecoder().decode(DashboardQuery.self, from: Data("{}".utf8))
    #expect(empty == DashboardQuery())
}

@Test func dashboardQueryIsStoredOnTheDeviceOnly() throws {
    let defaults = try #require(UserDefaults(suiteName: "DashboardQueryTests-\(UUID().uuidString)"))
    #expect(DashboardQuery.load(from: defaults) == DashboardQuery())
    let query = DashboardQuery(period: .year, weekdays: DashboardQuery.weekend)
    query.save(to: defaults)
    #expect(DashboardQuery.load(from: defaults) == query)
    defaults.set(Data("abîmé".utf8), forKey: DashboardQuery.storageKey)
    #expect(DashboardQuery.load(from: defaults) == DashboardQuery())
    // Préférence d'affichage : jamais synchronisée.
    #expect(!SyncedSettings.keys.contains(DashboardQuery.storageKey))
}

@Test func dashboardQueryTogglesNormalize() {
    let all = DashboardQuery()
    #expect(all.togglingWeekday(1).weekdays == [2, 3, 4, 5, 6, 7])
    // Le dernier jour coché reste coché.
    #expect(DashboardQuery(weekdays: [3]).togglingWeekday(3).weekdays == [3])
    // Les sept jours cochés : plus de filtre.
    #expect(!DashboardQuery(weekdays: [1, 2, 3, 4, 5, 6]).togglingWeekday(7).hasWeekdayFilter)
    #expect(all.togglingDrink("tea").drinkIDs == ["tea"])
    #expect(!all.togglingDrink("tea").togglingDrink("tea").hasDrinkFilter)
    #expect(DashboardQuery(period: .year, drinkIDs: ["tea"], weekdays: [1]).withoutFilters == DashboardQuery(period: .year))
    #expect(DashboardQuery(drinkIDs: ["tea"], weekdays: [1]).withAllDrinks() == DashboardQuery(weekdays: [1]))
}

@Test func dashboardArchivedDrinksStayFilterableWhilePresent() {
    let ids = DashboardQuery.filterableDrinkIDs(selectable: DrinkCatalog.builtIns,
                                                present: ["water", "old-custom"], selected: ["gone"])
    #expect(ids == DrinkCatalog.builtIns.map(\.id) + ["gone", "old-custom"])
}

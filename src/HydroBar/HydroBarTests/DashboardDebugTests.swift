//
//  DashboardDebugTests.swift
//  HydroBarTests
//
//  Arguments de lancement des captures (spec § 5) : `-HBPage`, `-HBScreen
//  stats`, `-HBDayDetail -N` et `-HBDashboard "<requête>"`.
//

import Testing
import Foundation
@testable import HydroBar

@Test func dashboardDebugReadsFlagsFromTheRawArguments() {
    let arguments = ["HydroBar", "-HBSync", "off", "-HBDayDetail", "-3", "-HBPage", "dashboard"]
    #expect(DashboardDebug.value(after: "-HBSync", in: arguments) == "off")
    #expect(DashboardDebug.value(after: "-HBPage", in: ["-HBPage"]) == nil)
    #expect(DashboardDebug.dayOffset(arguments: arguments) == -3)
    #expect(DashboardDebug.dayOffset(arguments: ["-HBDayDetail", "2"]) == -2)
    #expect(DashboardDebug.dayOffset(arguments: ["-HBDayDetail", "hier"]) == nil)
    #expect(DashboardDebug.opensDashboard(arguments: arguments))
    #expect(DashboardDebug.opensDashboard(arguments: ["-HBScreen", "stats"]))
    #expect(!DashboardDebug.opensDashboard(arguments: ["-HBScreen", "log"]))
}

@Test func dashboardDebugParsesAQuery() {
    let query = DashboardDebug.query(parsing: "period=quarter;drinks=coffee,tea;days=weekdays")
    #expect(query == DashboardQuery(period: .quarter, drinkIDs: ["coffee", "tea"], weekdays: DashboardQuery.workdays))
    #expect(DashboardDebug.query(parsing: "days=1,7") == DashboardQuery(weekdays: [1, 7]))
    #expect(DashboardDebug.query(parsing: " period = half ") == DashboardQuery(period: .half))
    #expect(DashboardDebug.query(arguments: ["-HBDashboard", "period=year"]) == DashboardQuery(period: .year))
}

@Test func dashboardDebugIgnoresJunk() {
    #expect(DashboardDebug.query(parsing: "") == nil)
    #expect(DashboardDebug.query(parsing: "colour=blue") == nil)
    // Période inconnue ignorée, le reste compte.
    #expect(DashboardDebug.query(parsing: "period=decade;days=weekend")
            == DashboardQuery(weekdays: DashboardQuery.weekend))
    #expect(DashboardDebug.query(arguments: ["-HBSync", "off"]) == nil)
}

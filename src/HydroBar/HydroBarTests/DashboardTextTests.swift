//
//  DashboardTextTests.swift
//  HydroBarTests
//
//  Textes du tableau de bord (spec § 8, « Interface ») : libellés de période,
//  pastilles de filtre, comparaison, valeur lue par VoiceOver.
//

import Testing
import Foundation
@testable import HydroBar

@Test func dashboardPeriodLabelsAreDistinct() {
    let short = DashboardPeriod.allCases.map(DashboardText.shortLabel)
    let long = DashboardPeriod.allCases.map(DashboardText.longLabel)
    #expect(Set(short).count == DashboardPeriod.allCases.count)
    #expect(Set(long).count == DashboardPeriod.allCases.count)
    let noneEmpty = (short + long).allSatisfy { !$0.isEmpty }
    #expect(noneEmpty)
}

@Test func dashboardDrinkChipSummary() {
    #expect(DashboardText.drinkSummary(names: []) == nil)
    #expect(DashboardText.drinkSummary(names: ["Coffee", "Tea"]) == "Coffee, Tea")
    #expect(DashboardText.drinkSummary(names: ["A", "B", "C"]) == "A, B, C")
    #expect(DashboardText.drinkSummary(names: ["A", "B", "C", "D", "E"]) == "A, B +3")
}

@Test func dashboardWeekdayChipSummary() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.locale = Locale(identifier: "en_US")
    calendar.firstWeekday = 2
    #expect(DashboardText.weekdaySummary([], calendar: calendar) == nil)
    #expect(DashboardText.weekdaySummary(DashboardQuery.workdays, calendar: calendar) == DashboardText.workdaysLabel)
    #expect(DashboardText.weekdaySummary(DashboardQuery.weekend, calendar: calendar) == DashboardText.weekendLabel)
    #expect(DashboardText.weekdaySummary([4, 2], calendar: calendar) == "Mon, Wed")
    #expect(DashboardText.weekdaySummary([1, 2], calendar: calendar) == "Mon, Sun")
    #expect(DashboardText.orderedWeekdays(calendar) == [2, 3, 4, 5, 6, 7, 1])
    calendar.firstWeekday = 1
    #expect(DashboardText.weekdaySummary([1, 2], calendar: calendar) == "Sun, Mon")
}

@Test func dashboardComparisonText() throws {
    let english = Locale(identifier: "en_US")
    #expect(DashboardText.comparison(deltaPercent: nil, locale: english) == nil)
    let rise = try #require(DashboardText.comparison(deltaPercent: 8, locale: english))
    #expect(rise.contains("+8%"))
    let fall = try #require(DashboardText.comparison(deltaPercent: -5, locale: english))
    #expect(fall.contains("5%"))
    #expect(!fall.contains("+"))
    #expect(DashboardText.comparison(deltaPercent: 0, locale: english) == DashboardText.samePeriodLabel)
}

@Test func dashboardDayValueForVoiceOver() {
    #expect(DashboardText.dayValue(hydrated: "1.2 L", goal: nil) == "1.2 L")
    let both = DashboardText.dayValue(hydrated: "1.2 L", goal: "2 L")
    #expect(both.contains("1.2 L"))
    #expect(both.contains("2 L"))
    #expect(both != "1.2 L")
}

@Test func dashboardChipFlowWrapsWithoutOverflow() {
    typealias Flow = ChipFlowLayout
    #expect(Flow.rows(widths: [], available: 100, spacing: 6).isEmpty)
    #expect(Flow.rows(widths: [40, 40], available: 100, spacing: 6) == [[0, 1]])
    // 40 + 6 + 40 + 6 + 40 = 132 > 100 : le troisième passe à la ligne.
    #expect(Flow.rows(widths: [40, 40, 40], available: 100, spacing: 6) == [[0, 1], [2]])
    // Un élément plus large que la ligne occupe seul sa ligne.
    #expect(Flow.rows(widths: [30, 200, 30], available: 100, spacing: 6) == [[0], [1], [2]])
    // Pile à la limite : 47 + 6 + 47 = 100 tient.
    #expect(Flow.rows(widths: [47, 47], available: 100, spacing: 6) == [[0, 1]])
}

@Test func dashboardDayTitleShowsTheYearOnlyForAnotherYear() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    let locale = Locale(identifier: "en_US")
    func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }
    let now = date(2026, 12, 14)
    let thisYear = DashboardText.dayTitle(date(2026, 12, 11), now: now, calendar: calendar, locale: locale)
    let lastYear = DashboardText.dayTitle(date(2025, 12, 11), now: now, calendar: calendar, locale: locale)
    #expect(thisYear == "Friday, December 11")
    #expect(lastYear == "Thursday, December 11, 2025")
    // En tête de titre, la majuscule (comme `Text(_:format:)`).
    #expect(DashboardText.dayTitle(date(2025, 12, 11), now: now, calendar: calendar,
                                   locale: Locale(identifier: "fr_FR")) == "Jeudi 11 décembre 2025")
    // Le 1er janvier compte dans l'année en cours.
    #expect(!DashboardText.dayTitle(date(2026, 1, 1), now: now, calendar: calendar, locale: locale).contains("2026"))
}

//
//  HydrationStatsTests.swift
//  HydroBarTests
//
//  Série de jours consécutifs et total hebdomadaire. `HydrationStats` est pur :
//  l'historique, la journée en cours et le calendrier sont passés en paramètres.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

/// Midi le 15 septembre 2026, en UTC.
private let now: Date = utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 12))!

private func daysAgo(_ days: Int) -> Date {
    utc.date(byAdding: .day, value: -days, to: utc.startOfDay(for: now))!
}

private func entry(_ days: Int, _ amount: Double, goal: Double = 2000) -> HistoryEntry {
    HistoryEntry(date: daysAgo(days), amountMl: amount, targetMl: goal)
}

private func today(_ amount: Double, goal: Double = 2000) -> HydrationStats.Today {
    HydrationStats.Today(date: now, amountMl: amount, targetMl: goal)
}

// MARK: - Total

@Test func sumsTheLastSevenDaysIncludingToday() {
    let history = (1...6).map { entry($0, 1000) }
    #expect(HydrationStats.total(lastDays: 7, history: history, today: today(500), calendar: utc) == 6500)
}

@Test func excludesDaysOutsideTheWindow() {
    let history = [entry(1, 1000), entry(7, 9999), entry(30, 9999)]
    #expect(HydrationStats.total(lastDays: 7, history: history, today: today(0), calendar: utc) == 1000)
}

@Test func usesTheLiveValueForTodayRatherThanTheHistory() {
    let history = [entry(0, 100)]
    #expect(HydrationStats.total(lastDays: 7, history: history, today: today(800), calendar: utc) == 800)
}

@Test func anEmptyWindowTotalsZero() {
    #expect(HydrationStats.total(lastDays: 0, history: [entry(1, 1000)], today: today(500), calendar: utc) == 0)
}

// MARK: - Par heure

private func drink(day: Int, _ hour: Int, _ ml: Double, aggregate: Bool = false) -> IntakeEvent {
    IntakeEvent(date: utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!,
                amountMl: ml, isAggregate: aggregate)
}

@Test func averagesEachHourOverTheDaysWithData() {
    let events = [drink(day: 13, 9, 300), drink(day: 14, 9, 500), drink(day: 14, 15, 200)]
    let result = HydrationStats.hourlyAverages(events: events, days: 30, today: now, calendar: utc)
    #expect(result.dayCount == 2)
    #expect(result.averages[9] == 400)
    #expect(result.averages[15] == 100)
    #expect(result.averages[3] == 0)
}

@Test func leavesTodayAndImportedTotalsOut() {
    let events = [drink(day: 15, 9, 500), drink(day: 14, 12, 1800, aggregate: true), drink(day: 14, 10, 250)]
    let result = HydrationStats.hourlyAverages(events: events, days: 30, today: now, calendar: utc)
    #expect(result.dayCount == 1)
    #expect(result.averages[9] == 0)
    #expect(result.averages[12] == 0)
    #expect(result.averages[10] == 250)
}

@Test func findsTheLongestQuietStretchWithinActiveHours() throws {
    var averages = Array(repeating: 200.0, count: 24)
    for hour in 14..<17 { averages[hour] = 0 }      // creux de 3 h
    averages[10] = 0                                  // creux d'1 h : ignoré
    for hour in 0..<8 { averages[hour] = 0 }          // nuit : hors plage
    let stretch = try #require(HydrationStats.quietestStretch(averages: averages, activeStartHour: 8, activeEndHour: 22))
    #expect(stretch.start == 14)
    #expect(stretch.end == 17)
}

@Test func reportsNoQuietStretchWhenIntakeIsEven() {
    let averages = Array(repeating: 150.0, count: 24)
    #expect(HydrationStats.quietestStretch(averages: averages, activeStartHour: 8, activeEndHour: 22) == nil)
}

// MARK: - Bilan de la semaine

@Test func summarizesTheLastSevenDays() {
    let history = [entry(1, 2000), entry(2, 1000), entry(3, 2500), entry(8, 3000)]
    let summary = HydrationStats.weekSummary(history: history, today: today(2000), calendar: utc)
    #expect(summary.goalDays == 3)                     // aujourd'hui, J-1, J-3 ; J-8 hors fenêtre
    #expect(summary.averageMl == 7500.0 / 7)
}

private func calendar(firstWeekday: Int) -> Calendar {
    var calendar = utc
    calendar.firstWeekday = firstWeekday
    return calendar
}

/// 13 septembre 2026 : un dimanche.
private func sunday(_ hour: Int) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 9, day: 13, hour: hour))!
}

@Test func sendsTheWeeklySummaryOnTheLastDayOfTheLocalWeek() {
    let monday = calendar(firstWeekday: 2)   // semaine du lundi au dimanche
    #expect(HydrationStats.weeklySummaryKeyIfDue(now: sunday(21), hour: 21, lastSentKey: "", calendar: monday) != nil)
    #expect(HydrationStats.weeklySummaryKeyIfDue(now: sunday(20), hour: 21, lastSentKey: "", calendar: monday) == nil)

    let sundayFirst = calendar(firstWeekday: 1)   // semaine du dimanche au samedi
    #expect(HydrationStats.weeklySummaryKeyIfDue(now: sunday(21), hour: 21, lastSentKey: "", calendar: sundayFirst) == nil)
}

@Test func sendsTheWeeklySummaryOnlyOncePerWeek() throws {
    let monday = calendar(firstWeekday: 2)
    let key = try #require(HydrationStats.weeklySummaryKeyIfDue(now: sunday(21), hour: 21, lastSentKey: "", calendar: monday))
    #expect(HydrationStats.weeklySummaryKeyIfDue(now: sunday(22), hour: 21, lastSentKey: key, calendar: monday) == nil)
}

// MARK: - Objectif par jour et preset suggéré

@Test func usesTheWeekdayGoalWhenThereIsOne() {
    var goals = WeekdayGoals()
    goals.overrides[utc.component(.weekday, from: now)] = 2800
    #expect(goals.goal(on: now, calendar: utc, default: 2000) == 2800)
    #expect(goals.goal(on: daysAgo(1), calendar: utc, default: 2000) == 2000)
}

@Test func weekdayGoalsSurviveStorage() {
    var goals = WeekdayGoals()
    goals.overrides[2] = 2500
    goals.overrides[7] = 1500
    #expect(WeekdayGoals.decode(goals.encoded()) == goals)
    #expect(WeekdayGoals.decode("") == WeekdayGoals())
}

private func glasses(_ ml: Double, count: Int) -> [IntakeEvent] {
    (0..<count).map { IntakeEvent(date: daysAgo($0 + 1).addingTimeInterval(3600 * 10), amountMl: ml) }
}

private let waterPresets = [200.0, 500, 750].map(QuickPreset.water)

@Test func suggestsAFrequentAmountThatIsNotAPreset() throws {
    let events = glasses(330, count: 6) + glasses(500, count: 4)
    let suggestion = try #require(PresetSuggestion.suggest(events: events, presets: waterPresets, now: now, calendar: utc))
    #expect(suggestion.preset == .water(330))
    #expect(suggestion.replacingIndex == 2)   // 750 jamais utilisé ; à égalité avec 200, le dernier
}

@Test func doesNotSuggestRareAmountsOrExistingPresets() {
    #expect(PresetSuggestion.suggest(events: glasses(330, count: 4), presets: waterPresets, now: now, calendar: utc) == nil)
    #expect(PresetSuggestion.suggest(events: glasses(505, count: 9), presets: waterPresets, now: now, calendar: utc) == nil)
}

@Test func remembersADismissedSuggestion() {
    let events = glasses(330, count: 6)
    #expect(PresetSuggestion.suggest(events: events, presets: waterPresets, now: now,
                                     dismissed: ["water:330"], calendar: utc) == nil)
}

// MARK: - Par mois

@Test func summarizesTwelveMonthsOldestFirst() throws {
    let months = HydrationStats.monthlySummaries(history: [], today: today(500), calendar: utc)
    #expect(months.count == 12)
    let last = try #require(months.last)
    #expect(utc.isDate(last.month, equalTo: now, toGranularity: .month))
    #expect(last.trackedDays == 1)
}

@Test func averagesOnlyTrackedDaysAndFindsTheBestDay() throws {
    // `now` est le 15 septembre : J-1 à J-3 sont en septembre, J-20 en août.
    let history = [entry(1, 2000), entry(2, 1000), entry(3, 3000), entry(20, 2500)]
    let months = HydrationStats.monthlySummaries(history: history, today: today(0), calendar: utc)
    let september = try #require(months.last)
    #expect(september.trackedDays == 3)
    #expect(september.averageMl == 2000)
    #expect(september.goalDays == 2)
    #expect(september.bestDay?.amountMl == 3000)

    let august = months[months.count - 2]
    #expect(august.trackedDays == 1)
    #expect(august.averageMl == 2500)
}

// MARK: - Clé de semaine grégorienne

private func buddhist(firstWeekday: Int) -> Calendar {
    var calendar = Calendar(identifier: .buddhist)
    calendar.timeZone = utc.timeZone
    calendar.firstWeekday = firstWeekday
    calendar.minimumDaysInFirstWeek = 4
    return calendar
}

@Test func theWeeklyKeyIsAGregorianDay() {
    let key = HydrationStats.weeklySummaryKeyIfDue(now: sunday(21), hour: 21, lastSentKey: "",
                                                   calendar: buddhist(firstWeekday: 2))
    #expect(key == "2026-09-13")
}

/// Envoyé avant la mise à jour sous l'ancienne forme (année du calendrier de
/// l'utilisateur et numéro de semaine) : pas de second bilan.
@Test func aSummarySentBeforeTheUpdateIsNotSentAgain() {
    let thai = buddhist(firstWeekday: 2)
    let parts = thai.dateComponents([.yearForWeekOfYear, .weekOfYear], from: sunday(21))
    let old = String(format: "%04d-W%02d", parts.yearForWeekOfYear ?? 0, parts.weekOfYear ?? 0)
    #expect(HydrationStats.weeklySummaryKeyIfDue(now: sunday(22), hour: 21, lastSentKey: old, calendar: thai) == nil)
}

// MARK: - Bilan programmé (iPhone)

@Suite struct NextWeeklySummaryTests {
    private func paris(firstWeekday: Int = 2) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        paris().date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute))!
    }

    private func next(_ now: Date, firstWeekday: Int = 2, hour: Int = 21) -> Date? {
        HydrationStats.nextWeeklySummary(now: now, calendar: paris(firstWeekday: firstWeekday), hour: { _ in hour })
    }

    private func unsent(_ now: Date, lastPlanned: Date?, key: String = "", hour: Int = 21) -> Date? {
        HydrationStats.unsentWeeklySummary(now: now, calendar: paris(), lastPlanned: lastPlanned,
                                           lastSentKey: key, hour: { _ in hour })
    }

    /// Semaine qui commence le lundi : dimanche 20 septembre 2026.
    @Test func itFallsOnTheLastDayOfTheWeek() {
        #expect(next(at(16, 10)) == at(20, 21))
        #expect(next(at(20, 20)) == at(20, 21))
        #expect(next(at(20, 21)) == at(27, 21))
    }

    /// Semaine qui commence le dimanche : le samedi.
    @Test func theLastDayFollowsTheLocale() {
        #expect(next(at(16, 10), firstWeekday: 1) == at(19, 21))
    }

    /// Les heures d'un jour off sont celles du dimanche, pas d'aujourd'hui.
    @Test func itUsesTheHoursOfThatDay() {
        let calendar = paris()
        let hour: (Date) -> Int = { calendar.component(.weekday, from: $0) == 1 ? 19 : 21 }
        #expect(HydrationStats.nextWeeklySummary(now: at(16, 10), calendar: calendar, hour: hour) == at(20, 19))
    }

    /// La plage repoussée après le bilan de 21 h n'en fait pas partir un second.
    @Test func aLaterHourDoesNotRingTwice() {
        #expect(unsent(at(20, 21, 30), lastPlanned: at(20, 21), hour: 23) == at(27, 23))
        #expect(unsent(at(20, 20), lastPlanned: at(20, 21), hour: 23) == at(20, 23))
        #expect(unsent(at(20, 20), lastPlanned: at(13, 21)) == at(20, 21))
        #expect(unsent(at(16, 10), lastPlanned: nil) == at(20, 21))
    }

    /// Envoyé par le minuteur de la version précédente.
    @Test func aWeekAlreadySentIsSkipped() {
        #expect(unsent(at(20, 21, 30), lastPlanned: nil, key: "2026-09-20", hour: 23) == at(27, 23))
    }

    private func week(on date: Date, now: Date, todayMl: Double, history: [HistoryEntry]) -> HydrationStats.Today? {
        HydrationStats.summaryDay(on: date,
                                  today: HydrationStats.Today(date: now, amountMl: todayMl, targetMl: 2000),
                                  targetMl: 2500, history: history, calendar: paris())
    }

    /// Daté de dimanche, calculé mercredi : les prises d'aujourd'hui comptent,
    /// les jours d'ici là comptent pour zéro.
    @Test func aSummaryAheadCountsTodayFromTheHistory() throws {
        let history = [HistoryEntry(date: at(16, 0), amountMl: 2100, targetMl: 2000)]
        let day = try #require(week(on: at(20, 21), now: at(16, 10), todayMl: 2100, history: history))
        #expect(day.amountMl == 0 && day.targetMl == 2500 && day.date == at(20, 21))
        let summary = HydrationStats.weekSummary(history: history, today: day, calendar: paris())
        #expect(summary == HydrationStats.WeekSummary(goalDays: 1, averageMl: 300))
    }

    @Test func aSummaryForTodayUsesTheCurrentTotal() throws {
        let day = try #require(week(on: at(20, 21), now: at(20, 10), todayMl: 700, history: []))
        #expect(day.amountMl == 700 && day.targetMl == 2000)
    }

    /// Rien sur sept jours : pas de « 0 jour sur 7 ».
    @Test func aWeekWithoutDrinksSendsNothing() {
        #expect(week(on: at(20, 21), now: at(16, 10), todayMl: 0, history: []) == nil)
        let older = [HistoryEntry(date: at(13, 0), amountMl: 2000, targetMl: 2000)]
        #expect(week(on: at(20, 21), now: at(16, 10), todayMl: 0, history: older) == nil)
    }
}

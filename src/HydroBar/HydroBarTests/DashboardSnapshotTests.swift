//
//  DashboardSnapshotTests.swift
//  HydroBarTests
//
//  Instantané du tableau de bord (spec § 3.2, § 3.3, § 8) : bornes des
//  périodes, groupes, moyenne, comparaison, filtres, objectif de l'époque,
//  heures, boissons, changements d'heure et temps de calcul.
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

/// Début du jour, `back` jours avant aujourd'hui.
private func day(_ back: Int) -> Date {
    utc.date(byAdding: .day, value: -back, to: utc.startOfDay(for: now))!
}

private func at(_ back: Int, hour: Int = 10) -> Date {
    utc.date(byAdding: .hour, value: hour, to: day(back))!
}

private func drink(_ back: Int, _ ml: Double, _ drinkID: String? = nil, factor: Double? = nil,
                   hour: Int = 10) -> IntakeEvent {
    IntakeEvent(date: at(back, hour: hour), amountMl: ml, drinkID: drinkID, factor: factor)
}

private func date(_ year: Int, _ month: Int, _ dayOfMonth: Int) -> Date {
    utc.date(from: DateComponents(year: year, month: month, day: dayOfMonth))!
}

private func snapshot(_ events: [IntakeEvent], _ query: DashboardQuery = DashboardQuery(),
                      goals: [Int: Double] = [:], calendar: Calendar = utc) -> DashboardSnapshot {
    var log = IntakeLog(events: events)
    for (back, goal) in goals {
        log.setGoal(goal, on: day(back), calendar: calendar, setAt: DayGoal.unknownDate)
    }
    return Dashboard.snapshot(log: log, query: query, now: now, calendar: calendar, defaultGoalMl: 2000)
}

// MARK: - Périodes et groupes

@Test func dashboardPeriodsCoverTheirDaysUpToToday() {
    #expect(utc.component(.weekday, from: now) == 3)   // mardi
    for period in DashboardPeriod.allCases {
        let result = snapshot([], DashboardQuery(period: period))
        #expect(result.allDays.count == period.dayCount)
        #expect(result.periodStart == day(period.dayCount - 1))
        #expect(result.allDays.last?.date == day(0))
        #expect(result.today == day(0))
    }
}

@Test func dashboardPeriodBoundsAreMidnightAndNow() {
    let justBefore = IntakeEvent(date: day(6).addingTimeInterval(-1), amountMl: 300)
    let firstSecond = IntakeEvent(date: day(6), amountMl: 200)
    let future = IntakeEvent(date: now.addingTimeInterval(60), amountMl: 900)
    let result = snapshot([justBefore, firstSecond, future], DashboardQuery(period: .week))
    #expect(result.totals.totalMl == 200)
    #expect(result.allDays.first?.hydratedMl == 200)
}

@Test func dashboardDailyBucketsForWeekAndMonth() {
    let week = snapshot([drink(0, 500), drink(3, 1000)], DashboardQuery(period: .week))
    #expect(week.buckets.count == 7)
    #expect(week.buckets.map(\.start) == (0..<7).reversed().map(day))
    #expect(week.buckets[3].averageMl == 1000)
    #expect(week.buckets.last?.isPartial == true)
    let pastAreWhole = week.buckets.dropLast().allSatisfy { !$0.isPartial }
    #expect(pastAreWhole)
    #expect(snapshot([], DashboardQuery(period: .month)).buckets.count == 30)
}

@Test func dashboardWeeklyBucketsFollowTheFirstWeekday() {
    var monday = utc
    monday.firstWeekday = 2
    var sunday = utc
    sunday.firstWeekday = 1
    let query = DashboardQuery(period: .quarter)
    let mondayFirst = Dashboard.snapshot(log: IntakeLog(), query: query, now: now, calendar: monday, defaultGoalMl: 2000)
    // 90 jours : du jeudi 18 juin au mardi 15 septembre 2026.
    #expect(mondayFirst.periodStart == date(2026, 6, 18))
    #expect(mondayFirst.buckets.count == 14)
    #expect(mondayFirst.buckets.first?.start == date(2026, 6, 15))
    #expect(mondayFirst.buckets.last?.start == date(2026, 9, 14))
    let partial = mondayFirst.buckets.map(\.isPartial)
    #expect(partial.first == true)
    #expect(partial.last == true)
    let middleIsWhole = partial.dropFirst().dropLast().allSatisfy { !$0 }
    #expect(middleIsWhole)

    let sundayFirst = Dashboard.snapshot(log: IntakeLog(), query: query, now: now, calendar: sunday, defaultGoalMl: 2000)
    #expect(sundayFirst.buckets.count == 14)
    #expect(sundayFirst.buckets.first?.start == date(2026, 6, 14))
    #expect(sundayFirst.buckets.last?.start == date(2026, 9, 13))
}

@Test func dashboardMonthlyBucketsForTheYear() throws {
    // Le 27 février 2026 (200 jours avant) et aujourd'hui.
    let year = snapshot([drink(0, 600), drink(200, 1200)], DashboardQuery(period: .year))
    #expect(year.periodStart == date(2025, 9, 16))
    #expect(year.buckets.count == 13)
    #expect(year.buckets.first?.start == date(2025, 9, 1))
    #expect(year.buckets.first?.isPartial == true)
    #expect(year.buckets.last?.isPartial == true)
    #expect(year.buckets[6].isPartial == false)
    let february = try #require(year.buckets.first { utc.component(.month, from: $0.start) == 2 })
    // Avant la première prise (le 27), les jours ne comptent pas : 27 et 28 février.
    #expect(february.dayCount == 2)
    #expect(abs(february.averageMl - 1200.0 / 2) < 0.001)
    #expect(year.buckets.first?.dayCount == 0)
    // Septembre 2026 : 15 jours écoulés, aujourd'hui compris (il a une prise).
    #expect(year.buckets.last?.dayCount == 15)
    #expect(year.buckets.last?.averageMl == 40)
}

@Test func dashboardVolumeDomainCoversTheWholePeriod() {
    // Par jour, sur 30 jours : une seule prise, il y a 3 jours, ne raccourcit
    // pas l'axe. Il va du premier jour de la période à la fin d'aujourd'hui.
    let month = snapshot([drink(3, 500)], DashboardQuery(period: .month))
    #expect(month.volumeDomain(calendar: utc) == day(29)...day(-1))

    // Par semaine (lundi) : du lundi 15 juin à la fin de la semaine du mardi 15 septembre.
    var monday = utc
    monday.firstWeekday = 2
    let quarter = Dashboard.snapshot(log: IntakeLog(events: [drink(3, 500)]), query: DashboardQuery(period: .quarter),
                                     now: now, calendar: monday, defaultGoalMl: 2000)
    #expect(quarter.volumeDomain(calendar: monday) == date(2026, 6, 15)...date(2026, 9, 21))

    // Par mois : du 1er septembre 2025 à la fin de septembre 2026.
    let year = snapshot([drink(3, 500)], DashboardQuery(period: .year))
    #expect(year.volumeDomain(calendar: utc) == date(2025, 9, 1)...date(2026, 10, 1))
}

// MARK: - Chiffres clés

@Test func dashboardAverageLeavesAnEmptyTodayOut() {
    let past = (1...6).map { drink($0, 1400) }
    let emptyToday = snapshot(past, DashboardQuery(period: .week))
    #expect(emptyToday.totals.averageDailyMl == 1400)
    #expect(emptyToday.totals.eligibleDays == 6)
    #expect(emptyToday.totals.trackedDays == 6)
    let withToday = snapshot(past + [drink(0, 700)], DashboardQuery(period: .week))
    #expect(withToday.totals.averageDailyMl == 1300)
    #expect(withToday.totals.totalMl == 9100)
    #expect(withToday.totals.eligibleDays == 7)
}

@Test func dashboardComparisonAgainstThePreviousPeriod() {
    let previous = (7...13).map { drink($0, 1000) }
    let rising = snapshot(previous + (0...6).map { drink($0, 1080) }, DashboardQuery(period: .week))
    #expect(rising.comparison.previousAverageDailyMl == 1000)
    #expect(rising.comparison.averageDailyDeltaPercent == 8)
    let falling = snapshot(previous + (0...6).map { drink($0, 950) }, DashboardQuery(period: .week))
    #expect(falling.comparison.averageDailyDeltaPercent == -5)
}

@Test func dashboardDaysBeforeTheFirstIntakeDoNotCount() {
    // Un nouvel utilisateur : 45 jours à 2 000 ml, rien avant.
    let events = (0..<45).map { drink($0, 2000) }
    let month = snapshot(events, DashboardQuery(period: .month))
    // La période précédente (jours 30 à 59) est en partie avant la première prise.
    #expect(month.comparison.previousAverageDailyMl == 2000)
    #expect(month.comparison.averageDailyDeltaPercent == 0)
    let year = snapshot(events, DashboardQuery(period: .year))
    #expect(year.totals.averageDailyMl == 2000)
    #expect(year.totals.eligibleDays == 45)
    #expect(year.totals.goalDays == 45)
    #expect(year.allDays.count == 365)
    // Une période précédente entièrement avant la première prise : pas de comparaison.
    let fresh = snapshot((0..<20).map { drink($0, 2000) }, DashboardQuery(period: .month))
    #expect(fresh.comparison.averageDailyDeltaPercent == nil)
    #expect(fresh.totals.averageDailyMl == 2000)
}

@Test func dashboardComparisonIsNilWithoutPreviousIntake() {
    #expect(snapshot([drink(0, 500)], DashboardQuery(period: .week)).comparison.averageDailyDeltaPercent == nil)
}

@Test func dashboardGoalOfTheDayBeatsTheDefault() {
    let result = snapshot([drink(1, 1600), drink(2, 1600)], DashboardQuery(period: .week), goals: [1: 1500])
    let byDate = Dictionary(uniqueKeysWithValues: result.days.map { ($0.date, $0) })
    #expect(byDate[day(1)]?.goalMl == 1500)
    #expect(byDate[day(1)]?.reachedGoal == true)
    #expect(byDate[day(2)]?.goalMl == 2000)
    #expect(byDate[day(2)]?.reachedGoal == false)
    #expect(result.totals.goalDays == 1)
    #expect(result.goalMetricsAvailable)
}

@Test func dashboardIgnoresDeletedIntakes() {
    var log = IntakeLog(events: [drink(1, 500, hour: 9), drink(1, 300, hour: 11)])
    log.remove(id: log.events[0].id, at: now)
    let result = Dashboard.snapshot(log: log, query: DashboardQuery(period: .week), now: now,
                                    calendar: utc, defaultGoalMl: 2000)
    #expect(result.totals.totalMl == 300)
}

// MARK: - Filtres

@Test func dashboardDrinkFilterKeepsOnlyThoseDrinks() {
    let events = [drink(1, 500), drink(1, 250, "coffee", factor: 0.8), drink(2, 300, "tea", factor: 0.9)]
    let coffee = snapshot(events, DashboardQuery(period: .week, drinkIDs: ["coffee"]))
    #expect(coffee.totals.totalMl == 200)
    let yesterday = coffee.days.first { $0.date == day(1) }
    #expect(yesterday?.volumeMl == 250)
    #expect(!coffee.goalMetricsAvailable)
    #expect(coffee.presentDrinkIDs == ["water", "coffee", "tea"])
    let water = snapshot(events, DashboardQuery(period: .week, drinkIDs: ["water"]))
    #expect(water.totals.totalMl == 500)
    #expect(water.drinks.isEmpty)
}

@Test func dashboardWeekdayFilterKeepsThoseDays() {
    let events = (0...13).map { drink($0, 1000) }
    let weekend = snapshot(events, DashboardQuery(period: .month, weekdays: DashboardQuery.weekend))
    let weekdays = Set(weekend.days.map { utc.component(.weekday, from: $0.date) })
    #expect(weekdays.isSubset(of: [1, 7]))
    #expect(weekend.allDays.count == 30)
    #expect(weekend.days.count == weekend.allDays.filter(\.isIncluded).count)
    #expect(weekend.buckets.count == weekend.days.count)
    // Du 2 au 15 septembre 2026 : deux week-ends, donc 4 jours à 1 000.
    #expect(weekend.totals.totalMl == 4000)
}

@Test func dashboardFiltersCombine() {
    let events = (0...13).flatMap { [drink($0, 1000), drink($0, 250, "coffee", factor: 0.8)] }
    let result = snapshot(events, DashboardQuery(period: .week, drinkIDs: ["coffee"], weekdays: DashboardQuery.workdays))
    // Du 9 au 15 septembre : 5 jours ouvrés (9, 10, 11, 14, 15).
    #expect(result.days.count == 5)
    #expect(result.totals.totalMl == 1000)
    #expect(result.comparison.averageDailyDeltaPercent == 0)
}

@Test func dashboardFindsTheBarOfADate() {
    let result = snapshot([], DashboardQuery(period: .week, weekdays: DashboardQuery.workdays))
    #expect(result.bucket(at: at(1, hour: 15), calendar: utc)?.start == day(1))   // lundi 14
    #expect(result.bucket(at: at(2), calendar: utc) == nil)                       // dimanche 13, exclu
}

// MARK: - Heures et boissons

@Test func dashboardHourlyUsesTheRetainedCompleteDays() {
    let events = [drink(1, 400, hour: 9), drink(2, 200, hour: 9),
                  drink(2, 300, "coffee", factor: 1, hour: 15), drink(0, 900, hour: 8)]
    let all = snapshot(events, DashboardQuery(period: .week))
    #expect(all.hourly.dayCount == 2)
    #expect(all.hourly.averages[9] == 300)
    #expect(all.hourly.averages[8] == 0)   // aujourd'hui n'est pas un jour complet
    let coffee = snapshot(events, DashboardQuery(period: .week, drinkIDs: ["coffee"]))
    #expect(coffee.hourly.dayCount == 1)
    #expect(coffee.hourly.averages[15] == 300)
}

@Test func dashboardDrinksFollowThePeriodAndFilters() {
    let events = [drink(1, 500), drink(2, 250, "coffee", factor: 0.8), drink(40, 330, "juice", factor: 0.8)]
    #expect(snapshot(events, DashboardQuery(period: .month)).drinks.map(\.drinkID) == ["water", "coffee"])
    #expect(snapshot(events, DashboardQuery(period: .quarter)).drinks.map(\.drinkID) == ["water", "juice", "coffee"])
}

// MARK: - Changements d'heure (Europe/Paris)

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    calendar.firstWeekday = 2
    return calendar
}()

private func parisDate(_ month: Int, _ dayOfMonth: Int, _ hour: Int, _ minute: Int = 0) -> Date {
    paris.date(from: DateComponents(year: 2026, month: month, day: dayOfMonth, hour: hour, minute: minute))!
}

@Test func dashboardDaysSurviveTheSpringDSTChange() {
    // Heure d'été le dimanche 29 mars 2026 : une journée de 23 heures.
    let log = IntakeLog(events: [IntakeEvent(date: parisDate(3, 29, 23, 30), amountMl: 400),
                                 IntakeEvent(date: parisDate(3, 30, 0, 15), amountMl: 300)])
    let result = Dashboard.snapshot(log: log, query: DashboardQuery(period: .week), now: parisDate(3, 31, 12),
                                    calendar: paris, defaultGoalMl: 2000)
    #expect(result.allDays.map { paris.component(.day, from: $0.date) } == [25, 26, 27, 28, 29, 30, 31])
    let allMidnight = result.allDays.allSatisfy { paris.component(.hour, from: $0.date) == 0 }
    #expect(allMidnight)
    #expect(result.allDays[4].hydratedMl == 400)
    #expect(result.allDays[5].hydratedMl == 300)
}

@Test func dashboardDaysSurviveTheAutumnDSTChange() {
    // Heure d'hiver le dimanche 25 octobre 2026 : une journée de 25 heures.
    let log = IntakeLog(events: [IntakeEvent(date: parisDate(10, 25, 23, 30), amountMl: 400),
                                 IntakeEvent(date: parisDate(10, 26, 0, 15), amountMl: 300)])
    let result = Dashboard.snapshot(log: log, query: DashboardQuery(period: .week), now: parisDate(10, 27, 12),
                                    calendar: paris, defaultGoalMl: 2000)
    #expect(result.allDays.map { paris.component(.day, from: $0.date) } == [21, 22, 23, 24, 25, 26, 27])
    #expect(result.allDays[4].hydratedMl == 400)
    #expect(result.allDays[5].hydratedMl == 300)
}

// MARK: - Temps de calcul

@Test func dashboardComputesAYearQuickly() {
    let drinks: [String?] = [nil, "coffee", "tea", nil, "juice", nil, "sparkling", nil]
    var events: [IntakeEvent] = []
    for back in 0..<365 {
        // Aujourd'hui, seulement les prises avant 18 h.
        for slot in 0..<8 where back > 0 || slot < 5 {
            events.append(drink(back, 250, drinks[slot], factor: drinks[slot] == nil ? nil : 0.9, hour: 8 + slot * 2))
        }
    }
    var log = IntakeLog(events: events)
    for back in 0..<365 {
        log.setGoal(2000, on: day(back), calendar: utc, setAt: DayGoal.unknownDate)
    }
    #expect(log.events.count > 2_900)
    var result: DashboardSnapshot?
    let elapsed = ContinuousClock().measure {
        result = Dashboard.snapshot(log: log, query: DashboardQuery(period: .year), now: now,
                                    calendar: utc, defaultGoalMl: 2000)
    }
    #expect(result?.days.count == 365)
    // 50 ms visés sur le simulateur ; budget large ici (Debug, machine de CI partagée).
    #expect(elapsed < .milliseconds(500))
}

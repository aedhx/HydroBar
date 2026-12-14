//
//  ChallengeTests.swift
//  HydroBarTests
//
//  Les 6 défis jour par jour (spec Santé § 6.1) : règles, jours manqués
//  neutres, journée en cours, changement d'heure, boissons perso ignorées.
//

import Testing
import Foundation
@testable import HydroBar

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func at(_ hour: Int, _ minute: Int = 0, day: Int = 14, month: Int = 12) -> Date {
    paris.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
}

private let workDay = Challenge.Day(startHour: 8, endHour: 22, goalMl: 2_000)

private func drink(_ date: Date, _ ml: Double = 250, _ drinkID: String? = nil, aggregate: Bool = false) -> IntakeEvent {
    IntakeEvent(date: date, amountMl: ml, isAggregate: aggregate, drinkID: drinkID)
}

private func states(_ id: ChallengeID, _ events: [IntakeEvent], start: Date = at(0), now: Date) -> [ChallengeDayState] {
    Challenge.evaluate(id, log: IntakeLog(events: events), start: start, now: now,
                       activeHours: { _ in workDay }, calendar: paris)
}

/// État du premier jour (14 décembre), vu le lendemain.
private func firstDay(_ id: ChallengeID, _ events: [IntakeEvent]) -> ChallengeDayState {
    states(id, events, now: at(9, day: 15))[0]
}

@Test func challengeWakeGlassNeedsADrinkInTheFirstActiveHour() {
    #expect(firstDay(.wakeGlass, [drink(at(8, 40))]) == .done)
    #expect(firstDay(.wakeGlass, [drink(at(9))]) == .missed)
    #expect(firstDay(.wakeGlass, [drink(at(7, 50))]) == .missed)
}

@Test func challengeWaterFirstAcceptsSparklingButNotCoffee() {
    #expect(firstDay(.waterFirst, [drink(at(9)), drink(at(10), 200, "coffee")]) == .done)
    #expect(firstDay(.waterFirst, [drink(at(9), 250, "sparkling")]) == .done)
    #expect(firstDay(.waterFirst, [drink(at(9), 200, "coffee"), drink(at(10))]) == .missed)
    #expect(firstDay(.waterFirst, []) == .missed)
}

@Test func challengeSpreadNeedsEachThirdOfTheDay() {
    // 8 h – 22 h : tiers 8 h – 12 h 40, 12 h 40 – 17 h 20, 17 h 20 – 22 h.
    #expect(firstDay(.spread, [drink(at(9)), drink(at(14)), drink(at(19))]) == .done)
    #expect(firstDay(.spread, [drink(at(9)), drink(at(12)), drink(at(19))]) == .missed)
}

@Test func challengeNoEveningCatchUpStaysUnderFortyPercent() {
    // 600 ml avant 18 h, 300 ml après : 33 %.
    #expect(firstDay(.noEveningCatchUp, [drink(at(10), 600), drink(at(19), 300)]) == .done)
    // 500 ml avant, 500 ml à 18 h pile : 50 %.
    #expect(firstDay(.noEveningCatchUp, [drink(at(10), 500), drink(at(18), 500)]) == .missed)
    #expect(firstDay(.noEveningCatchUp, []) == .missed)
}

@Test func challengeLessAfternoonCoffeeIgnoresCustomDrinks() {
    // Une boisson perso n'est pas classée caféinée en v1.
    #expect(firstDay(.lessAfternoonCoffee, [drink(at(9), 200, "coffee"), drink(at(15), 300, "custom-1")]) == .done)
    #expect(firstDay(.lessAfternoonCoffee, [drink(at(9)), drink(at(14, 30), 200, "tea")]) == .missed)
    #expect(firstDay(.lessAfternoonCoffee, []) == .missed)
}

@Test func challengeRegularDaysNeedHalfTheGoal() {
    #expect(firstDay(.regularDays, [drink(at(9), 1_000)]) == .done)
    #expect(firstDay(.regularDays, [drink(at(9), 999)]) == .missed)
    // Part comptée : 1 250 ml de café à 0,8 font 1 000 ml.
    #expect(firstDay(.regularDays, [IntakeEvent(date: at(9), amountMl: 1_250, drinkID: "coffee", factor: 0.8)]) == .done)
}

@Test func challengeWeekShowsDoneMissedOpenAndFuture() {
    // Commencé le 14 et regardé le 16 : le 15, sans verre au réveil, reste « missed » (affiché neutre).
    let events = [drink(at(8, 30)), drink(at(11, day: 15)), drink(at(8, 45, day: 16))]
    #expect(states(.wakeGlass, events, now: at(10, day: 16)) == [.done, .missed, .done, .future, .future, .future, .future])
    #expect(states(.wakeGlass, [drink(at(8, 30))], now: at(7, day: 16)) == [.done, .missed, .open, .future, .future, .future, .future])
}

@Test func challengeEveningRulesWaitForTheEndOfTheDay() {
    let events = [drink(at(10), 600)]
    #expect(states(.noEveningCatchUp, events, now: at(16))[0] == .open)
    #expect(states(.noEveningCatchUp, events, now: at(22, 5))[0] == .done)
    #expect(states(.lessAfternoonCoffee, events, now: at(16))[0] == .open)
    #expect(states(.regularDays, [drink(at(10), 1_000)], now: at(16))[0] == .done)
}

@Test func challengeIgnoresAggregatesAndEmptyDays() {
    // Une journée reprise de la v1 n'est pas une prise réelle.
    #expect(firstDay(.regularDays, [drink(at(12), 2_000, aggregate: true)]) == .missed)
    #expect(firstDay(.wakeGlass, [drink(at(8, 10), 250, aggregate: true)]) == .missed)
}

@Test func challengeKeepsWallClockHoursAcrossDST() {
    // 29 mars 2026 : la journée ne dure que 23 h, 8 h reste 8 h.
    let log = IntakeLog(events: [drink(at(8, 30, day: 29, month: 3))])
    let week = Challenge.evaluate(.wakeGlass, log: log, start: at(0, day: 29, month: 3), now: at(12, day: 30, month: 3),
                                  activeHours: { _ in workDay }, calendar: paris)
    #expect(week[0] == .done)
    #expect(week[1] == .open)
}

@Test func challengePhaseRunsSevenDaysThenSummaryThenOver() {
    let start = at(15)
    #expect(Challenge.phase(start: start, now: at(9), calendar: paris) == .running(dayIndex: 0))
    #expect(Challenge.phase(start: start, now: at(23, day: 20), calendar: paris) == .running(dayIndex: 6))
    #expect(Challenge.phase(start: start, now: at(8, day: 21), calendar: paris) == .summary)
    #expect(Challenge.phase(start: start, now: at(8, day: 22), calendar: paris) == .over)
}

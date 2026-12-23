//
//  SanteDebugTests.swift
//  HydroBarTests
//
//  Arguments de lancement des captures du sous-projet Santé.
//

import Testing
import Foundation
@testable import HydroBar

@Test func santeDebugBonusItems() {
    #expect(SanteDebug.bonusItem(arguments: ["app", "-HBBonus", "workout"])?.amountMl == 400)
    #expect(SanteDebug.bonusItem(arguments: ["app", "-HBBonus", "workout"])?.source
            == .workout(id: "debug", kind: .other, minutes: 45))
    #expect(SanteDebug.bonusItem(arguments: ["app", "-HBBonus", "heat"])?.source == .heat(celsius: 31))
}

@Test func santeDebugIgnoresUnknownBonus() {
    #expect(SanteDebug.bonusItem(arguments: ["app", "-HBBonus", "rain"]) == nil)
    #expect(SanteDebug.bonusItem(arguments: ["app"]) == nil)
}

private let debugParis: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private let debugNow = debugParis.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 15))!

@Test func santeDebugRunningChallenge() {
    let progress = SanteDebug.challengeProgress(arguments: ["app", "-HBChallenge", "wakeGlass:3"],
                                                now: debugNow, calendar: debugParis)
    #expect(progress?.id == .wakeGlass)
    #expect(progress?.days == [.done, .done, .open, .future, .future, .future, .future])
    #expect(progress?.dayNumber == 3)
    #expect(progress?.start == debugParis.date(from: DateComponents(year: 2026, month: 12, day: 12)))
}

@Test func santeDebugChallengeSummary() {
    let progress = SanteDebug.challengeProgress(arguments: ["app", "-HBChallenge", "end:6"],
                                                now: debugNow, calendar: debugParis)
    #expect(progress?.phase == .summary)
    #expect(progress?.validated == 6)
    #expect(progress?.days.last == .missed)
    #expect(SanteDebug.challengeProgress(arguments: ["app", "-HBChallenge", "rain:2"], now: debugNow, calendar: debugParis) == nil)
    #expect(SanteDebug.challengeProgress(arguments: ["app", "-HBChallenge", "spread:9"], now: debugNow, calendar: debugParis) == nil)
    #expect(SanteDebug.challengeProgress(arguments: ["app"], now: debugNow, calendar: debugParis) == nil)
}

@Test func santeDebugScheduledChallenge() {
    let progress = SanteDebug.challengeProgress(arguments: ["app", "-HBChallenge", "wakeGlass:0"],
                                                now: debugNow, calendar: debugParis)
    #expect(progress?.phase == .scheduled)
    #expect(progress?.days == Array(repeating: .future, count: Challenge.length))
    #expect(progress?.start == debugParis.date(from: DateComponents(year: 2026, month: 12, day: 15)))
}

@Test func santeDebugHeatOverridesTheDailyMaximum() {
    #expect(SanteDebug.heatCelsius(arguments: ["app", "-HBHeat", "31"]) == 31)
    #expect(SanteDebug.heatCelsius(arguments: ["app", "-HBHeat", "33.5"]) == 33.5)
    #expect(SanteDebug.heatCelsius(arguments: ["app", "-HBHeat", "33,5"]) == 33.5)
    #expect(SanteDebug.heatCelsius(arguments: ["app", "-HBHeat", "hot"]) == nil)
    #expect(SanteDebug.heatCelsius(arguments: ["app"]) == nil)
    // 31 °C propose +25 cl, 33 °C +50 cl.
    let settings = GoalBonus.Settings(sport: false, heat: true, suggestionsOff: false)
    #expect(GoalBonus.compute(workouts: [], temperatureMaxC: SanteDebug.heatCelsius(arguments: ["app", "-HBHeat", "31"]),
                              settings: settings).map(\.amountMl) == [250])
    #expect(GoalBonus.compute(workouts: [], temperatureMaxC: SanteDebug.heatCelsius(arguments: ["app", "-HBHeat", "33"]),
                              settings: settings).map(\.amountMl) == [500])
}

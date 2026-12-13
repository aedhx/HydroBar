//
//  DailyCelebrationTests.swift
//  HydroBarTests
//
//  La célébration de l'objectif sur iPhone se joue une fois par jour, au
//  moment où une prise franchit l'objectif.
//

import Testing
import Foundation
@testable import HydroBar

@Test func crossingTheGoalCelebratesOnce() {
    #expect(DailyCelebration.shouldCelebrate(previousTotalMl: 1_800, newTotalMl: 2_000, goalMl: 2_000,
                                             lastCelebratedDay: nil, today: "2026-12-13"))
}

@Test func aSecondCrossingTheSameDayIsNotCelebrated() {
    // Une prise supprimée puis remise refranchit l'objectif : pas de seconde fête.
    #expect(!DailyCelebration.shouldCelebrate(previousTotalMl: 1_800, newTotalMl: 2_000, goalMl: 2_000,
                                              lastCelebratedDay: "2026-12-13", today: "2026-12-13"))
}

@Test func yesterdaysCelebrationDoesNotBlockToday() {
    #expect(DailyCelebration.shouldCelebrate(previousTotalMl: 1_800, newTotalMl: 2_000, goalMl: 2_000,
                                             lastCelebratedDay: "2026-12-12", today: "2026-12-13"))
}

@Test func aDrinkBelowTheGoalIsNotCelebrated() {
    #expect(!DailyCelebration.shouldCelebrate(previousTotalMl: 1_000, newTotalMl: 1_200, goalMl: 2_000,
                                              lastCelebratedDay: nil, today: "2026-12-13"))
}

@Test func theDayKeyFollowsTheCalendarDay() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    let lateEvening = DateComponents(calendar: calendar, year: 2026, month: 12, day: 13, hour: 23, minute: 59).date!
    let nextMorning = DateComponents(calendar: calendar, year: 2026, month: 12, day: 14, hour: 0, minute: 1).date!
    #expect(DailyCelebration.dayKey(for: lateEvening, calendar: calendar) == "2026-12-13")
    #expect(DailyCelebration.dayKey(for: nextMorning, calendar: calendar) == "2026-12-14")
}

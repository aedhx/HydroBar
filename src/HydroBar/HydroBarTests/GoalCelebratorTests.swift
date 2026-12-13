//
//  GoalCelebratorTests.swift
//  HydroBarTests
//
//  La fête de l'objectif ne se joue qu'une fois par jour.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct GoalCelebratorTests {
    @Test func crossingTheGoalFiresOneBurstPerDay() {
        let defaults = UserDefaults(suiteName: "GoalCelebratorTests-\(UUID())")!
        let celebrator = GoalCelebrator(defaults: defaults, calendar: Calendar(identifier: .gregorian))
        let now = Date(timeIntervalSince1970: 1_797_000_000)
        celebrator.totalChanged(from: 1_800, to: 2_000, goalMl: 2_000, now: now)
        celebrator.totalChanged(from: 1_700, to: 2_100, goalMl: 2_000, now: now.addingTimeInterval(60))
        #expect(celebrator.burstID == 1)
    }
}

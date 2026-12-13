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
    private let calendar = Calendar(identifier: .gregorian)
    private let now = Date(timeIntervalSince1970: 1_797_000_000)

    /// Un réglage isolé, nettoyé à la fin du test par `cleanUp`.
    private func makeDefaults() -> (UserDefaults, cleanUp: () -> Void) {
        let name = "GoalCelebratorTests-\(UUID())"
        let defaults = UserDefaults(suiteName: name)!
        return (defaults, { defaults.removePersistentDomain(forName: name) })
    }

    @Test func crossingTheGoalFiresOneBurstPerDay() {
        let (defaults, cleanUp) = makeDefaults()
        defer { cleanUp() }
        let celebrator = GoalCelebrator(defaults: defaults, calendar: calendar)
        celebrator.totalChanged(from: 1_800, to: 2_000, goalMl: 2_000, now: now)
        celebrator.totalChanged(from: 1_700, to: 2_100, goalMl: 2_000, now: now.addingTimeInterval(60))
        #expect(celebrator.burstID == 1)
    }

    @Test func aZeroGoalNeverCelebrates() {
        let (defaults, cleanUp) = makeDefaults()
        defer { cleanUp() }
        let celebrator = GoalCelebrator(defaults: defaults, calendar: calendar)
        celebrator.totalChanged(from: 0, to: 500, goalMl: 0, now: now)
        #expect(celebrator.burstID == 0)
    }

    @Test func aNewDayRearmsTheCelebration() {
        let (defaults, cleanUp) = makeDefaults()
        defer { cleanUp() }
        let celebrator = GoalCelebrator(defaults: defaults, calendar: calendar)
        celebrator.totalChanged(from: 1_800, to: 2_000, goalMl: 2_000, now: now)
        celebrator.totalChanged(from: 1_800, to: 2_000, goalMl: 2_000, now: now.addingTimeInterval(2 * 86_400))
        #expect(celebrator.burstID == 2)
    }

    @Test func aChangeThatDoesNotCrossTheGoalStaysQuiet() {
        let (defaults, cleanUp) = makeDefaults()
        defer { cleanUp() }
        let celebrator = GoalCelebrator(defaults: defaults, calendar: calendar)
        celebrator.totalChanged(from: 500, to: 800, goalMl: 2_000, now: now)   // reste sous l'objectif
        celebrator.totalChanged(from: 800, to: 500, goalMl: 2_000, now: now)   // annulation
        #expect(celebrator.burstID == 0)
    }

    @Test func aSecondCelebratorOnTheSameDefaultsKeepsTheDayClosed() {
        let (defaults, cleanUp) = makeDefaults()
        defer { cleanUp() }
        GoalCelebrator(defaults: defaults, calendar: calendar)
            .totalChanged(from: 1_800, to: 2_000, goalMl: 2_000, now: now)
        let relaunched = GoalCelebrator(defaults: defaults, calendar: calendar)
        relaunched.totalChanged(from: 1_800, to: 2_000, goalMl: 2_000, now: now.addingTimeInterval(60))
        #expect(relaunched.burstID == 0)
    }
}

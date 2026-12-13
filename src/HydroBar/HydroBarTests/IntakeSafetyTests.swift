//
//  IntakeSafetyTests.swift
//  HydroBarTests
//

import Foundation
import Testing
@testable import HydroBar

struct IntakeSafetyTests {
    let now = Date(timeIntervalSinceReferenceDate: 800_000_000)

    func drink(_ minutesAgo: Double, _ amount: Double) -> IntakeEvent {
        IntakeEvent(date: now.addingTimeInterval(-minutesAgo * 60), amountMl: amount)
    }

    func note(_ events: [IntakeEvent], total: Double? = nil, goal: Double = 2000) -> SafetyNote? {
        IntakeSafety.note(todayEvents: events, totalMl: total ?? events.reduce(0) { $0 + $1.amountMl },
                          goalMl: goal, now: now)
    }

    @Test func exactlyOneLitreInAnHourIsFine() {
        #expect(note([drink(50, 500), drink(10, 500)]) == nil)
    }

    @Test func moreThanOneLitreInAnHour() {
        #expect(note([drink(50, 500), drink(10, 501)]) == .fastIntake)
    }

    @Test func windowSlides() {
        #expect(note([drink(61, 800), drink(5, 300)]) == nil)
    }

    @Test func wellAboveGoal() {
        #expect(note([], total: 3001) == .wellAboveGoal)
        #expect(note([], total: 3000) == nil)
    }

    @Test func fastWinsOverAboveGoal() {
        #expect(note([drink(5, 1100)], total: 3100) == .fastIntake)
    }

    @Test func aggregatesAreIgnored() {
        let aggregate = IntakeEvent(date: now.addingTimeInterval(-60), amountMl: 1500, isAggregate: true)
        #expect(note([aggregate]) == nil)
    }

    @Test func zeroGoalNeverAboveGoal() {
        #expect(note([], total: 5000, goal: 0) == nil)
    }
}

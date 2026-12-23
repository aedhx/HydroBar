//
//  GoalBonusGateTests.swift
//  HydroBarTests
//
//  Qui voit une proposition, et quand (spec Santé § 4.2 et 4.3).
//

import Testing
import Foundation
@testable import HydroBar

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func at(_ hour: Int, _ minute: Int = 0, day: Int = 14) -> Date {
    paris.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
}

private let workout = GoalBonus.Workout(id: "w1", kind: .other, minutes: 45)
private let settings = GoalBonus.Settings(sport: true, heat: false, suggestionsOff: false)
private let fresh = GoalBonusDecisions(day: "2026-12-14", keys: [])

private func proposal(now: Date, isReadOnly: Bool = false, settings: GoalBonus.Settings = settings,
                      bonusRaw: String = "", decisions: GoalBonusDecisions = fresh) -> GoalBonus.Item? {
    let window = ActiveWindow(on: now, startHour: 8, endHour: 22, calendar: paris)!
    let inputs = GoalBonus.Inputs(now: now, window: window, isReadOnly: isReadOnly, workouts: [workout],
                                  temperatureMaxC: nil, settings: settings, bonusRaw: bonusRaw, decisions: decisions)
    return GoalBonus.currentProposal(inputs, calendar: paris)
}

@Test func goalBonusGateProposesInTheActiveWindow() {
    #expect(proposal(now: at(12))?.id == "workout:w1")
}

@Test func goalBonusGateNothingWhenReadOnly() {
    #expect(proposal(now: at(12), isReadOnly: true) == nil)
}

@Test func goalBonusGateNothingInTheLastTwoActiveHours() {
    #expect(proposal(now: at(19, 59)) != nil)
    #expect(proposal(now: at(20)) == nil)
    #expect(proposal(now: at(7, 59)) == nil)
}

@Test func goalBonusGateNothingForAMedicalProfile() {
    let medical = GoalBonus.Settings(sport: true, heat: true, suggestionsOff: true)
    #expect(proposal(now: at(12), settings: medical) == nil)
}

@Test func goalBonusGateClosedDayProposesNothingThenReopens() {
    let closed = GoalBonusState.closedValue(on: at(9), calendar: paris)
    #expect(proposal(now: at(12), bonusRaw: closed) == nil)
    // Le lendemain, la fermeture de la veille ne compte plus.
    #expect(proposal(now: at(12, day: 15), bonusRaw: closed,
                     decisions: GoalBonusDecisions(day: "2026-12-15", keys: []))?.id == "workout:w1")
}

//
//  GoalBonusStateTests.swift
//  HydroBarTests
//
//  Réglage synchronisé `goalBonus` et choix locaux du jour (spec Santé § 4.3).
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

@Test func goalBonusStateCountsOnlyItsOwnDay() {
    let raw = GoalBonusState(day: "2026-12-14", ml: 400).encoded()
    #expect(GoalBonusState.ml(in: raw, on: at(9), calendar: paris) == 400)
    #expect(GoalBonusState.ml(in: raw, on: at(9, day: 15), calendar: paris) == 0)
    #expect(GoalBonusState.ml(in: "", on: at(9), calendar: paris) == 0)
    #expect(GoalBonusState.ml(in: "pas du JSON", on: at(9), calendar: paris) == 0)
}

@Test func goalBonusStateAddsUpToTheCap() {
    var raw = GoalBonusState.adding(600, to: "", on: at(9), calendar: paris)
    #expect(GoalBonusState.ml(in: raw, on: at(9), calendar: paris) == 600)
    raw = GoalBonusState.adding(600, to: raw, on: at(10), calendar: paris)
    #expect(GoalBonusState.ml(in: raw, on: at(10), calendar: paris) == 1_000)
    // Le bonus d'hier ne compte plus : le cumul repart du jour.
    raw = GoalBonusState.adding(250, to: raw, on: at(9, day: 15), calendar: paris)
    #expect(GoalBonusState.ml(in: raw, on: at(9, day: 15), calendar: paris) == 250)
}

@Test func goalBonusStateEncodesTheSpecFormat() {
    #expect(GoalBonusState(day: "2026-12-14", ml: 400).encoded() == #"{"day":"2026-12-14","ml":400}"#)
    #expect(GoalBonusState.decode(#"{"day":"2026-12-14","ml":400}"#) == GoalBonusState(day: "2026-12-14", ml: 400))
    #expect(GoalBonusState.decode(#"{"day":"2026-12-14","ml":-5}"#) == nil)
}

@Test func goalBonusStateAdjustsThePlannedGoal() {
    let raw = GoalBonusState(day: "2026-12-14", ml: 400).encoded()
    #expect(GoalBonusState.adjustedGoal(2_000, raw: raw, on: at(9), calendar: paris) == 2_400)
    #expect(GoalBonusState.adjustedGoal(2_000, raw: raw, on: at(9, day: 13), calendar: paris) == 2_000)
    #expect(GoalBonusState.adjustedGoal(2_000, raw: "", on: at(9), calendar: paris) == 2_000)
}

@Test func goalBonusDecisionsStartFreshEachDay() {
    var decisions = GoalBonusDecisions.load(nil, on: at(9), calendar: paris)
    #expect(decisions == GoalBonusDecisions(day: "2026-12-14", keys: []))
    decisions.insert("heat")
    decisions.insert("heat")
    #expect(decisions.keys == ["heat"])
    let raw = decisions.encoded()
    #expect(GoalBonusDecisions.load(raw, on: at(20), calendar: paris).keys == ["heat"])
    #expect(GoalBonusDecisions.load(raw, on: at(9, day: 15), calendar: paris).keys.isEmpty)
}

@Test func goalBonusStateClosedRoundTripsAndOldPayloadsStayOpen() {
    let closed = GoalBonusState(day: "2026-12-14", ml: 0, closed: true)
    #expect(closed.encoded() == #"{"closed":true,"day":"2026-12-14","ml":0}"#)
    #expect(GoalBonusState.decode(closed.encoded()) == closed)
    // Une valeur écrite avant `closed` se lit ouverte ; un `closed` illisible aussi.
    #expect(GoalBonusState.decode(#"{"day":"2026-12-14","ml":400}"#)?.closed == false)
    #expect(GoalBonusState.decode(#"{"day":"2026-12-14","ml":400,"closed":"oui"}"#)?.closed == false)
    // Un bonus ouvert ne porte pas `closed` : l'ancien format reste identique.
    #expect(GoalBonusState(day: "2026-12-14", ml: 400).encoded() == #"{"day":"2026-12-14","ml":400}"#)
}

@Test func goalBonusStateClosedLastsOneDayOnly() {
    let raw = GoalBonusState.closedValue(on: at(9), calendar: paris)
    #expect(GoalBonusState.isClosed(in: raw, on: at(20), calendar: paris))
    #expect(GoalBonusState.ml(in: raw, on: at(20), calendar: paris) == 0)
    #expect(!GoalBonusState.isClosed(in: raw, on: at(9, day: 15), calendar: paris))
    #expect(!GoalBonusState.isClosed(in: "", on: at(9), calendar: paris))
    // Un bonus qui retombe à 0 sans « Retirer » ne ferme rien.
    #expect(!GoalBonusState.isClosed(in: GoalBonusState(day: "2026-12-14", ml: 0).encoded(), on: at(9), calendar: paris))
}

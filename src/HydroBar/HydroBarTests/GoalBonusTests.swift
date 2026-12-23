//
//  GoalBonusTests.swift
//  HydroBarTests
//
//  Objectif adaptatif (spec Santé § 4.1 et 4.2) : seuils, arrondis, chaleur,
//  plafond, idempotence, profil médical, garde de fin de journée.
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

private let allOn = GoalBonus.Settings(sport: true, heat: true, suggestionsOff: false)
private let fresh = GoalBonusDecisions(day: "2026-12-14", keys: [])

private func sport(_ minutes: Int, id: String = "w1") -> GoalBonus.Workout {
    GoalBonus.Workout(id: id, kind: .other, minutes: minutes)
}

@Test func goalBonusSportNeedsTwentyMinutesAndRoundsToFiftyMl() {
    #expect(GoalBonus.amountMl(for: sport(19)) == nil)
    #expect(GoalBonus.amountMl(for: sport(20)) == 150)   // 166,7 ml → 150
    #expect(GoalBonus.amountMl(for: sport(45)) == 400)   // 375 ml → 400 (« Séance de 45 min · +40 cl »)
    #expect(GoalBonus.amountMl(for: sport(60)) == 500)
}

@Test func goalBonusWalkingAndHikingUseTheirOwnRate() {
    let walk = { (minutes: Int) in GoalBonus.Workout(id: "walk", kind: .walking, minutes: minutes) }
    #expect(GoalBonus.amountMl(for: walk(44)) == nil)
    #expect(GoalBonus.amountMl(for: walk(45)) == 200)    // 187,5 ml → 200
    #expect(GoalBonus.amountMl(for: walk(90)) == 400)    // 375 ml → 400
    #expect(GoalBonus.amountMl(for: sport(240)) == 1_000) // 2 000 ml, ramené au plafond
}

@Test func goalBonusHeatStepsAtTwentyEightAndThirtyTwo() {
    let heatOnly = GoalBonus.Settings(sport: false, heat: true, suggestionsOff: false)
    func amount(_ celsius: Double) -> Double? {
        GoalBonus.compute(workouts: [], temperatureMaxC: celsius, settings: heatOnly).first?.amountMl
    }
    #expect(amount(27.4) == nil)
    #expect(amount(27.6) == 250)   // arrondie à 28 °C, comme l'affichage
    #expect(amount(31) == 250)
    #expect(amount(32) == 500)
    #expect(GoalBonus.compute(workouts: [], temperatureMaxC: 35, settings: heatOnly).first?.source == .heat(celsius: 35))
}

@Test func goalBonusSwitchesOffEachSource() {
    let sportOnly = GoalBonus.Settings(sport: true, heat: false, suggestionsOff: false)
    let heatOnly = GoalBonus.Settings(sport: false, heat: true, suggestionsOff: false)
    #expect(GoalBonus.compute(workouts: [sport(45)], temperatureMaxC: 33, settings: sportOnly).map(\.id) == ["workout:w1"])
    #expect(GoalBonus.compute(workouts: [sport(45)], temperatureMaxC: 33, settings: heatOnly).map(\.id) == ["heat"])
    #expect(GoalBonus.compute(workouts: [sport(45)], temperatureMaxC: nil, settings: allOn).map(\.id) == ["workout:w1"])
}

@Test func goalBonusMedicalProfileGetsNothing() {
    let medical = GoalBonus.Settings(sport: true, heat: true, suggestionsOff: true)
    #expect(GoalBonus.compute(workouts: [sport(60)], temperatureMaxC: 34, settings: medical).isEmpty)
}

@Test func goalBonusSameWorkoutGivesOneItem() {
    let items = GoalBonus.compute(workouts: [sport(45), sport(45), sport(30, id: "w2")], temperatureMaxC: nil, settings: allOn)
    #expect(items.map(\.id) == ["workout:w1", "workout:w2"])
}

@Test func goalBonusProposalsStayUnderTheCap() {
    // Chaleur 500 ml, séance de 45 min 400 ml, séance de 30 min 250 ml.
    let items = GoalBonus.compute(workouts: [sport(45), sport(30, id: "w2")], temperatureMaxC: 33, settings: allOn)
    #expect(GoalBonus.proposals(from: items, acceptedMl: 0, decisions: fresh).map(\.amountMl) == [500, 400, 100])
    // 800 ml déjà acceptés : il reste 200 ml, pour le plus ancien seulement.
    let late = GoalBonus.proposals(from: items, acceptedMl: 800, decisions: fresh)
    #expect(late.map(\.id) == ["heat"])
    #expect(late.first?.amountMl == 200)
    #expect(GoalBonus.proposals(from: items, acceptedMl: 1_000, decisions: fresh).isEmpty)
}

@Test func goalBonusDecidedItemsDoNotComeBack() {
    let items = GoalBonus.compute(workouts: [sport(45)], temperatureMaxC: 30, settings: allOn)
    var decisions = fresh
    decisions.insert("heat")
    #expect(GoalBonus.proposals(from: items, acceptedMl: 250, decisions: decisions).map(\.id) == ["workout:w1"])
    // « Retirer » : plus rien ce jour-là.
    #expect(GoalBonus.proposals(from: items, acceptedMl: 0, decisions: decisions, isClosed: true).isEmpty)
}

@Test func goalBonusNoProposalInTheLastTwoActiveHours() throws {
    let window = try #require(ActiveWindow(on: at(12), startHour: 8, endHour: 22, calendar: paris))
    #expect(!GoalBonus.isProposalTime(now: at(7, 59), window: window))
    #expect(GoalBonus.isProposalTime(now: at(8), window: window))
    #expect(GoalBonus.isProposalTime(now: at(19, 59), window: window))
    #expect(!GoalBonus.isProposalTime(now: at(20), window: window))
    #expect(!GoalBonus.isProposalTime(now: at(22, 30), window: window))
}

@Test func goalBonusPlateTextsNameTheDurationTemperatureAndAmount() {
    let format: (Double) -> String = { "\(Int($0)) ml" }
    let workout = GoalBonus.Item(source: .workout(id: "w1", kind: .other, minutes: 45), amountMl: 400)
    let heat = GoalBonus.Item(source: .heat(celsius: 31), amountMl: 250)
    #expect(GoalBonus.title(for: workout).contains(GoalBonus.durationText(minutes: 45)))
    #expect(GoalBonus.title(for: heat).contains(GoalBonus.temperatureText(celsius: 31)))
    #expect(GoalBonus.title(for: workout) != GoalBonus.title(for: heat))
    #expect(GoalBonus.question(for: workout, format: format).contains("400 ml"))
    #expect(GoalBonus.question(for: heat, format: format).contains("250 ml"))
    #expect(GoalBonus.actionTitle(for: workout, format: format).contains("400 ml"))
    #expect(GoalBonus.actionTitle(for: heat, format: format).contains("250 ml"))
}

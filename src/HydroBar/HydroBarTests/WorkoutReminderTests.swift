//
//  WorkoutReminderTests.swift
//  HydroBarTests
//
//  « Après le sport » (spec Santé § 5.3) : séance éligible, garde de fin de
//  journée, bonus seulement si Sport est actif, profil médical, registre, et
//  les mêmes gardes quand l'action de la notification est touchée.
//

import Testing
import Foundation
@testable import HydroBar

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func at(_ hour: Int, _ minute: Int = 0) -> Date {
    paris.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: hour, minute: minute))!
}

private let window = ActiveWindow(start: at(8), end: at(22))
private let fresh = GoalBonusDecisions(day: "2026-12-14", keys: [])
private let format: (Double) -> String = { "\(Int($0)) ml" }
private let run45 = GoalBonus.Workout(id: "w1", kind: .other, minutes: 45)

private func content(_ workout: GoalBonus.Workout = run45, now: Date = at(12), sport: Bool = true, medical: Bool = false,
                     accepted: Double = 0, decisions: GoalBonusDecisions = fresh,
                     closed: Bool = false) -> WorkoutReminder.Content? {
    let state = WorkoutReminder.BonusState(sportOn: sport, isMedical: medical, acceptedMl: accepted,
                                           decisions: decisions, isClosed: closed)
    return WorkoutReminder.content(for: workout, now: now, window: window, bonus: state, format: format)
}

private func canAccept(now: Date = at(12), readOnly: Bool = false, medical: Bool = false, sport: Bool = true,
                       bonusRaw: String = "", decisions: GoalBonusDecisions = fresh,
                       key: String = "workout:w1", amount: Double = 400) -> Bool {
    let state = WorkoutReminder.AcceptState(now: now, window: window, isReadOnly: readOnly, isMedical: medical,
                                            sportBonusOn: sport, bonusRaw: bonusRaw, decisions: decisions)
    return WorkoutReminder.canAccept(key: key, amountMl: amount, state, calendar: paris)
}

@Test func workoutReminderSkipsShortAndLateWorkouts() {
    #expect(content(GoalBonus.Workout(id: "w2", kind: .other, minutes: 15)) == nil)
    #expect(content(now: at(20, 30)) == nil)
    #expect(content(now: at(7)) == nil)
    #expect(content()?.body.contains("400 ml") == true)
}

@Test func workoutReminderOffersTheBonusWhenSportIsOn() {
    #expect(content()?.bonus == GoalBonus.Item(source: .workout(id: "w1", kind: .other, minutes: 45), amountMl: 400))
    #expect(content(sport: false)?.bonus == nil)
    #expect(content(accepted: 800)?.bonus?.amountMl == 200)
    var decided = fresh
    decided.insert("workout:w1")
    #expect(content(decisions: decided)?.bonus == nil)
    #expect(WorkoutReminder.categoryIdentifier(bonusMl: 400) == "WORKOUT_BONUS_400")
    #expect(WorkoutReminder.bonusAmounts.count == 20)
}

@Test func workoutReminderMedicalGetsTheDrinkWithoutBonus() {
    // Un verre, pas un objectif : le rappel « buvez » reste envoyé.
    let medical = content(medical: true)
    #expect(medical != nil)
    #expect(medical?.bonus == nil)
}

@Test func workoutReminderRemovedDayKeepsTheDrinkWithoutBonus() {
    // « Retirer » ferme les propositions du jour : plus d'action, le verre reste.
    let closed = content(closed: true)
    #expect(closed != nil)
    #expect(closed?.bonus == nil)
}

@Test func workoutReminderRemembersFiftySeenWorkouts() {
    var seen: [String] = []
    for index in 0..<60 {
        seen = WorkoutReminder.remember("w\(index)", in: seen)
    }
    #expect(seen.count == 50)
    #expect(seen.first == "w10")
    #expect(WorkoutReminder.remember("w59", in: seen) == seen)
    #expect(WorkoutReminder.identifierPrefix == "HYDRATION_REMINDER_WORKOUT_")
}

@Test func workoutReminderActionAddsInTheWindow() {
    #expect(canAccept())
}

@Test func workoutReminderActionRefusedAfterRetirer() {
    let closed = GoalBonusState.closedValue(on: at(12), calendar: paris)
    #expect(!canAccept(bonusRaw: closed))
}

@Test func workoutReminderActionRefusedAfterTheCutoff() {
    #expect(!canAccept(now: at(20, 30)))
    #expect(!canAccept(now: at(7)))
}

@Test func workoutReminderActionRefusedWhenMedicalReadOnlyOrSportOff() {
    #expect(!canAccept(medical: true))
    #expect(!canAccept(readOnly: true))
    #expect(!canAccept(sport: false))
}

@Test func workoutReminderActionRefusedWhenAlreadyDecidedOrForged() {
    var decided = fresh
    decided.insert("workout:w1")
    #expect(!canAccept(decisions: decided))
    #expect(!canAccept(key: "heat:31"))
    #expect(!canAccept(amount: 425))
}

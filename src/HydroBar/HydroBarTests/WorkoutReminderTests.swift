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

private func inputs(now: Date = at(12), readOnly: Bool = false, medical: Bool = false, sport: Bool = true,
                    bonusRaw: String = "", decisions: GoalBonusDecisions = fresh) -> GoalBonus.Inputs {
    GoalBonus.Inputs(now: now, window: window, isReadOnly: readOnly, workouts: [],
                     temperatureMaxC: nil, settings: GoalBonus.Settings(sport: sport, heat: false, suggestionsOff: medical),
                     bonusRaw: bonusRaw, decisions: decisions)
}

private func content(_ workout: GoalBonus.Workout = run45, now: Date = at(12), sport: Bool = true, medical: Bool = false,
                     accepted: Double = 0, decisions: GoalBonusDecisions = fresh, closed: Bool = false,
                     readOnly: Bool = false) -> WorkoutReminder.Content? {
    var raw = ""
    if closed {
        raw = GoalBonusState.closedValue(on: now, calendar: paris)
    } else if accepted > 0 {
        raw = GoalBonusState.adding(accepted, to: "", on: now, calendar: paris)
    }
    return WorkoutReminder.content(for: workout, inputs(now: now, readOnly: readOnly, medical: medical, sport: sport,
                                                       bonusRaw: raw, decisions: decisions),
                                   calendar: paris, format: format)
}

private func canAccept(now: Date = at(12), readOnly: Bool = false, medical: Bool = false, sport: Bool = true,
                       bonusRaw: String = "", decisions: GoalBonusDecisions = fresh,
                       key: String = "workout:w1", amount: Double = 400, issued: Date? = nil) -> Bool {
    WorkoutReminder.canAccept(key: key, amountMl: amount, issuedAt: issued ?? now,
                              inputs(now: now, readOnly: readOnly, medical: medical, sport: sport,
                                     bonusRaw: bonusRaw, decisions: decisions), calendar: paris)
}

private func canDismiss(now: Date = at(12), readOnly: Bool = false, medical: Bool = false,
                        bonusRaw: String = "", decisions: GoalBonusDecisions = fresh, key: String = "workout:w1",
                        issued: Date? = nil) -> Bool {
    WorkoutReminder.canDismiss(key: key, issuedAt: issued ?? now, inputs(now: now, readOnly: readOnly, medical: medical,
                                                bonusRaw: bonusRaw, decisions: decisions), calendar: paris)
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

@Test func workoutReminderMedicalNamesNoAmount() {
    // Le rappel de boire reste envoyé, sans quantité : elle vient du médecin.
    let medical = content(medical: true)
    #expect(medical?.body.contains(GoalBonus.durationText(minutes: 45)) == true)
    #expect(medical?.body.contains("ml") == false)
    #expect(medical?.bonus == nil)
    // Les mêmes séances et les mêmes heures que les autres.
    #expect(content(GoalBonus.Workout(id: "w2", kind: .other, minutes: 15), medical: true) == nil)
    #expect(content(now: at(20, 30), medical: true) == nil)
}

@Test(.enabled(if: SourceCatalog.isReadable)) func workoutReminderWithoutAmountIsTranslated() {
    let key = "Nice %@ workout · remember to drink."
    #expect(SourceCatalog.source("HydroBarCore/WorkoutReminder.swift").contains("\"\(key)\""))
    for language in SourceCatalog.languages {
        let value = SourceCatalog.value(SourceCatalog.strings(SourceCatalog.localizable), key: key, language: language)
        #expect(value?.components(separatedBy: "%@").count == 2, "\(language)")
    }
}

@Test func workoutReminderRemovedDayKeepsTheDrinkWithoutBonus() {
    // « Retirer » ferme les propositions du jour : plus d'action, le verre reste.
    let closed = content(closed: true)
    #expect(closed != nil)
    #expect(closed?.bonus == nil)
}

@Test func workoutReminderReadOnlyKeepsTheDrinkWithoutBonus() {
    let readOnly = content(readOnly: true)
    #expect(readOnly != nil)
    #expect(readOnly?.bonus == nil)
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

@Test func workoutReminderActionRefusedWhenReadOnly() {
    #expect(!canAccept(readOnly: true))
}

@Test func workoutReminderDismissWorksInTheWindowOnly() {
    #expect(canDismiss())
    #expect(!canDismiss(now: at(20, 30)))
    #expect(!canDismiss(medical: true))
    #expect(!canDismiss(readOnly: true))
    #expect(!canDismiss(bonusRaw: GoalBonusState.closedValue(on: at(12), calendar: paris)))
    var decided = fresh
    decided.insert("workout:w1")
    #expect(!canDismiss(decisions: decided))
    #expect(!canDismiss(key: "heat:31"))
}

@Test func workoutReminderDismissActionIsDistinct() {
    #expect(WorkoutReminder.dismissAction == "DISMISS_GOAL_BONUS")
    #expect(WorkoutReminder.dismissAction != WorkoutReminder.bonusAction)
}

@Test func goalBonusIsOpenSharesTheProposalGate() {
    let open = inputs()
    #expect(GoalBonus.isOpen(open, calendar: paris))
    #expect(!GoalBonus.isOpen(inputs(readOnly: true), calendar: paris))
    #expect(!GoalBonus.isOpen(inputs(medical: true), calendar: paris))
    #expect(!GoalBonus.isOpen(inputs(now: at(21)), calendar: paris))
    #expect(!GoalBonus.isOpen(inputs(bonusRaw: GoalBonusState.closedValue(on: at(12), calendar: paris)), calendar: paris))
}

@Test func workoutReminderAcceptThenReplayIsRefused() {
    // Ce que le manager enchaîne : porte, écriture du bonus et du choix, puis
    // un second toucher (ou un « Non merci » tardif) ne fait plus rien.
    var decisions = fresh
    #expect(canAccept(decisions: decisions))
    decisions.insert("workout:w1")
    let raw = GoalBonusState.adding(400, to: "", on: at(12), calendar: paris)
    #expect(GoalBonusState.ml(in: raw, on: at(12), calendar: paris) == 400)
    #expect(!canAccept(bonusRaw: raw, decisions: decisions))
    #expect(!canDismiss(bonusRaw: raw, decisions: decisions))
    // « Non merci » d'abord : l'ajout est refusé ensuite, le bonus reste à 0.
    var dismissed = fresh
    #expect(canDismiss())
    dismissed.insert("workout:w1")
    #expect(!canAccept(decisions: dismissed))
    #expect(GoalBonusState.ml(in: "", on: at(12), calendar: paris) == 0)
}

@Test func workoutReminderYesterdaysNotificationDoesNothingToday() {
    let yesterday = paris.date(byAdding: .day, value: -1, to: at(12))!
    #expect(!canAccept(issued: yesterday))
    #expect(!canDismiss(issued: yesterday))
    #expect(canAccept(issued: at(9)))
    #expect(canDismiss(issued: at(9)))
}

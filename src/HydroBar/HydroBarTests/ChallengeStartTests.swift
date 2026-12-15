//
//  ChallengeStartTests.swift
//  HydroBarTests
//
//  Un défi lancé quand le jour ne peut plus être réussi commence le
//  lendemain (recette : « Un verre au réveil » lancé à 11 h 49). Défi par
//  défi : le jour même tant qu'une prise future peut encore le valider (ou
//  qu'il l'est déjà), le lendemain sinon. Avant son départ, le défi est
//  « prévu » : aucun jour en cours, aucun bilan.
//

import Testing
import Foundation
@testable import HydroBar

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func at(_ hour: Int, _ minute: Int = 0, day: Int = 14, month: Int = 12) -> Date {
    paris.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
}

/// Heures actives 8 h – 22 h, objectif 2 L.
private let workDay = Challenge.Day(startHour: 8, endHour: 22, goalMl: 2_000)
private let today = at(0)
private let tomorrow = at(0, day: 15)

private func drink(_ date: Date, _ ml: Double = 250, _ drinkID: String? = nil) -> IntakeEvent {
    IntakeEvent(date: date, amountMl: ml, drinkID: drinkID)
}

private func startDay(_ id: ChallengeID, _ events: [IntakeEvent] = [], now: Date) -> Date {
    Challenge.startDay(for: id, log: IntakeLog(events: events), now: now,
                       activeHours: { _ in workDay }, calendar: paris)
}

@Test func challengeWakeGlassStartsTomorrowAfterTheFirstActiveHour() {
    #expect(startDay(.wakeGlass, now: at(7)) == today)
    #expect(startDay(.wakeGlass, now: at(8, 30)) == today)
    // La prise doit tomber avant 9 h : à 9 h pile, c'est trop tard.
    #expect(startDay(.wakeGlass, now: at(9)) == tomorrow)
    #expect(startDay(.wakeGlass, now: at(11, 49)) == tomorrow)
    // Déjà validé ce matin : le jour compte.
    #expect(startDay(.wakeGlass, [drink(at(8, 20))], now: at(11, 49)) == today)
}

@Test func challengeWaterFirstStartsTomorrowAfterAnotherFirstDrink() {
    #expect(startDay(.waterFirst, now: at(15)) == today)
    #expect(startDay(.waterFirst, [drink(at(9)), drink(at(10), 200, "coffee")], now: at(15)) == today)
    #expect(startDay(.waterFirst, [drink(at(9), 250, "sparkling")], now: at(15)) == today)
    #expect(startDay(.waterFirst, [drink(at(9), 200, "coffee"), drink(at(10))], now: at(15)) == tomorrow)
}

@Test func challengeSpreadStartsTomorrowOnceAThirdHasPassedEmpty() {
    // Tiers : 8 h – 12 h 40, 12 h 40 – 17 h 20, 17 h 20 – 22 h.
    #expect(startDay(.spread, now: at(10)) == today)
    #expect(startDay(.spread, now: at(13)) == tomorrow)
    #expect(startDay(.spread, [drink(at(9))], now: at(13)) == today)
    #expect(startDay(.spread, [drink(at(9))], now: at(18)) == tomorrow)
    #expect(startDay(.spread, [drink(at(9)), drink(at(14)), drink(at(19))], now: at(22, 30)) == today)
}

@Test func challengeNoEveningCatchUpStartsTomorrowWhenTheEveningIsAlreadyTooHeavy() {
    #expect(startDay(.noEveningCatchUp, now: at(17)) == today)
    // Après 18 h sans rien bu : toute prise serait du soir.
    #expect(startDay(.noEveningCatchUp, now: at(19)) == tomorrow)
    #expect(startDay(.noEveningCatchUp, [drink(at(10), 600), drink(at(19), 300)], now: at(20)) == today)
    #expect(startDay(.noEveningCatchUp, [drink(at(10), 500), drink(at(18), 500)], now: at(20)) == tomorrow)
}

@Test func challengeLessAfternoonCoffeeStartsTomorrowAfterAnAfternoonCoffee() {
    #expect(startDay(.lessAfternoonCoffee, now: at(15)) == today)
    #expect(startDay(.lessAfternoonCoffee, [drink(at(9), 200, "coffee")], now: at(15)) == today)
    #expect(startDay(.lessAfternoonCoffee, [drink(at(14, 30), 200, "tea")], now: at(15)) == tomorrow)
}

@Test func challengeRegularDaysAlwaysStartsToday() {
    // La moitié de l'objectif reste possible jusqu'à minuit.
    #expect(startDay(.regularDays, now: at(23)) == today)
}

@Test func challengeStartingTomorrowKeepsWallClockAcrossDST() {
    // Lancé le 28 mars à midi : départ le 29, jour de 23 h.
    #expect(startDay(.wakeGlass, now: at(12, day: 28, month: 3)) == at(0, day: 29, month: 3))
}

@Test func challengeScheduledBeforeItsFirstDay() {
    #expect(Challenge.phase(start: tomorrow, now: at(12)) == .scheduled)
    #expect(Challenge.phase(start: tomorrow, now: at(0, 5, day: 15)) == .running(dayIndex: 0))
    let week = Challenge.evaluate(.wakeGlass, log: IntakeLog(events: [drink(at(8, 20))]), start: tomorrow, now: at(12),
                                  activeHours: { _ in workDay }, calendar: paris)
    #expect(week == Array(repeating: .future, count: Challenge.length))
    let active = ActiveChallenge(id: .wakeGlass, start: tomorrow, calendar: paris)
    let progress = Challenge.progress(of: active, log: IntakeLog(), now: at(12), activeHours: { _ in workDay }, calendar: paris)
    #expect(progress?.phase == .scheduled)
    #expect(progress?.dayNumber == nil)
    #expect(progress?.validated == 0)
    #expect(progress.flatMap { Challenge.record(for: $0, calendar: paris) } == nil)
}

private extension Challenge {
    static func phase(start: Date, now: Date) -> ChallengePhase {
        phase(start: start, now: now, calendar: paris)
    }
}

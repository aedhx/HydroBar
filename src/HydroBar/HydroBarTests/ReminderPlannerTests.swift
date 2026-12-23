//
//  ReminderPlannerTests.swift
//  HydroBarTests
//
//  Rappels intelligents (F6) : plage active, objectif atteint, cadence
//  adaptative, pause.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func at(day: Int = 15, _ hour: Int, _ minute: Int = 0) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute))!
}

private func context(now: Date, lastDrink: Date, interval: Int = 60,
                     goalReached: Bool = false, behind: Bool = false,
                     notBefore: Date? = nil) -> ReminderPlanner.Context {
    ReminderPlanner.Context(now: now, lastDrink: lastDrink, intervalMinutes: interval,
                            activeStartHour: 8, activeEndHour: 22,
                            goalReachedToday: goalReached, behindPace: behind,
                            notBefore: notBefore, calendar: utc)
}

@Test func remindsOneIntervalAfterTheLastDrink() {
    let dates = ReminderPlanner.upcoming(context(now: at(10), lastDrink: at(10)), limit: 3)
    #expect(dates == [at(11), at(12, 30), at(14, 30)])
}

@Test func neverRemindsOutsideActiveHours() {
    // Dernière prise à 21 h 30 : le rappel de 22 h 30 glisse au lendemain 8 h.
    let dates = ReminderPlanner.upcoming(context(now: at(21, 30), lastDrink: at(21, 30)), limit: 2)
    #expect(dates == [at(day: 16, 8), at(day: 16, 9, 30)])
}

@Test func waitsForTheMorningAtNight() {
    let dates = ReminderPlanner.upcoming(context(now: at(3), lastDrink: at(day: 14, 21)), limit: 1)
    #expect(dates == [at(8)])
}

@Test func stopsForTheDayOnceTheGoalIsReached() {
    let dates = ReminderPlanner.upcoming(context(now: at(15), lastDrink: at(15), goalReached: true), limit: 1)
    #expect(dates == [at(day: 16, 8)])
}

@Test func onlyTheFirstReminderComesSoonerWhenBehind() {
    // 60 min → 40 min, puis l'espacement ordinaire.
    let dates = ReminderPlanner.upcoming(context(now: at(10), lastDrink: at(10), behind: true), limit: 2)
    #expect(dates == [at(10, 40), at(12, 10)])
}

@Test func theAdaptiveCadenceNeverGoesBelowFifteenMinutes() {
    let dates = ReminderPlanner.upcoming(context(now: at(10), lastDrink: at(10), interval: 15, behind: true), limit: 1)
    #expect(dates == [at(10, 15)])
}

@Test func beingBehindNeverDelaysAReminder() {
    // Le plancher de 15 min ne rallonge pas un intervalle plus court.
    let dates = ReminderPlanner.upcoming(context(now: at(10), lastDrink: at(10), interval: 10, behind: true), limit: 1)
    #expect(dates == [at(10, 10)])
}

@Test func tomorrowStartsAgainAtTheNormalCadence() {
    let dates = ReminderPlanner.upcoming(context(now: at(21, 30), lastDrink: at(21, 30), behind: true), limit: 2)
    #expect(dates == [at(day: 16, 8), at(day: 16, 9, 30)])
}

@Test func resumesAfterASnooze() {
    let dates = ReminderPlanner.upcoming(context(now: at(10), lastDrink: at(10), notBefore: at(13, 30)), limit: 2)
    #expect(dates == [at(13, 30), at(15)])
}

@Test func keepsTheCadenceAfterALongAbsence() {
    // Dernière prise à 10 h (rappels de 11 h et 12 h 30), retour à 12 h 40 :
    // prochain rappel à 14 h 30, pas une rafale de rappels en retard.
    let dates = ReminderPlanner.upcoming(context(now: at(12, 40), lastDrink: at(10)), limit: 1)
    #expect(dates == [at(14, 30)])
}

@Test func doesNotReplayDaysOfAbsence() {
    let dates = ReminderPlanner.upcoming(context(now: at(10, 30), lastDrink: at(day: 1, 10)), limit: 1)
    #expect(dates.first.map { $0 > at(10, 30) && $0 <= at(11, 30) } == true)
}

@Test func aReminderIsDueOnlyAfterTheInterval() {
    #expect(!ReminderPlanner.isDue(context(now: at(10, 30), lastDrink: at(10))))
    #expect(ReminderPlanner.isDue(context(now: at(11, 5), lastDrink: at(10))))
    #expect(!ReminderPlanner.isDue(context(now: at(23), lastDrink: at(20))))
}

// MARK: - Espacement

@Test func unansweredRemindersSpaceOut() {
    // 30, 45, 60, 90, puis 120 minutes.
    let dates = ReminderPlanner.upcoming(context(now: at(9), lastDrink: at(9), interval: 30), limit: 6)
    #expect(dates == [at(9, 30), at(10, 15), at(11, 15), at(12, 45), at(14, 45), at(16, 45)])
}

@Test func theCountIsReadFromTheLastDrinkNotFromNow() {
    // Recalculer à 11 h 30 donne la même suite, sans rien stocker.
    let dates = ReminderPlanner.upcoming(context(now: at(11, 30), lastDrink: at(9), interval: 30), limit: 2)
    #expect(dates == [at(12, 45), at(14, 45)])
}

@Test func aDrinkStartsTheCountAgain() {
    let dates = ReminderPlanner.upcoming(context(now: at(13), lastDrink: at(13), interval: 30), limit: 2)
    #expect(dates == [at(13, 30), at(14, 15)])
}

@Test func aNewDayStartsTheCountAgain() {
    let dates = ReminderPlanner.upcoming(context(now: at(20), lastDrink: at(17), interval: 60), limit: 4)
    // 18 h, 19 h 30, 21 h 30, puis le lendemain 8 h et 9 h 30.
    #expect(dates == [at(21, 30), at(day: 16, 8), at(day: 16, 9, 30), at(day: 16, 11, 30)])
}

@Test func theEndOfASnoozeStartsTheCountAgain() {
    let dates = ReminderPlanner.upcoming(context(now: at(12), lastDrink: at(9), interval: 60, notBefore: at(13, 30)), limit: 2)
    #expect(dates == [at(13, 30), at(15)])
}

/// La pause finie, un recalcul (chaque retour sur l'iPhone, chaque rappel sur
/// le Mac) garde la suite partie de sa fin.
@Test func anEndedSnoozeKeepsTheSameDates() {
    let after = context(now: at(14), lastDrink: at(9), interval: 60, notBefore: at(13, 30))
    #expect(ReminderPlanner.upcoming(after, limit: 2) == [at(15), at(17)])
    #expect(ReminderPlanner.isDue(after))
    // Un verre depuis : la pause passée ne compte plus.
    let drank = context(now: at(14), lastDrink: at(13, 45), interval: 60, notBefore: at(13, 30))
    #expect(ReminderPlanner.upcoming(drank, limit: 2) == [at(14, 45), at(16, 15)])
    // Une pause d'un jour passé non plus.
    let old = context(now: at(14), lastDrink: at(9), interval: 60, notBefore: at(day: 14, 13))
    #expect(ReminderPlanner.upcoming(old, limit: 2) == [at(16, 30), at(20, 30)])
}

// MARK: « Reprendre »

private func resumed(now: Date, lastDrink: Date, at resumedAt: Date, behind: Bool = false) -> ReminderPlanner.Context {
    var input = context(now: now, lastDrink: lastDrink, interval: 60, behind: behind)
    input.resumedAt = resumedAt
    return input
}

/// Reprise à 14 h : aucun rappel n'est parti à 14 h, le premier attend un
/// intervalle entier, et un recalcul garde la suite.
@Test func resumingByHandWaitsOneWholeInterval() {
    let dates = [at(15), at(16, 30), at(18, 30)]
    #expect(ReminderPlanner.upcoming(resumed(now: at(14), lastDrink: at(9), at: at(14)), limit: 3) == dates)
    #expect(ReminderPlanner.upcoming(resumed(now: at(16), lastDrink: at(9), at: at(14)), limit: 2) == Array(dates.dropFirst()))
    // Trois jours sans rien : pareil.
    #expect(ReminderPlanner.upcoming(resumed(now: at(14), lastDrink: at(day: 12, 9), at: at(14)), limit: 3) == dates)
    #expect(!ReminderPlanner.isDue(resumed(now: at(14, 30), lastDrink: at(9), at: at(14))))
    #expect(ReminderPlanner.isDue(resumed(now: at(15), lastDrink: at(9), at: at(14))))
}

@Test func resumingNeverMovesAReminderStillToCome() {
    // Verre à 13 h 30 : 14 h 30 était déjà après la reprise.
    let recent = resumed(now: at(14), lastDrink: at(13, 30), at: at(14))
    #expect(ReminderPlanner.upcoming(recent, limit: 2) == [at(14, 30), at(16)])
    #expect(!ReminderPlanner.countsFromResume(recent))
    // Un verre depuis, ou un autre jour : la reprise ne compte plus.
    #expect(ReminderPlanner.upcoming(resumed(now: at(17), lastDrink: at(16), at: at(14)), limit: 1) == [at(18, 30)])
    let nextDay = resumed(now: at(day: 16, 7), lastDrink: at(9), at: at(14))
    #expect(ReminderPlanner.upcoming(nextDay, limit: 2) == [at(day: 16, 8), at(day: 16, 9, 30)])
}

@Test func beingBehindTightensTheReminderAfterAResume() {
    let behind = resumed(now: at(14), lastDrink: at(9), at: at(14), behind: true)
    #expect(ReminderPlanner.countsFromResume(behind))
    #expect(ReminderPlanner.upcoming(behind, limit: 2) == [at(14, 40), at(16, 10)])
}

// MARK: Appels

private func afterCall(from start: Date, to end: Date, lastDrink: Date = at(9), previous: Date? = nil) -> Bool {
    var input = context(now: end, lastDrink: lastDrink, interval: 30)
    input.afterCall = previous
    return ReminderPlanner.missedDuringCall(startedAt: start, input)
}

/// Prise à 9 h, 30 min : rappels à 9 h 30, 10 h 15, 11 h 15 et 12 h 45.
@Test func aCallWithoutAMissedReminderAddsNone() {
    #expect(!afterCall(from: at(9, 35), to: at(9, 50)))
    #expect(!afterCall(from: at(10, 20), to: at(10, 30)))
    #expect(!afterCall(from: at(10, 40), to: at(11)))
    #expect(!afterCall(from: at(12), to: at(12, 15)))
}

@Test func aReminderMissedDuringTheCallComesAfterIt() {
    #expect(afterCall(from: at(9, 20), to: at(9, 50)))
    #expect(afterCall(from: at(10, 20), to: at(12, 15)))
    // Pile à la fin de l'appel ; pile au début, il a sonné.
    #expect(afterCall(from: at(10), to: at(10, 15)))
    #expect(!afterCall(from: at(10, 15), to: at(10, 30)))
}

@Test func aDrinkDuringTheCallCancelsTheReminder() {
    #expect(!afterCall(from: at(10), to: at(10, 30), lastDrink: at(10, 5)))
    #expect(!afterCall(from: at(10), to: at(12), lastDrink: at(10, 5)))
}

@Test func noReminderAfterACallThatEndsOutsideActiveHours() {
    #expect(!afterCall(from: at(20), to: at(22, 30)))
}

/// Un rappel écarté parce que collé au précédent rappel d'après appel n'est pas
/// « tombé » pendant l'appel suivant.
@Test func aReminderAlreadyDroppedIsNotMissedAgain() {
    #expect(afterCall(from: at(10, 10), to: at(10, 20)))
    #expect(!afterCall(from: at(10, 10), to: at(10, 20), previous: at(10, 1)))
}

@Test func aGapNeverExceedsFourHours() {
    let dates = ReminderPlanner.upcoming(context(now: at(8), lastDrink: at(8), interval: 120), limit: 3)
    #expect(dates == [at(10), at(13), at(17)])
}

@Test func aLongChosenIntervalIsNeverShortened() {
    let dates = ReminderPlanner.upcoming(context(now: at(8), lastDrink: at(8), interval: 300), limit: 2)
    #expect(dates == [at(13), at(18)])
}

@Test func withoutAdaptingTheIntervalStaysFixed() {
    var fixed = context(now: at(10), lastDrink: at(10))
    fixed.spacesOut = false
    #expect(ReminderPlanner.upcoming(fixed, limit: 3) == [at(11), at(12), at(13)])
    // Fixe veut dire fixe : le retard ne resserre rien non plus.
    fixed.behindPace = true
    #expect(ReminderPlanner.upcoming(fixed, limit: 3) == [at(11), at(12), at(13)])
}

@Test func aDrinkFromLongAgoGivesTheSameDatesAllDay() {
    // Trois jours sans rien : la suite d'aujourd'hui part du début de la journée,
    // pas d'un point qui glisse avec l'heure.
    let morning = ReminderPlanner.upcoming(context(now: at(7), lastDrink: at(day: 12, 10)), limit: 3)
    let noon = ReminderPlanner.upcoming(context(now: at(9), lastDrink: at(day: 12, 10)), limit: 2)
    #expect(morning == [at(8), at(9, 30), at(11, 30)])
    #expect(noon == [at(9, 30), at(11, 30)])
    // Un intervalle plus long que la nuit n'y change rien.
    let long = ReminderPlanner.upcoming(context(now: at(7), lastDrink: at(day: 12, 10), interval: 480), limit: 2)
    #expect(long == [at(8), at(16)])
}

/// Recalculer à n'importe quelle minute rend la suite déjà programmée : ni
/// rappel en plus, ni rappel sauté, même passé 24 h sans boire.
@Test(arguments: [(8, 22), (0, 24)], [at(day: 14, 15), at(day: 15, 7, 20)])
func replanningNeverMovesTheDatesOfTheDay(_ hours: (Int, Int), _ lastDrink: Date) {
    func plan(_ now: Date) -> [Date] {
        var input = context(now: now, lastDrink: lastDrink, interval: 45)
        (input.activeStartHour, input.activeEndHour) = hours
        return ReminderPlanner.upcoming(input, limit: 40)
    }
    let start = max(lastDrink, at(0))
    let whole = plan(start).filter { $0 < at(day: 16, 0) }
    #expect(whole.count > 3)
    for minute in stride(from: 0, to: 24 * 60, by: 7) {
        let now = start.addingTimeInterval(Double(minute) * 60)
        guard now < at(day: 16, 0) else { break }
        #expect(plan(now).filter { $0 < at(day: 16, 0) } == whole.filter { $0 > now })
    }
}

/// La pastille du mode Ne pas déranger suit la même suite.
@Test func theBadgeWaitsForTheTightenedReminder() {
    #expect(!ReminderPlanner.isDue(context(now: at(10, 39), lastDrink: at(10), behind: true)))
    #expect(ReminderPlanner.isDue(context(now: at(10, 40), lastDrink: at(10), behind: true)))
}

// MARK: - Le retard, jugé à l'heure du rappel resserré

private func isBehind(_ currentMl: Double, lastDrink: Date = at(10), endHour: Int = 22) -> Bool {
    ReminderPlanner.isBehindAtTightened(lastDrink: lastDrink, intervalMinutes: 60, currentMl: currentMl,
                                        targetMl: 2_000, startHour: 8, endHour: endHour, calendar: utc)
}

@Test func beingBehindIsJudgedAtTheTightenedReminder() {
    // Allure : 286 ml à 10 h, 381 ml à 10 h 40.
    let atTen = HydrationPace.expectedFraction(at: at(10), startHour: 8, endHour: 22, calendar: utc)
    #expect(HydrationPace.deficitMl(currentMl: 330, targetMl: 2_000, expectedFraction: atTen) == nil)
    #expect(isBehind(330))
    #expect(!isBehind(400))
}

@Test func nobodyIsBehindBeforeTheDayStartsNorAfterMidnight() {
    #expect(!isBehind(0, lastDrink: at(6)))
    // 23 h 40 + 40 min : c'est demain, le compte repart.
    #expect(!isBehind(0, lastDrink: at(23, 40), endHour: 24))
}

// MARK: - Dernière prise

private func intake(_ date: Date, isAggregate: Bool = false) -> IntakeEvent {
    IntakeEvent(date: date, amountMl: 250, isAggregate: isAggregate)
}

/// L'app s'est arrêtée après avoir écrit la prise de 10 h, avant d'en noter
/// la date : le rappel part quand même d'elle.
@Test func aDrinkOfTheJournalCountsEvenWhenItsDateWasNotStored() {
    let last = ReminderPlanner.lastDrink(stored: at(8), events: [intake(at(8)), intake(at(10))], now: at(10, 5))
    #expect(last == at(10))
    let after = context(now: at(10, 5), lastDrink: last ?? at(8))
    #expect(!ReminderPlanner.isDue(after))
    #expect(ReminderPlanner.upcoming(after, limit: 1) == [at(11)])
}

@Test func theLatestOfTheStoredDateAndTheJournalWins() {
    // Prise supprimée depuis : la date enregistrée reste, comme avant.
    #expect(ReminderPlanner.lastDrink(stored: at(9), events: [intake(at(8))], now: at(10)) == at(9))
    #expect(ReminderPlanner.lastDrink(stored: at(9), events: [], now: at(10)) == at(9))
    #expect(ReminderPlanner.lastDrink(stored: nil, events: [intake(at(8))], now: at(10)) == at(8))
    #expect(ReminderPlanner.lastDrink(stored: nil, events: [], now: at(10)) == nil)
    // L'ordre des prises n'y change rien.
    #expect(ReminderPlanner.lastDrink(stored: at(7), events: [intake(at(9)), intake(at(8))], now: at(10)) == at(9))
}

/// Horloge reculée, ou en avance sur l'autre appareil ; total repris de la v1.
@Test func neitherAFutureDateNorAnOldTotalIsTheLastDrink() {
    let events = [intake(at(8)), intake(at(9), isAggregate: true), intake(at(12))]
    #expect(ReminderPlanner.lastDrink(stored: at(7), events: events, now: at(10)) == at(8))
    #expect(ReminderPlanner.lastDrink(stored: at(11), events: events, now: at(10)) == at(8))
    #expect(ReminderPlanner.lastDrink(stored: at(11), events: [], now: at(10)) == nil)
    #expect(ReminderPlanner.lastDrink(stored: nil, events: [intake(at(10))], now: at(10)) == at(10))
}

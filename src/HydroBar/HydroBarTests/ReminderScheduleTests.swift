//
//  ReminderScheduleTests.swift
//  HydroBarTests
//
//  Quels rappels programmer : les rappels réguliers du planificateur, plus le
//  dernier appel du soir, sans doublon à quelques minutes d'écart.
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

private func ml(_ value: Double) -> String { "\(Int(value)) ml" }

private func input(now: Date, lastDrink: Date, currentMl: Double = 500, targetMl: Double = 2000,
                   interval: Int = 60, lastCall: Bool = true, remindersToday: Bool = true,
                   snoozedUntil: Date? = nil, spacesOut: Bool = true) -> ReminderSchedule.Input {
    ReminderSchedule.Input(
        context: ReminderPlanner.Context(now: now, lastDrink: lastDrink, intervalMinutes: interval,
                                         activeStartHour: 8, activeEndHour: 22,
                                         goalReachedToday: currentMl >= targetMl, behindPace: false,
                                         notBefore: snoozedUntil, calendar: utc, spacesOut: spacesOut),
        day: ReminderContent.Day(currentMl: currentMl, targetMl: targetMl, startHour: 8, endHour: 22),
        lastCallEnabled: lastCall,
        remindersEnabledToday: remindersToday,
        snoozedUntil: snoozedUntil)
}

@Test func plansTheRegularRemindersWithIndexedIdentifiers() {
    let planned = ReminderSchedule.plan(input(now: at(10), lastDrink: at(10), lastCall: false), format: ml)
    #expect(planned.count == ReminderSchedule.maxPlanned)
    #expect(planned.first?.date == at(11))
    #expect(planned.map(\.identifier).prefix(2) == ["HYDRATION_REMINDER_0", "HYDRATION_REMINDER_1"])
}

@Test func addsTheLastCallAnHourBeforeTheEndOfTheDay() throws {
    let planned = ReminderSchedule.plan(input(now: at(15), lastDrink: at(15)), format: ml)
    let lastCall = try #require(planned.first { $0.kind == .lastCall })
    #expect(lastCall.date == at(21))
    #expect(lastCall.identifier == "LAST_CALL")
    #expect(lastCall.playsSound)
}

@Test func dropsRegularRemindersTooCloseToTheLastCall() {
    // Rappels horaires de 16 h à 21 h : celui de 21 h tombe sur le dernier appel.
    let planned = ReminderSchedule.plan(input(now: at(15), lastDrink: at(15), spacesOut: false), format: ml)
    let regular = planned.filter { $0.kind != .lastCall }
    #expect(regular.contains { $0.date == at(20) })
    #expect(!regular.contains { abs($0.date.timeIntervalSince(at(21))) < ReminderSchedule.lastCallSpacing })
}

@Test func noLastCallWhenDisabledOrRemindersOffToday() {
    let disabled = ReminderSchedule.plan(input(now: at(15), lastDrink: at(15), lastCall: false), format: ml)
    let dayOff = ReminderSchedule.plan(input(now: at(15), lastDrink: at(15), remindersToday: false), format: ml)
    #expect(!disabled.contains { $0.kind == .lastCall })
    #expect(!dayOff.contains { $0.kind == .lastCall })
}

@Test func noLastCallBeforeTheEndOfASnooze() {
    let planned = ReminderSchedule.plan(input(now: at(15), lastDrink: at(15), snoozedUntil: at(21, 30)),
                                        format: ml)
    #expect(!planned.contains { $0.kind == .lastCall })
}

@Test func noLastCallOnceTheGoalIsReached() {
    let planned = ReminderSchedule.plan(input(now: at(15), lastDrink: at(15), currentMl: 2000), format: ml)
    #expect(!planned.contains { $0.kind == .lastCall })
}

@Test func bodiesComeFromReminderContent() throws {
    let planned = ReminderSchedule.plan(input(now: at(15), lastDrink: at(15)), format: ml)
    let lastCall = try #require(planned.first { $0.kind == .lastCall })
    #expect(lastCall.body == ReminderContent.lastCallBody(
        day: ReminderContent.Day(currentMl: 500, targetMl: 2000, startHour: 8, endHour: 22), format: ml))
}

@Test func theMacKeepsPlanningSixRemindersByDefault() {
    // Rappels toutes les 30 min de 8 h à 22 h : bien plus de six possibles.
    let planned = ReminderSchedule.plan(input(now: at(8), lastDrink: at(8), interval: 30, lastCall: false), format: ml)
    #expect(planned.count == 6)
}

@Test func theIPhonePlansTheRestOfTheDayAhead() {
    var long = input(now: at(8), lastDrink: at(8), interval: 30, lastCall: false)
    long.maxPlanned = 24
    let planned = ReminderSchedule.plan(long, format: ml)
    #expect(planned.count == 24)
    #expect(planned.first?.date == at(8, 30))
    // Espacés, ils couvrent plus de deux jours sans rouvrir l'app.
    #expect(planned.last.map { $0.date > at(day: 17, 8) } == true)
}

/// iOS ne garde que 64 notifications en attente ; au-delà, il en jette.
@Test(arguments: [5, 15, 30, 120, 480], [true, false])
func theIPhoneStaysFarBelowThePendingLimit(_ interval: Int, _ spacesOut: Bool) {
    var full = input(now: at(9), lastDrink: at(9), interval: interval, spacesOut: spacesOut)
    full.maxPlanned = 24
    full.programs = ReminderPrograms(wake: true, bedtime: true)
    let planned = ReminderSchedule.plan(full, format: ml)
    #expect(planned.count <= 24 + 3)
    #expect(Set(planned.map(\.identifier)).count == planned.count)
}

/// Réveil, coucher et dernier appel ont leur heure à eux : ni l'espacement, ni
/// le retard, ni une prise ancienne, ni une pause finie ne les déplacent.
@Test(arguments: [true, false], [true, false])
func theSpacingNeverMovesTheOneADayReminders(_ spacesOut: Bool, _ behind: Bool) {
    for lastDrink in [at(day: 10, 9), at(day: 14, 20), at(9), at(12)] {
        for snoozeEnd in [nil, at(11)] {
            var evening = input(now: at(12), lastDrink: lastDrink, spacesOut: spacesOut)
            evening.context.behindPace = behind
            evening.context.notBefore = snoozeEnd
            evening.programs = ReminderPrograms(wake: true)
            func date(_ kind: PlannedReminder.Kind, _ input: ReminderSchedule.Input) -> Date? {
                ReminderSchedule.plan(input, format: ml).first { $0.kind == kind }?.date
            }
            #expect(date(.wake, evening) == at(day: 16, 8))
            #expect(date(.lastCall, evening) == at(21))
            evening.programs = ReminderPrograms(wake: true, bedtime: true)
            #expect(date(.bedtime, evening) == at(21, 15))
        }
    }
}

// MARK: - Sans quantité (iPhone)

private func isRegular(_ reminder: PlannedReminder) -> Bool {
    if case .regular = reminder.kind { return true }
    return false
}

@Test func remindersWrittenAheadNeverQuoteAnAmount() {
    // En retard toute la journée, et sur plusieurs jours.
    var phone = input(now: at(9), lastDrink: at(9), currentMl: 0)
    phone.maxPlanned = 24
    phone.programs = ReminderPrograms(wake: true)
    let withAmounts = ReminderSchedule.plan(phone, format: ml)
    phone.showsAmounts = false
    let plain = ReminderSchedule.plan(phone, format: ml)

    #expect(withAmounts.contains { $0.body.contains("ml") })
    #expect(plain.allSatisfy { !$0.body.isEmpty && $0.body.rangeOfCharacter(from: .decimalDigits) == nil })
    // Le lendemain compris, deux rappels qui se suivent ne disent pas la même chose.
    let bodies = plain.filter(isRegular).map(\.body)
    #expect(zip(bodies, bodies.dropFirst()).allSatisfy { $0 != $1 })
    #expect(plain.contains { isRegular($0) && utc.isDate($0.date, inSameDayAs: at(day: 16, 12)) })
    // Mêmes heures, mêmes sons : le retard garde le sien.
    #expect(plain.map(\.date) == withAmounts.map(\.date))
    #expect(plain.map(\.playsSound) == withAmounts.map(\.playsSound))
    #expect(plain.contains { isRegular($0) && $0.playsSound })
    #expect(plain.contains { isRegular($0) && !$0.playsSound })
}

@Test func theMacKeepsItsAmounts() throws {
    let mac = input(now: at(15), lastDrink: at(15), currentMl: 1800)
    #expect(mac.showsAmounts)
    #expect(HydrationManager.remindersShowAmounts)
    let first = try #require(ReminderSchedule.plan(mac, format: ml).first)
    #expect(first.body == ReminderContent.message(at: first.date, now: at(15), day: mac.day, calendar: utc, format: ml).body)
    #expect(first.body.contains("200 ml"))
}

// MARK: - Après un appel

private func afterCallInput(now: Date, lastDrink: Date = at(9), interval: Int = 30) -> ReminderSchedule.Input {
    var after = input(now: now, lastDrink: lastDrink, interval: interval)
    after.context.afterCall = at(10, 1)
    return after
}

@Test func theReminderAfterACallKeepsRegularOnesAway() throws {
    // Appel fini à 10 h ; rappels prévus à 10 h 15 et 11 h 15.
    let planned = ReminderSchedule.plan(afterCallInput(now: at(10)), format: ml)
    let after = try #require(planned.first { $0.kind == .afterCall })
    #expect(after.date == at(10, 1))
    #expect(after.identifier == "AFTER_CALL")
    #expect(after.playsSound)
    #expect(after.body == ReminderContent.afterCallBody)
    #expect(planned.filter { $0.kind != .afterCall }.map(\.date).min() == at(11, 15))
    // Une fois parti, un recalcul ne le renvoie pas et ne ramène pas 10 h 15.
    let later = ReminderSchedule.plan(afterCallInput(now: at(10, 5)), format: ml)
    #expect(!later.contains { $0.kind == .afterCall })
    #expect(later.map(\.date).min() == at(11, 15))
}

@Test func aDrinkOrASnoozeCancelsTheReminderAfterACall() {
    // Bu avant la minute de battement : le rappel d'après appel n'a plus d'objet.
    let drank = ReminderSchedule.plan(afterCallInput(now: at(10).addingTimeInterval(30), lastDrink: at(10).addingTimeInterval(20),
                                                     interval: 15), format: ml)
    #expect(!drank.contains { $0.kind == .afterCall })
    #expect(drank.map(\.date).min() == at(10, 15).addingTimeInterval(20))
    var snoozed = afterCallInput(now: at(10).addingTimeInterval(30))
    snoozed.context.notBefore = at(11)
    #expect(!ReminderSchedule.plan(snoozed, format: ml).contains { $0.kind == .afterCall })
}

// MARK: - Journal indisponible

@Test func remindersTurnedOffAreRemovedEvenWithoutAJournal() {
    #expect(ReminderSchedule.step(allowed: false, journalAvailable: false, snoozedUntil: nil) == .clear)
    #expect(ReminderSchedule.step(allowed: false, journalAvailable: true, snoozedUntil: nil) == .clear)
    #expect(ReminderSchedule.step(allowed: false, journalAvailable: false, snoozedUntil: at(15)) == .clear)
}

@Test func withoutAJournalPlannedRemindersStayExceptDuringASnooze() {
    #expect(ReminderSchedule.step(allowed: true, journalAvailable: false, snoozedUntil: nil) == .keepPlanned(from: nil))
    #expect(ReminderSchedule.step(allowed: true, journalAvailable: false, snoozedUntil: at(15)) == .keepPlanned(from: at(15)))
    #expect(ReminderSchedule.step(allowed: true, journalAvailable: true, snoozedUntil: at(15)) == .plan)
}

@Test func aSnoozeOnlyDropsWhatIsDueBeforeItEnds() {
    let due: [String: Date?] = ["avant": at(14), "pile": at(15), "après": at(15, 1), "sans date": nil]
    // Sans date connue (programmé par une version précédente) : le silence demandé l'emporte.
    #expect(ReminderSchedule.identifiers(dueBefore: at(15), in: due) == ["avant", "sans date"])
}

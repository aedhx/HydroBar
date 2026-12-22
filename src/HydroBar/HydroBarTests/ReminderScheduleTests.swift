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
                   snoozedUntil: Date? = nil) -> ReminderSchedule.Input {
    ReminderSchedule.Input(
        context: ReminderPlanner.Context(now: now, lastDrink: lastDrink, intervalMinutes: interval,
                                         activeStartHour: 8, activeEndHour: 22,
                                         goalReachedToday: currentMl >= targetMl, behindPace: false,
                                         notBefore: snoozedUntil, calendar: utc),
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
    let planned = ReminderSchedule.plan(input(now: at(15), lastDrink: at(15)), format: ml)
    let regular = planned.filter { $0.kind != .lastCall }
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

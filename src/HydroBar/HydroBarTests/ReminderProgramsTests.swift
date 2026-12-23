//
//  ReminderProgramsTests.swift
//  HydroBarTests
//
//  Programmes « Au réveil » et « Avant de dormir » (spec Santé § 5.1, 5.2)
//  dans le planificateur et le plan des rappels.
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

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.programs.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

private func context(now: Date, goalReached: Bool = false, notBefore: Date? = nil,
                     rules: ((Date) -> DayRules)? = nil) -> ReminderPlanner.Context {
    ReminderPlanner.Context(now: now, lastDrink: now, intervalMinutes: 60, activeStartHour: 8, activeEndHour: 22,
                            goalReachedToday: goalReached, behindPace: false, notBefore: notBefore,
                            calendar: paris, dayRules: rules)
}

private func input(now: Date, programs: ReminderPrograms, spacesOut: Bool = true) -> ReminderSchedule.Input {
    var context = context(now: now)
    context.spacesOut = spacesOut
    return ReminderSchedule.Input(context: context,
                           day: ReminderContent.Day(currentMl: 500, targetMl: 2_000, startHour: 8, endHour: 22),
                           lastCallEnabled: true, remindersEnabledToday: true, snoozedUntil: nil,
                           maxPlanned: 24, programs: programs)
}

private let format: (Double) -> String = { "\(Int($0)) ml" }

private func isRegular(_ reminder: PlannedReminder) -> Bool {
    if case .regular = reminder.kind { return true }
    return false
}

@Test func programWakeFallsAtTheStartOfActiveHours() {
    #expect(ReminderPlanner.wakeDate(context(now: at(6)), firstIntakeToday: nil) == at(8))
    // Après 8 h : le réveil de demain.
    #expect(ReminderPlanner.wakeDate(context(now: at(9)), firstIntakeToday: nil) == at(8, day: 15))
}

@Test func programWakeIsSkippedAfterAnEarlyDrink() {
    #expect(ReminderPlanner.wakeDate(context(now: at(7)), firstIntakeToday: at(6, 30)) == at(8, day: 15))
}

@Test func programWakeSkipsDaysWithoutReminders() {
    // Le 15 est un jour off sans rappels : on passe au 16.
    let rules: (Date) -> DayRules = { date in
        let off = paris.component(.day, from: date) == 15
        return DayRules(kind: off ? .off : .work, startHour: 8, endHour: 22, intervalMinutes: 60, remindersEnabled: !off)
    }
    #expect(ReminderPlanner.wakeDate(context(now: at(9), rules: rules), firstIntakeToday: nil) == at(8, day: 16))
}

@Test func programWakeWaitsForTheSnooze() {
    // En pause jusqu'à 8 h 30 : le réveil de 8 h est sauté, pas décalé.
    #expect(ReminderPlanner.wakeDate(context(now: at(7), notBefore: at(8, 30)), firstIntakeToday: nil) == at(8, day: 15))
}

@Test func programBedtimeComesLeadMinutesBeforeTheEnd() {
    #expect(ReminderPlanner.bedtimeDate(context(now: at(12)), lead: 45 * 60) == at(21, 15))
    #expect(ReminderPlanner.bedtimeDate(context(now: at(21, 30)), lead: 45 * 60) == nil)
    #expect(ReminderPrograms(bedtime: true, bedtimeLeadMinutes: 30).lead == 30 * 60)
    // Une valeur hors des choix (30, 45, 60) revient à 45 min.
    #expect(ReminderPrograms(bedtime: true, bedtimeLeadMinutes: 50).lead == 45 * 60)
}

@Test func programBedtimeNotWhenTheGoalIsReached() {
    #expect(ReminderPlanner.bedtimeDate(context(now: at(12), goalReached: true), lead: 45 * 60) == nil)
}

@Test func programBedtimeReplacesTheLastRemindersAndTheLastCall() {
    let plan = ReminderSchedule.plan(input(now: at(12), programs: ReminderPrograms(bedtime: true), spacesOut: false), format: format)
    let bedtime = plan.first { $0.kind == .bedtime }
    #expect(bedtime?.date == at(21, 15))
    #expect(bedtime?.identifier == "HYDRATION_REMINDER_BEDTIME")
    #expect(bedtime?.playsSound == true)
    #expect(!plan.contains { $0.kind == .lastCall })
    // Rappels d'aujourd'hui toutes les heures depuis midi ; celui de 21 h tombe dans l'heure avant 21 h 15.
    let today = plan.filter { isRegular($0) && paris.isDate($0.date, inSameDayAs: at(12)) }.map(\.date)
    #expect(today == (13...20).map { at($0) })
}

@Test func programWakeJoinsThePlanWithoutDoubling() {
    let off = ReminderSchedule.plan(input(now: at(12), programs: ReminderPrograms()), format: format)
    #expect(off.contains { $0.kind == .lastCall && $0.date == at(21) })
    #expect(!off.contains { $0.kind == .wake || $0.kind == .bedtime })
    #expect(off.contains { isRegular($0) && $0.date == at(8, day: 15) })
    let wake = ReminderSchedule.plan(input(now: at(12), programs: ReminderPrograms(wake: true)), format: format)
    #expect(wake.first { $0.kind == .wake }?.date == at(8, day: 15))
    #expect(wake.first { $0.kind == .wake }?.identifier == "HYDRATION_REMINDER_WAKE")
    // Le rappel ordinaire de 8 h le 15 laisse la place au réveil.
    #expect(!wake.contains { isRegular($0) && $0.date == at(8, day: 15) })
}

@Test func programSettingsLoadWithDefaults() {
    let defaults = freshDefaults()
    #expect(ReminderPrograms.load(from: defaults) == ReminderPrograms())
    #expect(ReminderPrograms().bedtimeLeadMinutes == 45)
    defaults.set(true, forKey: "programWake")
    defaults.set(true, forKey: "programBedtime")
    defaults.set(60, forKey: "programBedtimeLeadMinutes")
    #expect(ReminderPrograms.load(from: defaults) == ReminderPrograms(wake: true, bedtime: true, bedtimeLeadMinutes: 60))
}

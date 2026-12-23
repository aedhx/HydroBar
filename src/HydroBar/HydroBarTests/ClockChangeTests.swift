//
//  ClockChangeTests.swift
//  HydroBarTests
//
//  Changement d'heure, jour sans minuit, voyage : les heures restent celles
//  de l'horloge.
//

import Foundation
import Testing
import UserNotifications
@testable import HydroBar

@Suite struct ClockChangeTests {
    private func calendar(_ zone: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        return calendar
    }

    private func date(_ calendar: Calendar, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2027, month: month, day: day, hour: hour, minute: minute))!
    }

    private func makeContext(now: Date, _ calendar: Calendar, start: Int = 8, end: Int = 22,
                             goalReached: Bool = false) -> ReminderPlanner.Context {
        ReminderPlanner.Context(now: now, lastDrink: now, intervalMinutes: 60, activeStartHour: start, activeEndHour: end,
                                goalReachedToday: goalReached, behindPace: false, notBefore: nil, calendar: calendar)
    }

    /// Paris : 28 mars 2027 (23 h dans la journée) et 31 octobre 2027 (25 h).
    @Test(arguments: [(3, 28), (10, 31)])
    func activeHoursFollowTheClock(_ month: Int, _ day: Int) throws {
        let paris = calendar("Europe/Paris")
        let early = date(paris, month, day, 4)
        let context = makeContext(now: early, paris)
        #expect(ReminderPlanner.upcoming(context, limit: 1) == [date(paris, month, day, 8)])
        #expect(ReminderPlanner.wakeDate(context, firstIntakeToday: nil) == date(paris, month, day, 8))
        #expect(ReminderPlanner.bedtimeDate(context, lead: 3600) == date(paris, month, day, 21))
        let content = ReminderContent.Day(currentMl: 0, targetMl: 2000, startHour: 8, endHour: 22)
        let last = try #require(ReminderContent.lastCallDate(now: early, day: content, calendar: paris))
        #expect(last == date(paris, month, day, 22).addingTimeInterval(-ReminderContent.lastCallLead))
    }

    /// La fin de plage aussi : 22 h 30 est hors plage, rien avant demain 8 h.
    @Test(arguments: [(3, 28), (10, 31)])
    func nothingAfterTheEndOfTheDay(_ month: Int, _ day: Int) throws {
        let paris = calendar("Europe/Paris")
        let late = date(paris, month, day, 21, 30)
        let tomorrow = try #require(paris.date(byAdding: .day, value: 1, to: date(paris, month, day, 8)))
        #expect(ReminderPlanner.upcoming(makeContext(now: late, paris), limit: 1) == [tomorrow])
    }

    /// 2 h n'existe pas le 28 mars : la plage commence à 3 h, une seule fois.
    @Test func aStartHourThatDoesNotExistMovesForward() {
        let paris = calendar("Europe/Paris")
        let now = date(paris, 3, 28, 0, 30)
        let planned = ReminderPlanner.upcoming(makeContext(now: now, paris, start: 2), limit: 3)
        #expect(planned == [date(paris, 3, 28, 3), date(paris, 3, 28, 4, 30), date(paris, 3, 28, 6, 30)])
    }

    /// Une nuit de 23 ou 25 h ne décale pas le lendemain : 8 h, puis 9 h 30.
    @Test(arguments: [(3, 28), (10, 31)])
    func theCountStartsAgainAfterTheNightOfTheChange(_ month: Int, _ day: Int) {
        let paris = calendar("Europe/Paris")
        var context = makeContext(now: date(paris, month, day - 1, 21, 30), paris)
        context.lastDrink = date(paris, month, day - 1, 18)
        let morning = [date(paris, month, day, 8), date(paris, month, day, 9, 30), date(paris, month, day, 11, 30)]
        #expect(ReminderPlanner.upcoming(context, limit: 3) == morning)
        context.now = date(paris, month, day, 0, 30)
        #expect(ReminderPlanner.upcoming(context, limit: 3) == morning)
    }

    /// Une attente est une durée : 1 h après 1 h 30, il est 3 h 30.
    @Test func aGapAcrossTheChangeKeepsItsLength() {
        let paris = calendar("Europe/Paris")
        let context = makeContext(now: date(paris, 3, 28, 1, 30), paris, start: 0, end: 24)
        #expect(ReminderPlanner.upcoming(context, limit: 2) == [date(paris, 3, 28, 3, 30), date(paris, 3, 28, 5)])
    }

    /// Le Caire : le 30 avril 2027 commence à 1 h.
    @Test func aChallengeSurvivesADayWithoutMidnight() {
        let cairo = calendar("Africa/Cairo")
        let start = cairo.startOfDay(for: date(cairo, 4, 30, 12))
        #expect(cairo.component(.hour, from: start) == 1)
        #expect(Challenge.phase(start: start, now: date(cairo, 5, 1, 0, 30), calendar: cairo) == .running(dayIndex: 1))
        let glass = IntakeEvent(date: date(cairo, 5, 1, 9), amountMl: 2000)
        let states = Challenge.evaluate(.regularDays, log: IntakeLog(events: [glass]), start: start, now: date(cairo, 5, 1, 12),
                                        activeHours: { _ in Challenge.Day(startHour: 8, endHour: 22, goalMl: 2000) },
                                        calendar: cairo)
        #expect(Array(states.prefix(3)) == [.missed, .done, .future])
    }

    /// La veille d'un jour sans minuit, « 24 h » est son début, pas 1 h ; et le
    /// jour sans minuit finit à minuit, pas à 1 h le surlendemain.
    @Test func midnightStaysMidnightAroundADayWithoutOne() throws {
        let cairo = calendar("Africa/Cairo")
        let skipped = cairo.startOfDay(for: date(cairo, 4, 30, 12))
        #expect(ActiveWindow.wallClock(hour: 24, on: skipped, calendar: cairo) == date(cairo, 5, 1, 0))
        let late = date(cairo, 4, 30, 23, 30)
        let planned = ReminderPlanner.upcoming(makeContext(now: late, cairo, start: 0, end: 24), limit: 1)
        #expect(planned == [date(cairo, 5, 1, 0, 30)])
        let reached = makeContext(now: date(cairo, 4, 30, 12), cairo, start: 0, end: 24, goalReached: true)
        #expect(ReminderPlanner.upcoming(reached, limit: 1) == [date(cairo, 5, 1, 0)])
    }

    @Test func daysAreCountedWithoutMidnight() {
        let cairo = calendar("Africa/Cairo")
        let skipped = cairo.startOfDay(for: date(cairo, 4, 30, 12))
        #expect(DayMath.day(1, after: skipped, calendar: cairo) == date(cairo, 5, 1, 0))
        #expect(DayMath.day(-1, after: date(cairo, 5, 1, 23), calendar: cairo) == skipped)
        #expect(DayMath.days(from: skipped, to: date(cairo, 5, 7, 0), calendar: cairo) == 7)
    }

    @Test func triggersCarryTheClockTime() throws {
        let paris = calendar("Europe/Paris")
        let now = date(paris, 5, 10, 8)
        let trigger = ReminderTrigger.make(at: date(paris, 5, 10, 10, 30), now: now, calendar: paris)
        let components = try #require(trigger as? UNCalendarNotificationTrigger).dateComponents
        #expect(components.hour == 10 && components.minute == 30 && components.day == 10)
        // Sans fuseau : après un vol, 10 h 30 reste 10 h 30.
        #expect(components.timeZone == nil)
        #expect(!trigger.repeats)
        #expect(ReminderTrigger.make(at: now.addingTimeInterval(1), now: now, calendar: paris) is UNTimeIntervalNotificationTrigger)
    }

    /// Un rappel posé à la fin d'une pause, à une fraction de seconde : nommé à
    /// la seconde suivante, jamais avant la pause (il serait retiré).
    @Test func aFractionOfASecondIsRoundedUp() throws {
        let paris = calendar("Europe/Paris")
        let now = date(paris, 5, 10, 8)
        let due = date(paris, 5, 10, 10, 59).addingTimeInterval(59.4)
        let trigger = ReminderTrigger.make(at: due, now: now, calendar: paris)
        let components = try #require(trigger as? UNCalendarNotificationTrigger).dateComponents
        #expect(components.hour == 11 && components.minute == 0 && components.second == 0)
        let named = try #require(paris.date(from: components))
        #expect(ReminderSchedule.identifiers(dueBefore: due, in: ["a": named]).isEmpty)
    }

    /// Le 31 octobre, 2 h 30 sonne deux fois à l'horloge : la seconde n'a pas
    /// de nom, seule une durée la désigne.
    @Test func theRepeatedHourKeepsItsSecondPassage() throws {
        let paris = calendar("Europe/Paris")
        let now = date(paris, 10, 31, 1)
        let first = date(paris, 10, 31, 2, 30)
        #expect(ReminderTrigger.make(at: first, now: now, calendar: paris) is UNCalendarNotificationTrigger)
        let second = first.addingTimeInterval(3600)
        #expect(paris.component(.hour, from: second) == 2)
        let trigger = ReminderTrigger.make(at: second, now: now, calendar: paris)
        #expect((trigger as? UNTimeIntervalNotificationTrigger)?.timeInterval == second.timeIntervalSince(now))
    }

    /// Ce que le système relit : une autre heure, ou aucune, et la durée reprend.
    @Test func aTriggerTheSystemReadsDifferentlyFallsBackToADuration() {
        let now = Date()
        let due = now.addingTimeInterval(7200)
        let past = UNCalendarNotificationTrigger(dateMatching: DateComponents(year: 2000, month: 1, day: 1), repeats: false)
        let shifted = UNCalendarNotificationTrigger(dateMatching: utcComponents(due.addingTimeInterval(3600)), repeats: false)
        for wrong in [past, shifted] {
            let kept = ReminderTrigger.confirmed(wrong, at: due, now: now)
            #expect((kept as? UNTimeIntervalNotificationTrigger)?.timeInterval == 7200)
        }
        let exact = UNCalendarNotificationTrigger(dateMatching: utcComponents(due), repeats: false)
        #expect(ReminderTrigger.confirmed(exact, at: due, now: now) === exact)
    }

    /// Après un vol, l'heure prévue d'un rappel est celle où il sonnera, pas
    /// celle notée à la programmation.
    @Test func theDueDateFollowsTheTrigger() {
        let due = Date(timeIntervalSince1970: (Date().timeIntervalSince1970 + 7200).rounded())
        let moved = due.addingTimeInterval(-3600)
        let calendarTrigger = UNCalendarNotificationTrigger(dateMatching: utcComponents(moved), repeats: false)
        #expect(ReminderTrigger.dueDate(of: calendarTrigger, plannedAt: due.timeIntervalSince1970) == moved)
        let interval = UNTimeIntervalNotificationTrigger(timeInterval: 60, repeats: false)
        #expect(ReminderTrigger.dueDate(of: interval, plannedAt: due.timeIntervalSince1970) == due)
        #expect(ReminderTrigger.dueDate(of: interval, plannedAt: nil) == nil)
    }

    private func utcComponents(_ date: Date) -> DateComponents {
        let utc = calendar("UTC")
        var components = utc.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        // Sans calendrier, le système lirait l'année dans celui du Mac.
        components.calendar = utc
        components.timeZone = utc.timeZone
        return components
    }
}

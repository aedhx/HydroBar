//
//  WeeklySummaryTests.swift
//  HydroBarTests
//
//  Le bilan de la semaine : quand il se tait, ce qu'il peut affirmer, et les
//  voyages.
//

import Foundation
import Testing
import UserNotifications
@testable import HydroBar

private func calendar(_ zone: String) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: zone)!
    calendar.firstWeekday = 2
    return calendar
}

private let paris = calendar("Europe/Paris")

/// Septembre 2026 : le 20 est un dimanche.
private func at(_ day: Int, _ hour: Int, _ minute: Int = 0, _ zone: Calendar = paris) -> Date {
    zone.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute))!
}

@Suite struct WeeklySummaryBodyTests {
    private let drunk = [HistoryEntry(date: at(16, 0), amountMl: 2100, targetMl: 2000)]
    private let free = WeeklySummary.Quiet(snoozedUntil: nil, remindersEnabled: true, pauses: [], leave: nil)

    private func body(now: Date, history: [HistoryEntry]? = nil, todayMl: Double = 0,
                      quiet: WeeklySummary.Quiet? = nil) -> WeeklySummary.Body? {
        WeeklySummary.scheduledBody(on: at(20, 21),
                           today: HydrationStats.Today(date: now, amountMl: todayMl, targetMl: 2000),
                           history: history ?? drunk, quiet: quiet ?? free, calendar: paris)
    }

    private func sent(todayMl: Double, history: [HistoryEntry]? = nil,
                      quiet: WeeklySummary.Quiet? = nil) -> WeeklySummary.Body? {
        WeeklySummary.sentBody(today: HydrationStats.Today(date: at(20, 21), amountMl: todayMl, targetMl: 2000),
                               history: history ?? drunk, quiet: quiet ?? free, calendar: paris)
    }

    /// Écrit d'avance, il sonnera après des prises que l'app n'a pas vues.
    @Test(arguments: [16, 20])
    func aScheduledSummaryStatesNoFigures(_ day: Int) {
        #expect(body(now: at(day, 10), todayMl: 700) == .neutral)
    }

    @Test func aSentSummaryStatesTheFigures() {
        #expect(sent(todayMl: 700) == .figures(goalDays: 1, averageMl: 400))
    }

    @Test func noGoalDayIsNotMentioned() {
        #expect(sent(todayMl: 700, history: []) == .figures(goalDays: nil, averageMl: 100))
    }

    /// Les silences valent aussi pour le Mac, qui envoie le jour même.
    @Test func aSilentDaySendsNothing() {
        var quiet = free
        quiet.remindersEnabled = false
        #expect(sent(todayMl: 700, quiet: quiet) == nil)
        #expect(sent(todayMl: 0, history: []) == nil)
    }

    @Test func aWeekWithoutDrinksSendsNothing() {
        #expect(body(now: at(16, 10), history: []) == nil)
        let older = [HistoryEntry(date: at(13, 0), amountMl: 2000, targetMl: 2000)]
        #expect(body(now: at(16, 10), history: older) == nil)
        #expect(body(now: at(20, 10), history: older) == nil)
    }

    @Test(arguments: [false, true])
    func aSnoozeOverItsHourSilencesIt(_ onTheDay: Bool) {
        var quiet = free
        quiet.snoozedUntil = at(21, 8)
        let now = onTheDay ? at(20, 10) : at(16, 10)
        #expect(body(now: now, todayMl: 500, quiet: quiet) == nil)
        quiet.snoozedUntil = at(20, 20)
        #expect(body(now: now, todayMl: 500, quiet: quiet) != nil)
    }

    @Test func aDayWithoutRemindersSilencesIt() {
        var quiet = free
        quiet.remindersEnabled = false
        #expect(body(now: at(16, 10), quiet: quiet) == nil)
    }

    @Test func aStreakPauseSilencesIt() {
        var quiet = free
        quiet.pauses = [StreakPause(id: UUID(), startDay: "2026-09-19", endDay: "2026-09-20", reason: .sick)]
        #expect(body(now: at(16, 10), quiet: quiet) == nil)
        quiet.pauses = [StreakPause(id: UUID(), startDay: "2026-09-14", endDay: "2026-09-19", reason: .sick)]
        #expect(body(now: at(16, 10), quiet: quiet) != nil)
    }

    @Test func leaveSilencesIt() {
        var quiet = free
        quiet.leave = "2026-09-20"..."2026-09-27"
        #expect(body(now: at(16, 10), quiet: quiet) == nil)
    }
}

@Suite struct WeeklySummaryTravelTests {
    private let newYork = calendar("America/New_York")
    /// Programmé à Paris pour dimanche 21 h.
    private let mark = WeeklySummary.Mark(date: at(20, 21), calendar: paris)

    private func next(_ now: Date) -> Date? {
        HydrationStats.unsentWeeklySummary(now: now, calendar: newYork, lastPlanned: mark,
                                           lastSentKey: "", hour: { _ in 21 })
    }

    /// Parti avant qu'il sonne : 15 h 30 à New York, il reste à venir.
    @Test func aFlightWestDoesNotLoseIt() {
        #expect(next(at(20, 15, 30, newYork)) == at(20, 21, 0, newYork))
    }

    /// Parti après qu'il a sonné : on atterrit après 21 h à New York.
    @Test func aFlightWestDoesNotSendItTwice() {
        #expect(next(at(20, 23, 30, newYork)) == at(27, 21, 0, newYork))
    }
}

@Suite struct WeeklySummaryNotificationTests {
    /// Il peut tomber à la minute du dernier rappel : un seul des deux sonne.
    @Test func itIsSilent() {
        let content = HydrationManager.weeklySummaryNotification(.neutral, streak: 0, dueAt: at(20, 21),
                                                                 format: { "\($0)" })
        #expect(content.sound == nil)
        #expect(!content.body.isEmpty)
    }

    @Test func aSnoozeCanRemoveItWhileTheJournalIsUnreadable() {
        #expect(HydrationManager.snoozableIdentifiers.contains(HydrationManager.weeklySummaryID))
    }
}

@Suite struct SubSecondReminderTests {
    /// Le minuteur ne doit pas reprogrammer avant que le rappel ait sonné.
    @Test func aPauseEndsOnAWholeSecond() {
        let now = at(16, 9, 59).addingTimeInterval(59.4)
        let end = SnoozeOption.oneHour.endDate(from: now, activeStartHour: 8, activeEndHour: 22, calendar: paris)
        #expect(end == at(16, 11))
    }

    @Test func theNextReminderIsTheSecondItRings() {
        let planned = PlannedReminder(kind: .regular(index: 0), date: at(16, 10, 59).addingTimeInterval(59.4),
                                      body: "", playsSound: false)
        #expect(ReminderSchedule.nextRing(of: [planned]) == at(16, 11))
    }
}

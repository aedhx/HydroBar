//
//  ReviewPromptTests.swift
//  HydroBarTests
//
//  La demande d'avis App Store : quand l'app a le droit de la proposer
//  (spec 2026-12-17 § 2).
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct ReviewPromptTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        return calendar
    }()
    /// 2030-06-20 15:00, heure de Paris.
    private var now: Date {
        calendar.date(from: DateComponents(year: 2030, month: 6, day: 20, hour: 15))!
    }

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: -offset, to: now)!
    }

    /// Un journal où les jours `reached` (en jours avant `now`) atteignent un
    /// objectif de 2 L, et les jours `missed` en restent à 1 L.
    private func log(reached: [Int], missed: [Int] = []) -> IntakeLog {
        var log = IntakeLog()
        for offset in reached + missed {
            log.setGoal(2_000, on: day(offset), calendar: calendar, setAt: day(offset))
            log.add(IntakeEvent(date: day(offset), amountMl: reached.contains(offset) ? 2_000 : 1_000))
        }
        return log
    }

    private func decision(_ log: IntakeLog, version: String = "2.1", last: ReviewPrompt.Record? = nil)
        -> ReviewPrompt.Decision {
        ReviewPrompt.decision(log: log, now: now, version: version, last: last, calendar: calendar)
    }

    @Test func asksAfterFiveGoalDaysOverAWeek() {
        #expect(decision(log(reached: [0, 2, 4, 6, 8])) == .ask)
    }

    @Test func fourGoalDaysAreNotEnough() {
        #expect(decision(log(reached: [0, 2, 4, 8], missed: [1, 3])) == .tooFewGoalDays(4))
    }

    @Test func aDayWithoutRecordedGoalDoesNotCount() {
        var journal = log(reached: [0, 2, 4, 8])
        journal.add(IntakeEvent(date: day(6), amountMl: 5_000))
        #expect(ReviewPrompt.goalDays(in: journal, calendar: calendar) == 4)
    }

    @Test func aZeroGoalDoesNotCount() {
        var journal = log(reached: [0, 2, 4, 8])
        journal.setGoal(0, on: day(6), calendar: calendar, setAt: day(6))
        journal.add(IntakeEvent(date: day(6), amountMl: 100))
        #expect(ReviewPrompt.goalDays(in: journal, calendar: calendar) == 4)
    }

    @Test func goalDaysCountTheHydratedShare() {
        var journal = IntakeLog()
        journal.setGoal(2_000, on: now, calendar: calendar, setAt: now)
        journal.add(IntakeEvent(date: now, amountMl: 2_000, drinkID: "coffee", factor: 0.8))
        #expect(ReviewPrompt.goalDays(in: journal, calendar: calendar) == 0)
    }

    /// Le Caire saute minuit le 30 avril 2027 : ce jour commence à 1 h, et la
    /// semaine qui le suit fait bien sept jours.
    @Test func aDayWithoutMidnightStillCountsInTheWeek() {
        var cairo = Calendar(identifier: .gregorian)
        cairo.timeZone = TimeZone(identifier: "Africa/Cairo")!
        func noon(_ month: Int, _ day: Int) -> Date {
            cairo.date(from: DateComponents(year: 2027, month: month, day: day, hour: 12))!
        }
        var journal = IntakeLog()
        for date in [noon(4, 30), noon(5, 1), noon(5, 2), noon(5, 3), noon(5, 4)] {
            journal.setGoal(2_000, on: date, calendar: cairo, setAt: date)
            journal.add(IntakeEvent(date: date, amountMl: 2_000))
        }
        #expect(ReviewPrompt.decision(log: journal, now: noon(5, 7), version: "2.1", last: nil, calendar: cairo) == .ask)
    }

    @Test func waitsSevenDaysAfterTheFirstDrink() {
        #expect(decision(log(reached: [0, 1, 2, 3, 6])) == .tooNew)
        #expect(decision(log(reached: [0, 1, 2, 3, 7])) == .ask)
    }

    @Test func asksOncePerVersion() {
        let last = ReviewPrompt.Record(date: day(200), version: "2.1")
        #expect(decision(log(reached: [0, 2, 4, 6, 8]), last: last) == .alreadyAskedThisVersion)
        #expect(decision(log(reached: [0, 2, 4, 6, 8]), version: "2.2", last: last) == .ask)
    }

    @Test func waits120DaysBetweenTwoAsks() {
        let journal = log(reached: [0, 2, 4, 6, 8])
        #expect(decision(journal, version: "2.2", last: .init(date: day(119), version: "2.1")) == .tooSoon)
        #expect(decision(journal, version: "2.2", last: .init(date: day(120), version: "2.1")) == .ask)
    }

    @Test func recordRoundTripsThroughDefaults() {
        let name = "ReviewPromptTests-\(UUID())"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(ReviewPrompt.lastRecord(in: defaults) == nil)
        let record = ReviewPrompt.Record(date: now, version: "2.1")
        ReviewPrompt.save(record, in: defaults)
        #expect(ReviewPrompt.lastRecord(in: defaults) == record)
    }

    @Test func theRecordStaysOnTheDevice() {
        #expect(SyncedSettings.registry[ReviewPrompt.storageKey] == nil)
    }
}

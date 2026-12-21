//
//  StreakPauseTests.swift
//  HydroBarTests
//

import Foundation
import Testing
@testable import HydroBar

struct StreakPauseTests {
    let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    var now: Date { utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 12)) ?? .distantPast }

    /// Clé du jour `ago` jours avant aujourd'hui (négatif : dans le futur).
    func key(_ ago: Int) -> String {
        IntakeLog.dayKey(for: utc.date(byAdding: .day, value: -ago, to: now) ?? now, calendar: utc)
    }

    func declare(_ start: StreakPauses.Start, days: Int, existing: [StreakPause] = [], id: UUID = UUID())
        -> Result<[StreakPause], StreakPauses.Failure> {
        StreakPauses.declare(reason: .sick, start: start, days: days, existing: existing,
                             today: now, calendar: utc, id: id)
    }

    @Test func declareFromToday() {
        let id = UUID()
        #expect(declare(.today, days: 3, id: id)
                == .success([StreakPause(id: id, startDay: key(0), endDay: key(-2), reason: .sick)]))
    }

    @Test func declareFromYesterday() {
        let id = UUID()
        #expect(declare(.yesterday, days: 1, id: id)
                == .success([StreakPause(id: id, startDay: key(1), endDay: key(1), reason: .sick)]))
    }

    @Test(arguments: [0, 91]) func lengthOutOfBounds(days: Int) {
        #expect(declare(.today, days: days) == .failure(.invalidLength))
    }

    @Test func ninetyDaysAllowed() throws {
        let pauses = try declare(.today, days: 90).get()
        #expect(pauses.first?.endDay == key(-89))
    }

    @Test func overlapRefused() {
        let existing = [StreakPause(id: UUID(), startDay: key(1), endDay: key(0), reason: .rest)]
        #expect(declare(.today, days: 2, existing: existing) == .failure(.overlaps))
    }

    @Test func coversIsInclusive() {
        let pause = StreakPause(id: UUID(), startDay: key(2), endDay: key(1), reason: .travel)
        #expect(pause.covers(key(2)) && pause.covers(key(1)))
        #expect(!pause.covers(key(3)) && !pause.covers(key(0)))
    }

    @Test func activeFindsTodaysPause() {
        let pause = StreakPause(id: UUID(), startDay: key(1), endDay: key(-1), reason: .rest)
        #expect(StreakPauses.active(in: [pause], today: now, calendar: utc) == pause)
        #expect(StreakPauses.active(in: [], today: now, calendar: utc) == nil)
    }

    @Test func resumeEndsYesterday() {
        let id = UUID()
        let pause = StreakPause(id: id, startDay: key(3), endDay: key(-3), reason: .rest)
        #expect(StreakPauses.resume([pause], today: now, calendar: utc)
                == [StreakPause(id: id, startDay: key(3), endDay: key(1), reason: .rest)])
    }

    @Test func resumeOnStartDayRemoves() {
        let pause = StreakPause(id: UUID(), startDay: key(0), endDay: key(-3), reason: .rest)
        #expect(StreakPauses.resume([pause], today: now, calendar: utc).isEmpty)
    }

    @Test func resumeLeavesPastPauses() {
        let past = StreakPause(id: UUID(), startDay: key(10), endDay: key(8), reason: .sick)
        #expect(StreakPauses.resume([past], today: now, calendar: utc) == [past])
    }

    @Test func dateFromDayKey() {
        let date = StreakPauses.date(fromDayKey: "2026-09-20", calendar: utc)
        #expect(date.map { IntakeLog.dayKey(for: $0, calendar: utc) } == "2026-09-20")
        #expect(StreakPauses.date(fromDayKey: "nope", calendar: utc) == nil)
    }

    @Test func storeRoundTrip() {
        let defaults = UserDefaults(suiteName: "StreakPauseTests-\(UUID())") ?? .standard
        let store = StreakPauseStore(defaults: defaults)
        #expect(store.load().isEmpty)
        let pause = StreakPause(id: UUID(), startDay: key(1), endDay: key(0), reason: .travel)
        store.save([pause])
        #expect(StreakPauseStore(defaults: defaults).load() == [pause])
    }

    // MARK: - Congés archivés

    @Test func archivingKeepsElapsedPartOnly() {
        let id = UUID()
        let result = StreakPauses.archivingLeave(start: key(3), end: key(-4), existing: [],
                                                 today: now, calendar: utc, id: id)
        #expect(result == [StreakPause(id: id, startDay: key(3), endDay: key(1), reason: .rest)])
    }

    @Test func archivingFullyPastLeaveWhole() {
        let id = UUID()
        let result = StreakPauses.archivingLeave(start: key(10), end: key(6), existing: [],
                                                 today: now, calendar: utc, id: id)
        #expect(result == [StreakPause(id: id, startDay: key(10), endDay: key(6), reason: .rest)])
    }

    @Test func archivingFutureOnlyLeaveChangesNothing() {
        #expect(StreakPauses.archivingLeave(start: key(0), end: key(-3), existing: [],
                                            today: now, calendar: utc).isEmpty)
        #expect(StreakPauses.archivingLeave(start: key(-2), end: key(-5), existing: [],
                                            today: now, calendar: utc).isEmpty)
    }

    @Test func archivingIsIdempotent() {
        let once = StreakPauses.archivingLeave(start: key(3), end: key(-4), existing: [],
                                               today: now, calendar: utc)
        let twice = StreakPauses.archivingLeave(start: key(3), end: key(-4), existing: once,
                                                today: now, calendar: utc)
        #expect(once.count == 1)
        #expect(twice == once)
    }

    @Test func archivingInvalidRangeChangesNothing() {
        #expect(StreakPauses.archivingLeave(start: key(2), end: key(5), existing: [],
                                            today: now, calendar: utc).isEmpty)
        #expect(StreakPauses.archivingLeave(start: "pas-une-date", end: key(1), existing: [],
                                            today: now, calendar: utc).isEmpty)
    }
}

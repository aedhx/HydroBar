//
//  ChallengeStateTests.swift
//  HydroBarTests
//
//  Réglages synchronisés `challengeActive` et `challengeHistory` (spec Santé § 6.2).
//

import Testing
import Foundation
@testable import HydroBar

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func at(_ hour: Int, day: Int = 14) -> Date {
    paris.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
}

@Test func challengeActiveRoundTripsAndRejectsGarbage() throws {
    let active = ActiveChallenge(id: .spread, start: at(15), calendar: paris)
    #expect(active.encoded() == #"{"id":"spread","start":"2026-12-14"}"#)
    #expect(ActiveChallenge.decode(active.encoded()) == active)
    #expect(try #require(active.startDate(calendar: paris)) == paris.startOfDay(for: at(15)))
    #expect(ActiveChallenge.decode("") == nil)
    #expect(ActiveChallenge.decode(#"{"id":"juggling","start":"2026-12-14"}"#) == nil)
}

@Test func challengeHistoryKeepsTheLastTwentyWithoutDuplicates() {
    var records: [ChallengeRecord] = []
    for index in 1...25 {
        let end = "2026-01-" + String(format: "%02d", index)
        records = ChallengeHistory.appending(ChallengeRecord(id: "spread", end: end, days: 5), to: records)
    }
    #expect(records.count == 20)
    #expect(records.first?.end == "2026-01-06")
    #expect(ChallengeHistory.appending(ChallengeRecord(id: "spread", end: "2026-01-25", days: 6), to: records) == records)
    #expect(ChallengeHistory.decode(ChallengeHistory.encode(records)) == records)
    #expect(ChallengeHistory.decode("").isEmpty)
    #expect(ChallengeHistory.successCount(of: .spread, in: records) == 20)
    #expect(ChallengeHistory.successCount(of: .waterFirst, in: records) == 0)
}

@Test func challengeRecordOnlyForASucceededFinishedWeek() {
    let start = at(0)
    let five = Array(repeating: ChallengeDayState.done, count: 5) + Array(repeating: ChallengeDayState.missed, count: 2)
    let summary = ChallengeProgress(id: .waterFirst, start: start, days: five, phase: .summary)
    #expect(summary.succeeded)
    #expect(Challenge.record(for: summary, calendar: paris) == ChallengeRecord(id: "waterFirst", end: "2026-12-20", days: 5))
    let running = ChallengeProgress(id: .waterFirst, start: start, days: five, phase: .running(dayIndex: 6))
    #expect(Challenge.record(for: running, calendar: paris) == nil)
    let four = Array(repeating: ChallengeDayState.done, count: 4) + Array(repeating: ChallengeDayState.missed, count: 3)
    let over = ChallengeProgress(id: .waterFirst, start: start, days: four, phase: .over)
    #expect(!over.succeeded)
    #expect(Challenge.record(for: over, calendar: paris) == nil)
}

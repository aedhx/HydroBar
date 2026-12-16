//
//  ChallengeTodayTests.swift
//  HydroBarTests
//
//  La double tape du défi (spec Sensations § 5.3) se joue quand le jour en
//  cours d'un défi passe à « réussi ».
//

import Foundation
import Testing
@testable import HydroBar

private func progress(_ days: [ChallengeDayState], phase: ChallengePhase) -> ChallengeProgress {
    ChallengeProgress(id: .wakeGlass, start: Date(timeIntervalSince1970: 0), days: days, phase: phase)
}

@Test func challengeTodayDoneReadsTheCurrentDay() {
    let days: [ChallengeDayState] = [.done, .open, .future, .future, .future, .future, .future]
    #expect(!Challenge.isTodayDone(progress(days, phase: .running(dayIndex: 1))))
    #expect(Challenge.isTodayDone(progress(days, phase: .running(dayIndex: 0))))
}

@Test func challengeTodayDoneIsFalseOutsideTheWeek() {
    let days: [ChallengeDayState] = Array(repeating: .done, count: 7)
    #expect(!Challenge.isTodayDone(nil))
    #expect(!Challenge.isTodayDone(progress(days, phase: .summary)))
    #expect(!Challenge.isTodayDone(progress(days, phase: .running(dayIndex: 9))))
}

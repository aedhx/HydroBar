//
//  StreakEngineTests.swift
//  HydroBarTests
//
//  Index de `recentDays` : [0] = J-6 … [5] = J-1, [6] = aujourd'hui.
//

import Foundation
import Testing
@testable import HydroBar

struct StreakEngineTests {
    let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    var now: Date { utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 12)) ?? .distantPast }

    func day(_ ago: Int) -> Date { utc.date(byAdding: .day, value: -ago, to: now) ?? now }
    func key(_ ago: Int) -> String { IntakeLog.dayKey(for: day(ago), calendar: utc) }
    func entry(_ ago: Int, _ amount: Double, goal: Double = 2000) -> HistoryEntry {
        HistoryEntry(date: day(ago), amountMl: amount, targetMl: goal)
    }
    func pause(_ from: Int, _ to: Int) -> StreakPause {
        StreakPause(id: UUID(), startDay: key(from), endDay: key(to), reason: .rest)
    }
    func status(_ entries: [HistoryEntry], today amount: Double = 0, goal: Double = 2000,
                pauses: [StreakPause] = [], leave: ClosedRange<String>? = nil) -> StreakStatus {
        StreakEngine.status(entries: entries, pauses: pauses, leave: leave, today: now,
                            todayAmountMl: amount, todayGoalMl: goal, calendar: utc)
    }

    @Test func emptyLog() {
        let result = status([])
        #expect(result.current == 0 && result.best == 0 && result.totalRegularDays == 0)
        #expect(result.graceBank == 2)
        #expect(result.today == .inProgress)
        #expect(result.recentDays.map(\.mark) == Array(repeating: .beforeStart, count: 6) + [.inProgress])
    }

    @Test func halfGoalIsRegular() {
        #expect(status([entry(1, 1000)]).current == 1)
        #expect(status([entry(1, 999)]).current == 0)
    }

    @Test func zeroGoalNeverRegular() {
        #expect(status([entry(1, 500, goal: 0)]).current == 0)
    }

    @Test func regularTodayCounts() {
        let result = status([entry(1, 1000)], today: 1000)
        #expect(result.current == 2)
        #expect(result.today == .regular)
        #expect(result.totalRegularDays == 2)
    }

    @Test func unfinishedTodayBreaksNothing() {
        let result = status([entry(2, 2000), entry(1, 1500)], today: 0)
        #expect(result.current == 2)
        #expect(result.today == .inProgress)
        #expect(result.graceBank == 2)
    }

    @Test func graceCoversOneMissedDay() {
        let result = status([entry(3, 2000), entry(1, 2000)])
        #expect(result.current == 2)
        #expect(result.graceBank == 1)
        #expect(result.recentDays[3].mark == .regular)
        #expect(result.recentDays[4].mark == .grace)
    }

    @Test func thirdMissedDayBreaksAndRefillsBank() {
        let result = status([entry(5, 2000), entry(1, 2000)])
        #expect(result.recentDays.map(\.mark)
                == [.beforeStart, .regular, .grace, .grace, .missed, .regular, .inProgress])
        #expect(result.current == 1)
        #expect(result.best == 1)
        #expect(result.graceBank == 2)
    }

    @Test func noGraceWithoutStreak() {
        let result = status([entry(3, 100), entry(1, 2000)])
        #expect(result.recentDays[3].mark == .missed)
        #expect(result.recentDays[4].mark == .missed)
        #expect(result.current == 1)
        #expect(result.graceBank == 2)
    }

    @Test func sevenRegularDaysEarnGrace() {
        // J-10 régulier, J-9 vide (grâce : réserve 1), J-8…J-1 réguliers.
        let entries = [entry(10, 2000)] + (1...8).map { entry($0, 2000) }
        let result = status(entries)
        #expect(result.current == 9)
        #expect(result.graceBank == 2)
    }

    @Test func graceBankCapsAtTwo() {
        let result = status((1...14).map { entry($0, 2000) })
        #expect(result.graceBank == 2)
        #expect(result.current == 14)
    }

    @Test func bestKeepsTheRecord() {
        // J-12…J-8 : 5 jours ; J-7, J-6 grâce ; J-5 rupture ; J-4, J-3 ; J-2, J-1 grâce.
        let entries = (8...12).map { entry($0, 2000) } + [entry(4, 2000), entry(3, 2000)]
        let result = status(entries)
        #expect(result.best == 5)
        #expect(result.current == 2)
    }

    @Test func pauseCoversMissedDays() {
        let result = status([entry(3, 2000)], pauses: [pause(2, 1)])
        #expect(result.current == 1)
        #expect(result.graceBank == 2)
        #expect(result.recentDays[4].mark == .paused)
        #expect(result.recentDays[5].mark == .paused)
    }

    @Test func regularDayDuringPauseCounts() {
        let result = status([entry(3, 2000), entry(2, 2000)], pauses: [pause(2, 1)])
        #expect(result.current == 2)
    }

    @Test func leaveDaysActAsPause() {
        let result = status([entry(4, 2000)], leave: key(3)...key(1))
        #expect(result.current == 1)
        #expect(result.graceBank == 2)
    }

    @Test func pausedToday() {
        let active = pause(0, -2)
        let result = status([entry(1, 2000)], pauses: [active])
        #expect(result.today == .paused)
        #expect(result.activePause == active)
        #expect(result.recentDays.last?.mark == .paused)
    }

    @Test func regularTodayDuringPauseIsRegular() {
        let result = status([], today: 1200, pauses: [pause(0, 0)])
        #expect(result.today == .regular)
        #expect(result.current == 1)
    }

    @Test func backfillRepairsADay() {
        #expect(status([entry(5, 2000), entry(1, 2000)]).current == 1)
        #expect(status([entry(5, 2000), entry(2, 1000), entry(1, 2000)]).current == 3)
    }

    @Test(arguments: [(3, 30), (10, 26)])
    func daylightSavingDays(month: Int, dayOfMonth: Int) {
        var paris = Calendar(identifier: .gregorian)
        paris.timeZone = TimeZone(identifier: "Europe/Paris") ?? .current
        let parisNow = paris.date(from: DateComponents(year: 2026, month: month, day: dayOfMonth, hour: 12))
            ?? .distantPast
        let entries = (1...3).map { ago in
            HistoryEntry(date: paris.date(byAdding: .day, value: -ago, to: parisNow) ?? parisNow,
                         amountMl: 2000, targetMl: 2000)
        }
        let result = StreakEngine.status(entries: entries, pauses: [], leave: nil, today: parisNow,
                                         todayAmountMl: 0, todayGoalMl: 2000, calendar: paris)
        #expect(result.current == 3)
        #expect(result.graceBank == 2)
    }

    @Test func threeYearsIsFast() {
        let entries = (1...1095).map { entry($0, 2000) }
        let clock = ContinuousClock()
        var result = StreakStatus.empty
        // Le meilleur de trois passages : une machine chargée ralentit l'un d'eux.
        let elapsed = (0..<3).map { _ in clock.measure { result = status(entries) } }.min() ?? .zero
        #expect(result.current == 1095)
        #expect(elapsed < .milliseconds(50))
    }

    @Test func archivedLeaveKeepsStreakIntactAfterLeaveIsCleared() {
        // Série régulière autour de congés passés : une fois le plan vidé
        // (leave: nil), la pause archivée protège les mêmes jours.
        let entries = [entry(8, 1200), entry(7, 1200), entry(6, 1200), entry(1, 1200)]
        let archived = [pause(5, 2)]
        let result = status(entries, pauses: archived, leave: nil)
        #expect(result.current == 4)
        #expect(result.graceBank == 2)
        // Sans l'archive, quatre jours manqués usent la grâce puis rompent.
        #expect(status(entries, leave: nil).current < 4)
    }

    /// Série de jours du plus ancien au plus récent : `true` = régulier, `false` = rien.
    func statusForPattern(_ pattern: [Bool]) -> StreakStatus {
        let count = pattern.count
        let entries = pattern.enumerated().compactMap { index, regular in
            regular ? entry(count - index, 1200) : nil
        }
        return status(entries)
    }

    @Test func graceIsRegainedSevenRegularDaysAfterARupture() {
        let rupture = Array(repeating: true, count: 6) + [false, false, false]
        // 7 jours réguliers après la rupture (dont le premier), puis un jour manqué : grâce.
        let regained = rupture + [true] + [false, false] + Array(repeating: true, count: 6) + [false]
        #expect(statusForPattern(regained).recentDays[5].mark == .grace)
        // Avec seulement 6 jours réguliers, la réserve est encore vide : rupture.
        let tooEarly = rupture + [true] + [false, false] + Array(repeating: true, count: 5) + [false]
        #expect(statusForPattern(tooEarly).recentDays[5].mark == .missed)
    }
}

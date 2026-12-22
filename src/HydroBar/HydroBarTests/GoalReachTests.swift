//
//  GoalReachTests.swift
//  HydroBarTests
//
//  « 100 % » et « objectif atteint » se jugent pareil partout. Dix verres de
//  8 oz pour 80 oz tombent 4,5e-13 ml en dessous, en virgule flottante.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct GoalReachTests {
    private let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private let goal = AppUnit.oz.toMl(80)
    /// Un vrai millilitre de moins.
    private var short: Double { goal - 1 }

    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute))!
    }

    private func glasses(_ count: Int = 10, on day: Int = 15) -> [IntakeEvent] {
        (0..<count).map { IntakeEvent(date: at(day, 9, $0), amountMl: AppUnit.oz.toMl(8)) }
    }

    private var tenGlasses: Double { glasses().totalHydratedMl }

    private func reminderDay(_ current: Double) -> ReminderContent.Day {
        ReminderContent.Day(currentMl: current, targetMl: goal, startHour: 8, endHour: 22)
    }

    // MARK: La règle

    /// Sans ce manque, les autres tests ne prouveraient rien.
    @Test func tenGlassesReallyFallShort() {
        #expect(tenGlasses < goal)
        #expect(goal - tenGlasses < 1e-9)
        #expect(ProgressPercent.whole(tenGlasses / goal) == 100)
    }

    @Test func reachedAndOneHundredPercentNeverDisagree() {
        let ratios = [0, 0.3, 0.5, 0.5.nextDown, 0.4999, 0.99, 0.99999, 1 - 2e-8, 1 - 1e-8, 1 - 5e-9, 1.0.nextDown, 1, 1.0.nextUp, 1.5, 200,
                      -1, .nan, .infinity]
        for ratio in ratios {
            #expect(GoalReach.isReached(ratio: ratio) == (ProgressPercent.whole(ratio) >= 100), "\(ratio)")
            #expect(GoalReach.isReached(ratio: ratio, share: 0.5) == (ProgressPercent.whole(ratio) >= 50), "\(ratio)")
        }
        #expect(GoalReach.isReached(amountMl: tenGlasses, goalMl: goal))
        #expect(!GoalReach.isReached(amountMl: short, goalMl: goal))
        #expect(!GoalReach.isReached(amountMl: HydrationLimits.goal.upperBound - 1, goalMl: HydrationLimits.goal.upperBound))
    }

    @Test func aGoalOfZeroIsNeverReached() {
        #expect(!GoalReach.isReached(amountMl: 500, goalMl: 0))
        #expect(!GoalReach.isReached(amountMl: 0, goalMl: 0))
        #expect(!HistoryEntrySnapshot(date: at(15, 0), amountMl: 500, targetMl: 0).isComplete)
        #expect(!StreakEngine.isRegular(amountMl: 0, goalMl: 0))
    }

    // MARK: Partout

    @Test func theCelebrationPlaysOnTheTenthGlassOnly() {
        #expect(GoalCelebration.justReached(previousTotalMl: glasses(9).totalHydratedMl, newTotalMl: tenGlasses, goalMl: goal))
        // Le onzième ne la rejoue pas.
        #expect(!GoalCelebration.justReached(previousTotalMl: tenGlasses, newTotalMl: tenGlasses + 250, goalMl: goal))
        #expect(!GoalCelebration.justReached(previousTotalMl: 0, newTotalMl: short, goalMl: goal))
    }

    @Test func theDayCountsInEveryStatistic() throws {
        for (amount, counts) in [(tenGlasses, true), (short, false)] {
            let expected = counts ? 1 : 0
            let today = HydrationStats.Today(date: at(16, 12), amountMl: 0, targetMl: goal)
            let entry = HistoryEntry(date: at(15, 0), amountMl: amount, targetMl: goal)
            #expect(HydrationStats.weekSummary(history: [entry], today: today, calendar: utc).goalDays == expected)
            let current = HydrationStats.Today(date: at(16, 12), amountMl: amount, targetMl: goal)
            #expect(HydrationStats.weekSummary(history: [], today: current, calendar: utc).goalDays == expected)
            #expect(HydrationStats.monthlySummaries(history: [entry], today: today, months: 1, calendar: utc).first?.goalDays == expected)
            #expect(Milestones.hasClosedRing(entries: [entry], todayAmountMl: 0, todayGoalMl: goal) == counts)
            #expect(Milestones.hasClosedRing(entries: [], todayAmountMl: amount, todayGoalMl: goal) == counts)
            #expect(HistoryEntrySnapshot(date: at(15, 0), amountMl: amount, targetMl: goal).isComplete == counts)

            let day = DashboardDay(date: at(15, 0), hydratedMl: amount, volumeMl: amount, goalMl: goal, intakeCount: 10, isIncluded: true)
            #expect(day.reachedGoal == counts)
            #expect((DashboardCalendarLayout.fill(for: day, goalMetricsAvailable: true, maxMl: goal) == .goal) == counts)
        }
    }

    @Test func theDayCountsInTheLogTheExportAndTheReviewPrompt() throws {
        for (events, counts) in [(glasses(), true), ([IntakeEvent(date: at(15, 9), amountMl: short)], false)] {
            var log = IntakeLog(events: events)
            log.setGoal(goal, on: at(15, 9), calendar: utc, setAt: at(15, 9))
            #expect(DayDetail.make(log: log, day: at(15, 0), calendar: utc, defaultGoalMl: 2000).reachedGoal == counts)
            let csv = try DataPortability.dailyCSV(from: log, calendar: utc, defaultGoal: 2000)
            #expect(csv.contains(counts ? ",true," : ",false,"))
            #expect(ReviewPrompt.goalDays(in: log, calendar: utc) == (counts ? 1 : 0))
        }
    }

    @Test func fiveGlassesMakeARegularDay() {
        let half = AppUnit.oz.toMl(80) * 0.5
        #expect(StreakEngine.isRegular(amountMl: glasses(5).totalHydratedMl, goalMl: goal))
        #expect(StreakEngine.isRegular(amountMl: half - 1e-10, goalMl: goal))
        #expect(!StreakEngine.isRegular(amountMl: half - 1, goalMl: goal))
    }

    @Test func remindersStopAsking() {
        let format: (Double) -> String = { AppUnit.oz.format(ml: $0, locale: Locale(identifier: "en_US")) }
        let reached = ReminderContent.message(at: at(15, 15), now: at(15, 14), day: reminderDay(tenGlasses), calendar: utc, format: format)
        #expect(!reached.body.contains("oz"))
        #expect(ReminderContent.lastCallDate(now: at(15, 14), day: reminderDay(tenGlasses), calendar: utc) == nil)
        let missing = ReminderContent.message(at: at(15, 15), now: at(15, 14), day: reminderDay(short), calendar: utc, format: format)
        #expect(missing.body.contains("oz"))
        #expect(ReminderContent.lastCallDate(now: at(15, 14), day: reminderDay(short), calendar: utc) != nil)
    }

    /// Journée finie, tout est attendu : pas de « 0 oz de retard ».
    @Test func thePaceIsNotBehindByNothing() {
        #expect(HydrationPace.deficitMl(currentMl: tenGlasses, targetMl: goal, expectedFraction: 1) == nil)
        #expect(HydrationPace.deficitMl(currentMl: short, targetMl: goal, expectedFraction: 1) != nil)
        #expect(HydrationPace.deficitMl(currentMl: 0, targetMl: goal, expectedFraction: 0) == nil)
    }
}

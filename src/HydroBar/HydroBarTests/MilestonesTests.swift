//
//  MilestonesTests.swift
//  HydroBarTests
//

import Foundation
import Testing
@testable import HydroBar

struct MilestonesTests {
    func freshDefaults() -> UserDefaults {
        UserDefaults(suiteName: "MilestonesTests-\(UUID())") ?? .standard
    }

    @Test func reachedFromBest() {
        #expect(Milestones.reached(best: 6, hasClosedRing: false).isEmpty)
        #expect(Milestones.reached(best: 7, hasClosedRing: false) == [.days7])
        #expect(Milestones.reached(best: 120, hasClosedRing: true) == [.firstRing, .days7, .days30, .days100])
        #expect(Milestones.reached(best: 365, hasClosedRing: true) == Set(Milestone.allCases))
    }

    @Test func closedRing() {
        let entries = [HistoryEntry(date: .now, amountMl: 1999, targetMl: 2000)]
        #expect(!Milestones.hasClosedRing(entries: entries, todayAmountMl: 0, todayGoalMl: 2000))
        #expect(Milestones.hasClosedRing(entries: entries, todayAmountMl: 2000, todayGoalMl: 2000))
        #expect(Milestones.hasClosedRing(entries: [HistoryEntry(date: .now, amountMl: 2000, targetMl: 2000)],
                                         todayAmountMl: 0, todayGoalMl: 2000))
        #expect(!Milestones.hasClosedRing(entries: [], todayAmountMl: 0, todayGoalMl: 0))
    }

    @Test func orderFollowsDeclaration() {
        #expect(Milestone.firstRing < .days7)
        #expect(Milestone.days100 < .days365)
    }

    @Test func firstUpdateSeedsSilently() {
        let tracker = MilestoneTracker(defaults: freshDefaults())
        tracker.update(reached: [.firstRing, .days7, .days30], hasData: true)
        #expect(tracker.pending == nil)
        tracker.update(reached: [.firstRing, .days7, .days30, .days100], hasData: true)
        #expect(tracker.pending == .days100)
    }

    @Test func seedingKeepsSyncedCelebrations() {
        let defaults = freshDefaults()
        defaults.set([Milestone.days100.rawValue], forKey: MilestoneTracker.celebratedKey)
        let tracker = MilestoneTracker(defaults: defaults)
        tracker.update(reached: [.firstRing], hasData: true)
        #expect(tracker.celebrated == [.firstRing, .days100])
    }

    @Test func noSeedBeforeData() {
        let tracker = MilestoneTracker(defaults: freshDefaults())
        tracker.update(reached: [], hasData: false)
        // Le journal arrive : l'amorçage se fait maintenant, en silence.
        tracker.update(reached: [.days7], hasData: true)
        #expect(tracker.pending == nil)
    }

    @Test func newUserGetsFirstRing() {
        let tracker = MilestoneTracker(defaults: freshDefaults())
        tracker.update(reached: [], hasData: true)
        tracker.update(reached: [.firstRing], hasData: true)
        #expect(tracker.pending == .firstRing)
    }

    @Test func smallestPendingFirst() {
        let tracker = MilestoneTracker(defaults: freshDefaults())
        tracker.update(reached: [], hasData: true)
        tracker.update(reached: [.firstRing, .days7], hasData: true)
        #expect(tracker.pending == .firstRing)
        tracker.markCelebrated(.firstRing)
        #expect(tracker.pending == .days7)
        tracker.markCelebrated(.days7)
        #expect(tracker.pending == nil)
    }

    @Test func celebratedPersists() {
        let defaults = freshDefaults()
        let first = MilestoneTracker(defaults: defaults)
        first.update(reached: [], hasData: true)
        first.update(reached: [.days7], hasData: true)
        first.markCelebrated(.days7)
        let second = MilestoneTracker(defaults: defaults)
        second.update(reached: [.days7], hasData: true)
        #expect(second.pending == nil)
        #expect(second.celebrated == [.days7])
    }
}

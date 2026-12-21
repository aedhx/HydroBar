//
//  TipRulesTests.swift
//  HydroBarTests
//
//  Les astuces au bon moment (spec 2026-12-21 § 3) : seuils exacts,
//  invalidation, porte « écran calme », registre local des prises.
//

import Testing
import Foundation
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)

private var utc: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.tips.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

private func facts(days: Int = 0, goal: Bool = false, adds: Int = 0, challenge: Bool = false,
                   quickAdd: Bool = false) -> TipFacts {
    TipFacts(daysOfUse: days, goalReachedOnce: goal, inAppAdds: adds, challengeEverStarted: challenge,
             usedQuickAdd: quickAdd)
}

private let calm = TipScene(isCalm: true, plateShown: false, lastCelebration: nil, reviewAskedOn: nil, supportShownOn: nil)

@Suite struct TipRulesTests {
    @Test func widgetTipNeedsTheGoalReachedOnce() {
        #expect(!TipRules.isEligible(.widget, facts: facts()))
        #expect(TipRules.isEligible(.widget, facts: facts(goal: true)))
    }

    @Test func challengesTipNeedsThreeDaysAndNoChallengeEver() {
        #expect(!TipRules.isEligible(.challenges, facts: facts(days: 2)))
        #expect(TipRules.isEligible(.challenges, facts: facts(days: 3)))
        #expect(!TipRules.isEligible(.challenges, facts: facts(days: 30, challenge: true)))
        #expect(TipRules.isSpent(.challenges, facts: facts(challenge: true)))
    }

    @Test func quickAddTipNeedsTenInAppAdds() {
        #expect(!TipRules.isEligible(.quickAdd, facts: facts(adds: 9)))
        #expect(TipRules.isEligible(.quickAdd, facts: facts(adds: 10)))
    }

    @Test func aQuickAddSpendsTheWidgetAndQuickAddTipsOnly() {
        let used = facts(days: 5, goal: true, adds: 20, quickAdd: true)
        #expect(TipRules.isSpent(.widget, facts: used))
        #expect(TipRules.isSpent(.quickAdd, facts: used))
        #expect(!TipRules.isEligible(.widget, facts: used))
        #expect(!TipRules.isEligible(.quickAdd, facts: used))
        #expect(!TipRules.isSpent(.challenges, facts: used))
        #expect(TipRules.isEligible(.challenges, facts: used))
    }

    @Test func gateNeedsACalmScreenWithoutPlate() {
        #expect(TipGate.mayShow(calm, now: t0, calendar: utc))
        var busy = calm
        busy.isCalm = false
        #expect(!TipGate.mayShow(busy, now: t0, calendar: utc))
        var plate = calm
        plate.plateShown = true
        #expect(!TipGate.mayShow(plate, now: t0, calendar: utc))
    }

    @Test func gateWaitsAMinuteAfterTheCelebration() {
        var scene = calm
        scene.lastCelebration = t0.addingTimeInterval(-59)
        #expect(!TipGate.mayShow(scene, now: t0, calendar: utc))
        scene.lastCelebration = t0.addingTimeInterval(-TipGate.quietAfterCelebration)
        #expect(TipGate.mayShow(scene, now: t0, calendar: utc))
    }

    @Test func gateSkipsTheDayOfTheReviewRequestOrTheSupportMention() {
        let today = utc.startOfDay(for: t0).addingTimeInterval(3600)
        let yesterday = today.addingTimeInterval(-86_400)
        var review = calm
        review.reviewAskedOn = today
        #expect(!TipGate.mayShow(review, now: t0, calendar: utc))
        review.reviewAskedOn = yesterday
        #expect(TipGate.mayShow(review, now: t0, calendar: utc))
        var support = calm
        support.supportShownOn = today
        #expect(!TipGate.mayShow(support, now: t0, calendar: utc))
    }

    @Test func ledgerCountsAddsUpToTheThresholdAndKeepsFlags() {
        let defaults = freshDefaults()
        #expect(TipLedger.facts(daysOfUse: 4, goalReachedOnce: true, hasChallenge: false, in: defaults)
                == facts(days: 4, goal: true))
        for _ in 0..<12 { TipLedger.noteInAppAdd(in: defaults) }
        TipLedger.noteQuickAdd(in: defaults)
        TipLedger.noteChallengeStarted(in: defaults)
        let after = TipLedger.facts(daysOfUse: 4, goalReachedOnce: true, hasChallenge: false, in: defaults)
        #expect(after.inAppAdds == TipRules.quickAddMinInAppAdds)
        #expect(after.usedQuickAdd)
        #expect(after.challengeEverStarted)
    }

    @Test func supportMentionDayIsRemembered() {
        let defaults = freshDefaults()
        #expect(SupportNudge.shownDay(in: defaults) == nil)
        SupportNudge.noteShown(now: t0, in: defaults)
        #expect(SupportNudge.shownDay(in: defaults) == t0)
    }
}

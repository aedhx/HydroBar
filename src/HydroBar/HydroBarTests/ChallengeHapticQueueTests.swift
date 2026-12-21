//
//  ChallengeHapticQueueTests.swift
//  HydroBarTests
//
//  La double tape du jour de défi attend la fermeture du médaillon (spec
//  Accueil « Et aussi » § 7 c).
//

import Testing
@testable import HydroBar

@Suite struct ChallengeHapticQueueTests {
    @Test func withoutMilestoneItPlaysAfterThePour() {
        var queue = ChallengeHapticQueue()
        let r1 = queue.challengeDayReached(milestoneActive: false)
        #expect(r1 == ChallengeHapticQueue.afterPour)
        #expect(!queue.isOwed)
        let r2 = queue.milestoneChanged(active: false)
        #expect(r2 == nil)
    }

    @Test func itWaitsForTheMedallionToClose() {
        var queue = ChallengeHapticQueue()
        let r3 = queue.challengeDayReached(milestoneActive: true)
        #expect(r3 == nil)
        #expect(queue.isOwed)
        // Le médaillon s'ouvre, puis un second jalon le remplace : toujours dû.
        let r4 = queue.milestoneChanged(active: true)
        #expect(r4 == nil)
        #expect(queue.isOwed)
        let r5 = queue.milestoneChanged(active: false)
        #expect(r5 == ChallengeHapticQueue.afterMilestone)
        #expect(!queue.isOwed)
        // Une seule fois.
        let r6 = queue.milestoneChanged(active: false)
        #expect(r6 == nil)
    }

    @Test func aMedallionArrivingBeforeThePlayTakesOver() {
        var queue = ChallengeHapticQueue()
        let r7 = queue.challengeDayReached(milestoneActive: false)
        #expect(r7 == ChallengeHapticQueue.afterPour)
        let r8 = queue.shouldPlay(milestoneActive: true)
        #expect(!r8)
        #expect(queue.isOwed)
        let r9 = queue.milestoneChanged(active: false)
        #expect(r9 == ChallengeHapticQueue.afterMilestone)
        let r10 = queue.shouldPlay(milestoneActive: false)
        #expect(r10)
    }

    @Test func theMedallionPauseIsShorterThanThePour() {
        #expect(ChallengeHapticQueue.afterMilestone < ChallengeHapticQueue.afterPour)
        #expect(ChallengeHapticQueue.afterPour == 1.1)
    }
}

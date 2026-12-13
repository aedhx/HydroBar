//
//  HoldToAddTests.swift
//  HydroBarTests
//
//  Paliers du « Maintenir pour ajouter » sur iPhone : un retour haptique
//  par palier franchi, ni plus ni moins.
//

import Testing
@testable import HydroBar

@Test func noStepIsCrossedWithinTheSameHundred() {
    #expect(HoldToAdd.stepsCrossed(from: 110, to: 190, step: 100) == 0)
}

@Test func crossingAHundredCountsOneStep() {
    #expect(HoldToAdd.stepsCrossed(from: 90, to: 100, step: 100) == 1)
}

@Test func aLargeJumpCountsEveryStepCrossed() {
    #expect(HoldToAdd.stepsCrossed(from: 0, to: 350, step: 100) == 3)
}

@Test func goingBackOrStandingStillCountsNothing() {
    #expect(HoldToAdd.stepsCrossed(from: 300, to: 300, step: 100) == 0)
    #expect(HoldToAdd.stepsCrossed(from: 300, to: 0, step: 100) == 0)
}

@Test func theMacPaceIsKept() {
    // 10 ml toutes les 50 ms : 200 ml/s, comme sur Mac (AUDIT § P2-3).
    #expect(HoldToAdd.gulpMl / HoldToAdd.tickInterval == 200)
}

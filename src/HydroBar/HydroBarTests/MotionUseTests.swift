//
//  MotionUseTests.swift
//  HydroBarTests
//
//  Le capteur de mouvement et l'économie d'énergie de l'iPhone.
//

import Testing
@testable import HydroBar

@Test func theGlassIsDrunkByTiltingEvenInLowPowerMode() {
    #expect(MotionUse.glass.runs(lowPower: true))
    #expect(MotionUse.glass.runs(lowPower: false))
}

@Test func theRingRestsInLowPowerMode() {
    #expect(!MotionUse.ring.runs(lowPower: true))
    #expect(MotionUse.ring.runs(lowPower: false))
}

@Test func theStillRingIsExplainedOnlyWhenLowPowerModeIsTheReason() {
    #expect(MotionUse.explainsStillRing(lowPower: true, reduceMotion: false))
    #expect(!MotionUse.explainsStillRing(lowPower: false, reduceMotion: false))
    // Avec « Réduire les animations », l'eau est plate de toute façon.
    #expect(!MotionUse.explainsStillRing(lowPower: true, reduceMotion: true))
}

//
//  RingFillTests.swift
//  HydroBarTests
//
//  Ce que l'anneau d'eau dessine pour une progression donnée : l'arc (deux
//  tours au plus) et la hauteur de l'eau dans le trou.
//

import Testing
@testable import HydroBar

@Test func belowTheGoalTheArcFollowsTheProgress() {
    let arcs = RingFill.arcFractions(progress: 0.4)
    #expect(arcs.first == 0.4)
    #expect(arcs.second == 0)
}

@Test func pastTheGoalASecondLapStarts() {
    let arcs = RingFill.arcFractions(progress: 1.3)
    #expect(arcs.first == 1)
    #expect(abs(arcs.second - 0.3) < 0.000_1)
}

@Test func theSecondLapStopsAtTwiceTheGoal() {
    let arcs = RingFill.arcFractions(progress: 3.5)
    #expect(arcs.first == 1)
    #expect(arcs.second == 1)
}

@Test func anInvalidProgressDrawsAnEmptyRing() {
    #expect(RingFill.arcFractions(progress: -0.2).first == 0)
    #expect(RingFill.arcFractions(progress: .nan).first == 0)
    #expect(RingFill.waterLevel(progress: .nan) == 0)
    #expect(RingFill.waterLevel(progress: -1) == 0)
}

@Test func theWaterLevelIsCappedAtFull() {
    #expect(RingFill.waterLevel(progress: 0.79) == 0.79)
    #expect(RingFill.waterLevel(progress: 1.6) == 1)
}

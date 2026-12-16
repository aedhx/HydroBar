//
//  WaveEnergyTests.swift
//  HydroBarTests
//
//  L'eau plus vive (spec Sensations § 3) : impulsion des secousses, chocs
//  contre le bord, borne réglable pour le verre, énergie des vagues qui
//  retombe, filtre d'inclinaison qui se réveille dès 0,4°.
//

import Foundation
import Testing
@testable import HydroBar

@Test func sloshAnImpulseSetsTheWaterMoving() {
    let step = SloshPhysics.advance(.rest, target: 0, impulse: 1, dt: 1.0 / 60)
    #expect(step.state.angle > 0)
    #expect(step.state.velocity > 0)
    #expect(step.impact == nil)
}

@Test func sloshHittingTheWallReportsAnImpact() {
    let step = SloshPhysics.advance(SloshState(angle: 0.59, velocity: 2), target: 0.6, dt: 1.0 / 60)
    #expect(step.state.angle == SloshPhysics.maxAngle)
    #expect(step.state.velocity == 0)
    #expect((step.impact ?? 0) > 0.5 && (step.impact ?? 0) <= 1)
}

@Test func sloshASlowArrivalAtTheWallIsNoImpact() {
    let step = SloshPhysics.advance(SloshState(angle: 0.598, velocity: 0.4), target: 0.6, dt: 1.0 / 60)
    #expect(step.state.angle == SloshPhysics.maxAngle)
    #expect(step.impact == nil)
}

@Test func sloshAKickWakesWaterAtRest() {
    #expect(SloshPhysics.advance(.rest, target: 0, impulse: 0.5, dt: 1.0 / 60).state != .rest)
    #expect(SloshPhysics.advance(.rest, target: 0, dt: 1.0 / 60).state == .rest)
}

@Test func sloshACustomLimitLetsTheGlassWaterLeanFurther() {
    let start = SloshState(angle: 1.2, velocity: 0)
    let glass = SloshPhysics.advance(start, target: 1.4, dt: 1.0 / 60, limit: .pi / 2)
    #expect(glass.state.angle > 1.2)
    let ring = SloshPhysics.advance(start, target: 1.4, dt: 1.0 / 60)
    #expect(ring.state.angle == SloshPhysics.maxAngle)
}

@Test func sloshSettlingNeedsCalmWaves() {
    var energy = WaveEnergy()
    #expect(SloshPhysics.isSettled(.rest, target: 0, energy: energy))
    energy.add(0.5)
    #expect(!SloshPhysics.isSettled(.rest, target: 0, energy: energy))
}

@Test func sloshTheWaveRateGrowsWithMotionAndEnergy() {
    #expect(SloshPhysics.waveRate(velocity: 0, energy: 0) == 0.4)
    #expect(abs(SloshPhysics.waveRate(velocity: 0.3, energy: 0) - 1.2) < 1e-9)
    #expect(abs(SloshPhysics.waveRate(velocity: 0, energy: 1) - 1.2) < 1e-9)
    #expect(abs(SloshPhysics.waveRate(velocity: -5, energy: 1) - 2.0) < 1e-9)
}

@Test func waveEnergyIgnoresSensorNoise() {
    #expect(WaveEnergy.energy(accelerationX: 0.03, accelerationY: 0.03) == 0)
    #expect(WaveEnergy.impulse(accelerationX: 0.04) == 0)
    #expect(WaveEnergy.energy(accelerationX: .nan, accelerationY: 0) == 0)
    #expect(WaveEnergy.impulse(accelerationX: .infinity) == 0)
}

@Test func waveEnergyGrowsWithTheShake() {
    #expect(abs(WaveEnergy.energy(accelerationX: 0.55, accelerationY: 0) - 0.4) < 1e-9)
    // L'eau part à l'opposé du geste.
    #expect(abs(WaveEnergy.impulse(accelerationX: 0.5) + 0.6) < 1e-9)
    #expect(abs(WaveEnergy.impulse(accelerationX: -0.5) - 0.6) < 1e-9)
}

@Test func waveEnergyStaysBetweenZeroAndOne() {
    var energy = WaveEnergy()
    energy.add(5)
    #expect(energy.value == 1)
    energy.add(-3)
    #expect(energy.value == 0)
    energy.add(.nan)
    #expect(energy.value == 0)
}

@Test func waveEnergyHalvesEveryHalfLife() {
    var energy = WaveEnergy()
    energy.add(0.8)
    energy.decay(dt: WaveEnergy.halfLife)
    #expect(abs(energy.value - 0.4) < 1e-9)
    #expect(!energy.isCalm)
    for _ in 0..<600 { energy.decay(dt: 1.0 / 60) }
    #expect(energy.isCalm)
    #expect(abs(energy.amplitudeScale - 1) < 0.02)
}

@Test func waveEnergyWavesReachTwoAndAHalfTimes() {
    var energy = WaveEnergy()
    #expect(energy.amplitudeScale == 1)
    energy.add(1)
    #expect(energy.amplitudeScale == 2.5)
}

@Test func tiltFilterWakesOnHalfADegree() {
    // 0,009 rad (0,5°) : l'ancien seuil (1°) ne se réveillait pas avant la
    // fin du lissage ; le nouveau publie en une dizaine de mesures au plus (environ 0,1 s à 60 Hz).
    var filter = TiltFilter()
    _ = filter.feed(0)
    var published = false
    for _ in 0..<10 where filter.feed(0.009) != nil { published = true }
    #expect(published)
}

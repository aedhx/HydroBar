//
//  SloshPhysicsTests.swift
//  HydroBarTests
//
//  L'eau de l'anneau suit l'inclinaison du téléphone avec un ressort amorti :
//  elle rejoint la cible sans dériver, reste dans ses bornes, ne saute pas
//  après une pause et finit par s'arrêter (pour couper l'animation).
//

import Testing
@testable import HydroBar

/// Simule `seconds` secondes à 60 images par seconde.
private func run(from state: SloshState = .rest, target: Double, seconds: Double) -> SloshState {
    var state = state
    for _ in 0..<Int(seconds * 60) {
        state = SloshPhysics.step(state, target: target, dt: 1.0 / 60)
    }
    return state
}

@Test func theWaterSettlesOnTheTilt() {
    let state = run(target: 0.3, seconds: 3)
    #expect(abs(state.angle - 0.3) < 0.001)
    #expect(SloshPhysics.isAtRest(state, target: 0.3))
}

@Test func theWaterNeverLeansPastItsLimit() {
    var state = SloshState.rest
    var largest = 0.0
    for _ in 0..<180 {
        state = SloshPhysics.step(state, target: 5, dt: 1.0 / 60)
        largest = max(largest, abs(state.angle))
    }
    #expect(largest <= SloshPhysics.maxAngle + 0.000_1)
}

@Test func aLongPauseDoesNotMakeTheWaterJump() {
    let state = SloshPhysics.step(.rest, target: 0.3, dt: 2)
    let oneFrame = SloshPhysics.step(.rest, target: 0.3, dt: 1.0 / 30)
    #expect(state == oneFrame)
}

@Test func waterAtRestOnAFlatPhoneStaysAtRest() {
    #expect(SloshPhysics.isAtRest(.rest, target: 0))
    #expect(SloshPhysics.step(.rest, target: 0, dt: 1.0 / 60) == .rest)
}

@Test func movingWaterIsNotAtRest() {
    let state = SloshPhysics.step(.rest, target: 0.3, dt: 1.0 / 60)
    #expect(!SloshPhysics.isAtRest(state, target: 0.3))
}

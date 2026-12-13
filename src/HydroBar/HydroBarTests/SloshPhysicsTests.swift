//
//  SloshPhysicsTests.swift
//  HydroBarTests
//
//  L'eau de l'anneau suit l'inclinaison du téléphone avec un ressort amorti :
//  elle rejoint la cible sans dériver, reste dans ses bornes, ne saute pas
//  après une pause et finit par s'arrêter (pour couper l'animation).
//

import Foundation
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

// MARK: - Cible venue de la gravité

@Test func aPhoneLyingFlatGivesNoTilt() {
    // À plat, la gravité tombe hors de l'écran : x et y ne valent presque
    // rien, et leur angle n'aurait aucun sens.
    #expect(SloshPhysics.tiltTarget(gravityX: 0.01, gravityY: -0.02) == 0)
    #expect(SloshPhysics.tiltTarget(gravityX: -0.08, gravityY: 0.1) == 0)
    #expect(SloshPhysics.tiltTarget(gravityX: 0, gravityY: 0) == 0)
}

@Test func anUprightPhoneGivesNoTilt() {
    #expect(abs(SloshPhysics.tiltTarget(gravityX: 0, gravityY: -1)) < 0.000_001)
}

@Test func aTiltedPhoneGivesTheClampedAngle() {
    let small = SloshPhysics.tiltTarget(gravityX: sin(0.2), gravityY: -cos(0.2))
    #expect(abs(small - 0.2) < 0.000_001)
    let leftSmall = SloshPhysics.tiltTarget(gravityX: -sin(0.2), gravityY: -cos(0.2))
    #expect(abs(leftSmall + 0.2) < 0.000_001)
    #expect(SloshPhysics.tiltTarget(gravityX: 1, gravityY: 0) == SloshPhysics.maxAngle)
    #expect(SloshPhysics.tiltTarget(gravityX: -1, gravityY: 0) == -SloshPhysics.maxAngle)
}

@Test func theTiltFadesInNearTheFlatThreshold() {
    // Même direction (0,2 rad), longueur croissante de la gravité dans le plan
    // de l'écran : 0 sous le seuil, une fraction entre les deux, entier au-delà.
    func target(length: Double) -> Double {
        SloshPhysics.tiltTarget(gravityX: length * sin(0.2), gravityY: -length * cos(0.2))
    }
    #expect(target(length: 0.14) == 0)
    let halfway = target(length: 0.225)
    #expect(halfway > 0.05 && halfway < 0.15)
    #expect(target(length: 0.2) < target(length: 0.25))
    #expect(abs(target(length: 0.31) - 0.2) < 0.000_001)
}

@Test func nonFiniteGravityGivesNoTilt() {
    #expect(SloshPhysics.tiltTarget(gravityX: .nan, gravityY: -1) == 0)
    #expect(SloshPhysics.tiltTarget(gravityX: .infinity, gravityY: -1) == 0)
}

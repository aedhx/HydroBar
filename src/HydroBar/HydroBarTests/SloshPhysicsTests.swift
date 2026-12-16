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
    let state = run(target: 0.3, seconds: 4)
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

// MARK: - Filtre du gyroscope

/// Envoie `seconds` secondes de mesures à 60 Hz (la cadence du capteur) et
/// compte les cibles publiées.
private func feed(_ filter: inout TiltFilter, seconds: Double, measure: (Double) -> Double) -> Int {
    var published = 0
    for index in 0..<Int(seconds * 60) where filter.feed(measure(Double(index) / 60)) != nil {
        published += 1
    }
    return published
}

@Test func aSteadyHandDoesNotWakeTheWater() {
    var filter = TiltFilter()
    _ = feed(&filter, seconds: 1) { _ in 0.2 }
    // Tremblement d'une main : environ 0,5° crête, entre 4 et 9 Hz.
    let wakes = feed(&filter, seconds: 10) { time in
        0.2 + 0.006 * sin(2 * .pi * 9 * time) + 0.004 * sin(2 * .pi * 4.3 * time)
    }
    #expect(wakes == 0)
}

@Test func aRealTiltStillReachesTheWater() {
    var filter = TiltFilter()
    #expect(feed(&filter, seconds: 1) { _ in 0 } == 0)
    #expect(feed(&filter, seconds: 1) { _ in 0.3 } > 0)
    #expect(abs(filter.published - 0.3) <= TiltFilter.wakeThreshold)
}

@Test func theWaterComesToRestSoonAfterAWake() {
    // Les seuils de repos du ressort sont bien plus fins que le seuil de
    // réveil : une petite correction se pose en moins de deux secondes, rebonds compris.
    #expect(SloshPhysics.restAngle * 10 <= TiltFilter.wakeThreshold)
    var state = SloshState(angle: 0.2, velocity: 0)
    let target = 0.2 + TiltFilter.wakeThreshold * 1.1
    var frames = 0
    while !SloshPhysics.isAtRest(state, target: target) && frames < 600 {
        state = SloshPhysics.step(state, target: target, dt: 1.0 / 60)
        frames += 1
    }
    #expect(frames < 120)
}

@Test func resettingTheFilterLaysTheWaterFlat() {
    var filter = TiltFilter()
    _ = filter.feed(0.3)
    filter.reset()
    #expect(filter.published == 0)
    #expect(filter.feed(0.005) == nil)
}

@Test func nonFiniteMeasuresAreTreatedAsFlat() {
    var filter = TiltFilter()
    #expect(filter.feed(.nan) == nil)
    #expect(filter.published == 0)
}

@Test func theWaterLiesExactlyFlatOnceThePhoneIsLaidDown() {
    // Posé à plat après une inclinaison, la mesure vaut exactement 0. Le
    // dernier réveil laissait la cible jusqu'à un seuil de réveil (environ
    // 0,4°) au-dessus : une fois la mesure lissée stable, elle est publiée.
    var filter = TiltFilter()
    _ = feed(&filter, seconds: 2) { _ in 0.3 }
    _ = feed(&filter, seconds: 3) { _ in 0 }
    // À plat : exactement 0 (et non le résidu du lissage, quelques 1e-4 rad au plus).
    #expect(abs(filter.published) < 1e-6)
}

@Test func aSmallDriftInsideTheDeadbandIsPublishedOnceStill() {
    // Le téléphone glisse doucement de 0,2 à 0,212 rad, sous le seuil de
    // réveil : la cible le rejoint quand la mesure se stabilise.
    var filter = TiltFilter()
    _ = feed(&filter, seconds: 2) { _ in 0.2 }
    _ = feed(&filter, seconds: 3) { _ in 0.212 }
    #expect(abs(filter.published - 0.212) < 1e-6)
}

@Test func theSettledTargetIsPublishedOnlyOnce() {
    // Une fois posée, la cible ne bouge plus : l'eau peut s'arrêter.
    var filter = TiltFilter()
    _ = feed(&filter, seconds: 2) { _ in 0.3 }
    _ = feed(&filter, seconds: 3) { _ in 0 }
    #expect(feed(&filter, seconds: 10) { _ in 0 } == 0)
}

@Test func aShakyHandSettlesOnTheTiltThenStaysQuiet() {
    // Le téléphone penché en main : la cible rejoint l'inclinaison, puis le
    // tremblement ne publie plus rien (l'eau s'arrête).
    func shaky(_ time: Double) -> Double {
        0.3 + 0.006 * sin(2 * .pi * 9 * time) + 0.004 * sin(2 * .pi * 4.3 * time)
    }
    var filter = TiltFilter()
    _ = feed(&filter, seconds: 1) { _ in 0 }
    _ = feed(&filter, seconds: 4, measure: shaky)
    #expect(abs(filter.published - 0.3) < 0.003)
    #expect(feed(&filter, seconds: 10, measure: shaky) == 0)
}

//
//  DrinkingGlassTests.swift
//  HydroBarTests
//
//  Le verre « Cul sec ! » (spec Sensations § 6.3) : on boit en penchant
//  l'iPhone au-delà de 60°, plus vite en penchant plus, un verre plein se
//  vide en 4 s à 90°.
//

import Foundation
import Testing
@testable import HydroBar

private func degrees(_ value: Double) -> Double { value * .pi / 180 }

@Test func glassNothingFlowsBelowSixtyDegrees() {
    #expect(DrinkingGlass.flow(lean: degrees(30)) == 0)
    #expect(DrinkingGlass.flow(lean: degrees(59)) == 0)
    #expect(DrinkingGlass.flow(lean: degrees(60)) == 0)
}

@Test func glassFlowGrowsThenCaps() {
    #expect(abs(DrinkingGlass.flow(lean: degrees(75)) - 0.5) < 1e-9)
    #expect(abs(DrinkingGlass.flow(lean: degrees(90)) - 1) < 1e-9)
    #expect(DrinkingGlass.flow(lean: degrees(180)) == 1.5)
    #expect(DrinkingGlass.flow(lean: .nan) == 0)
}

@Test func glassEmptiesInFourSecondsAtNinetyDegrees() {
    var glass = DrinkingGlass()
    var emptiedAt: Int?
    for frame in 1...300 where glass.drink(lean: degrees(90), dt: 1.0 / 60) {
        emptiedAt = frame
    }
    #expect(emptiedAt.map { abs($0 - 240) <= 1 } == true)
    #expect(glass.isEmpty)
}

@Test func glassLeanComesFromGravity() {
    #expect(abs((DrinkingGlass.lean(gravityY: -1, gravityZ: 0) ?? 1)) < 1e-9)
    #expect(abs((DrinkingGlass.lean(gravityY: 0, gravityZ: 0.3) ?? 0) - .pi / 2) < 1e-9)
    // Écran vers le ciel (téléphone posé sur une table) : on ne boit pas.
    #expect(DrinkingGlass.lean(gravityY: 0, gravityZ: -1) == nil)
    #expect(DrinkingGlass.lean(gravityY: .nan, gravityZ: 0) == nil)
}

@Test func glassFourSipsEmptyIt() {
    var glass = DrinkingGlass()
    var sips: [Bool] = []
    for _ in 0..<4 { sips.append(glass.sip()) }
    #expect(sips == [false, false, false, true])
    #expect(glass.isEmpty)
}

@Test func glassRefillFillsItBack() {
    var glass = DrinkingGlass()
    _ = glass.drink(lean: degrees(90), dt: 1)
    glass.refill()
    #expect(glass.level == 1)
}

@Test func glassAnEmptyGlassStaysEmpty() {
    var glass = DrinkingGlass()
    for _ in 0..<4 { _ = glass.sip() }
    let drank = glass.drink(lean: degrees(120), dt: 1)
    let sipped = glass.sip()
    #expect(!drank)
    #expect(!sipped)
    #expect(glass.level == 0)
}

@Test func glassBadTimeStepsDoNothing() {
    var glass = DrinkingGlass()
    let nanStep = glass.drink(lean: degrees(90), dt: .nan)
    let negativeStep = glass.drink(lean: degrees(90), dt: -1)
    #expect(!nanStep)
    #expect(!negativeStep)
    #expect(glass.level == 1)
}

@Test func glassSurfaceStaysLevelPastTheRingLimit() {
    // Téléphone tourné de 80° dans le plan de l'écran : l'eau du verre
    // reste horizontale (l'anneau, lui, s'arrête à 34°).
    let target = DrinkingGlass.surfaceTarget(gravityX: sin(degrees(80)), gravityY: -cos(degrees(80)))
    #expect(abs(target - degrees(80)) < 1e-9)
    #expect(DrinkingGlass.surfaceTarget(gravityX: 1, gravityY: 0) == DrinkingGlass.surfaceLimit)
    #expect(DrinkingGlass.surfaceTarget(gravityX: 0.01, gravityY: 0.02) == 0)
}

@Test func glassSurfaceDoesNotFlipPastHorizontal() {
    // Le téléphone bascule en avant au-delà de 90° pendant qu'on boit : la
    // gravité x n'est que du bruit, et la surface ne doit pas sauter d'un
    // côté à l'autre.
    for lean in [100.0, 120.0] {
        let gravityY = -cos(degrees(lean))
        let plus = DrinkingGlass.surfaceTarget(gravityX: 0.005, gravityY: gravityY)
        let minus = DrinkingGlass.surfaceTarget(gravityX: -0.005, gravityY: gravityY)
        #expect(abs(plus - minus) < 0.05)
    }
}

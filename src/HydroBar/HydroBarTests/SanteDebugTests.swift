//
//  SanteDebugTests.swift
//  HydroBarTests
//
//  Arguments de lancement des captures du sous-projet Santé.
//

import Testing
import Foundation
@testable import HydroBar

@Test func santeDebugBonusItems() {
    #expect(SanteDebug.bonusItem(arguments: ["app", "-HBBonus", "workout"])?.amountMl == 400)
    #expect(SanteDebug.bonusItem(arguments: ["app", "-HBBonus", "workout"])?.source
            == .workout(id: "debug", kind: .other, minutes: 45))
    #expect(SanteDebug.bonusItem(arguments: ["app", "-HBBonus", "heat"])?.source == .heat(celsius: 31))
}

@Test func santeDebugIgnoresUnknownBonus() {
    #expect(SanteDebug.bonusItem(arguments: ["app", "-HBBonus", "rain"]) == nil)
    #expect(SanteDebug.bonusItem(arguments: ["app"]) == nil)
}

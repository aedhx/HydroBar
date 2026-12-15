//
//  QuickPresetEditingTests.swift
//  HydroBarTests
//
//  Touches de 3 à 6 (spec Personnalisation § 3.1) : ajout d'une touche
//  d'eau au premier volume libre, plafond et plancher, rangées équilibrées.
//

import Testing
import Foundation
@testable import HydroBar

@Test func keyEditingAppendsAWaterKeyWithAnUnusedVolume() throws {
    let four = try #require(QuickPresetStorage.appendingKey(to: QuickPresetStorage.defaults))
    #expect(four.count == 4)
    #expect(four.last == QuickPreset.water(250))
    let taken = [250.0, 500, 750].map(QuickPreset.water)
    #expect(QuickPresetStorage.appendingKey(to: taken)?.last == QuickPreset.water(330))
}

@Test func keyEditingStopsAtSixDistinctKeys() {
    var keys = QuickPresetStorage.defaults
    while let next = QuickPresetStorage.appendingKey(to: keys) { keys = next }
    #expect(keys.count == QuickPresetStorage.countRange.upperBound)
    #expect(keys.map(\.ml) == [200, 500, 750, 250, 330, 150])
}

@Test func keyEditingKeepsAtLeastThreeKeys() {
    #expect(QuickPresetStorage.removingKey(at: 0, from: QuickPresetStorage.defaults) == nil)
    let coffee = QuickPreset(ml: 330, drinkID: "coffee")
    let four = QuickPresetStorage.defaults + [coffee]
    #expect(QuickPresetStorage.removingKey(at: 1, from: four) == [QuickPreset.water(200), QuickPreset.water(750), coffee])
    #expect(QuickPresetStorage.removingKey(at: 4, from: four) == nil)
    #expect(QuickPresetStorage.removingKey(at: -1, from: four) == nil)
}

@Test func keyEditingAppendKeepsTheOtherKeysAsWritten() {
    // La touche d'une boisson pas encore arrivée par la synchro reste telle quelle.
    let keys = [QuickPreset(ml: 330, drinkID: "kombucha-id"), QuickPreset.water(500), QuickPreset.water(750)]
    #expect(QuickPresetStorage.appendingKey(to: keys).map { Array($0.prefix(3)) } == keys)
}

@Test func keyLayoutKeepsOneRowUpToTheLimit() {
    #expect(QuickPresetLayout.rows(count: 3, maxPerRow: QuickPresetLayout.macMaxPerRow) == [0..<3])
    #expect(QuickPresetLayout.rows(count: 4, maxPerRow: QuickPresetLayout.phoneMaxPerRow) == [0..<4])
    #expect(QuickPresetLayout.rows(count: 0, maxPerRow: 3).isEmpty)
}

@Test func keyLayoutSplitsIntoBalancedRowsLongestFirst() {
    #expect(QuickPresetLayout.rows(count: 4, maxPerRow: 3) == [0..<2, 2..<4])
    #expect(QuickPresetLayout.rows(count: 5, maxPerRow: 3) == [0..<3, 3..<5])
    #expect(QuickPresetLayout.rows(count: 6, maxPerRow: 3) == [0..<3, 3..<6])
    #expect(QuickPresetLayout.rows(count: 5, maxPerRow: 4) == [0..<3, 3..<5])
    #expect(QuickPresetLayout.rows(count: 6, maxPerRow: 4) == [0..<3, 3..<6])
}

@Test func keyLayoutPlacesEveryKeyOnce() {
    for maxPerRow in [3, 4] {
        for count in 1...7 {
            let rows = QuickPresetLayout.rows(count: count, maxPerRow: maxPerRow)
            #expect(rows.flatMap { Array($0) } == Array(0..<count))
            #expect(rows.allSatisfy { $0.count <= maxPerRow })
        }
    }
}

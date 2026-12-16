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

// MARK: - Déplacer une touche (spec Correctifs perso § 2)

@Test func keyEditingMovesAKeyToItsNewPlace() {
    let small = QuickPreset.water(200), medium = QuickPreset.water(500), large = QuickPreset.water(750)
    let coffee = QuickPreset(ml: 330, drinkID: "coffee")
    let keys = [small, medium, coffee, large]
    #expect(QuickPresetStorage.movingKey(from: 2, to: 0, in: keys) == [coffee, small, medium, large])
    #expect(QuickPresetStorage.movingKey(from: 0, to: 3, in: keys) == [medium, coffee, large, small])
    #expect(QuickPresetStorage.movingKey(from: 1, to: 2, in: keys) == [small, coffee, medium, large])
}

@Test func keyEditingClampsMovesAtTheEnds() {
    let small = QuickPreset.water(200), medium = QuickPreset.water(500), large = QuickPreset.water(750)
    let keys = [small, medium, large]
    #expect(QuickPresetStorage.movingKey(from: 1, to: -4, in: keys) == [medium, small, large])
    #expect(QuickPresetStorage.movingKey(from: 1, to: 9, in: keys) == [small, large, medium])
    // Déjà en bout de liste : rien ne bouge.
    #expect(QuickPresetStorage.movingKey(from: 0, to: -1, in: keys) == nil)
    #expect(QuickPresetStorage.movingKey(from: 2, to: 3, in: keys) == nil)
}

@Test func keyEditingRefusesInvalidMoves() {
    let keys = QuickPresetStorage.defaults
    #expect(QuickPresetStorage.movingKey(from: 3, to: 0, in: keys) == nil)
    #expect(QuickPresetStorage.movingKey(from: -1, to: 0, in: keys) == nil)
    #expect(QuickPresetStorage.movingKey(from: 1, to: 1, in: keys) == nil)
    #expect(QuickPresetStorage.movingKey(from: 0, to: 1, in: []) == nil)
}

@Test func keyEditingMoveButtonsStopAtTheEnds() {
    #expect(!QuickPresetStorage.canMoveKey(at: 0, by: -1, count: 4))
    #expect(QuickPresetStorage.canMoveKey(at: 0, by: 1, count: 4))
    #expect(QuickPresetStorage.canMoveKey(at: 3, by: -1, count: 4))
    #expect(!QuickPresetStorage.canMoveKey(at: 3, by: 1, count: 4))
    #expect(!QuickPresetStorage.canMoveKey(at: 1, by: 0, count: 4))
    #expect(!QuickPresetStorage.canMoveKey(at: 4, by: -1, count: 4))
}

@Test func keyEditingMoveKeepsKeysAsWrittenAndInTheSyncedValue() throws {
    // La touche d'une boisson pas encore arrivée par la synchro reste telle
    // quelle ; l'ordre est celui du tableau JSON de `quickPresets`, qui va
    // tel quel au Mac, au widget et aux notifications.
    let unknown = QuickPreset(ml: 330, drinkID: "kombucha-id")
    let moved = try #require(QuickPresetStorage.movingKey(from: 3, to: 0,
                                                          in: QuickPresetStorage.defaults + [unknown]))
    #expect(moved.first == unknown)
    #expect(QuickPresetStorage.decode(QuickPresetStorage.encode(moved)) == moved)
}

@Test func keyDragTokenCarriesTheRankOnly() {
    #expect(QuickPresetDrag.index(from: QuickPresetDrag.token(for: 4)) == 4)
    #expect(QuickPresetDrag.index(from: QuickPresetDrag.token(for: 0)) == 0)
    // Un texte venu d'une autre app, déposé sur une touche, est ignoré.
    #expect(QuickPresetDrag.index(from: "4") == nil)
    #expect(QuickPresetDrag.index(from: QuickPresetDrag.prefix + "-1") == nil)
    #expect(QuickPresetDrag.index(from: QuickPresetDrag.prefix + "abc") == nil)
}

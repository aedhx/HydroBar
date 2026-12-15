//
//  WidgetKeysTests.swift
//  HydroBarTests
//
//  Boutons du widget configurable (spec Personnalisation § 6.2) : touches
//  de l'app par défaut, champs repris un par un, rangs vides sautés,
//  quantités proposées selon l'unité.
//

import Testing
import Foundation
@testable import HydroBar

private let coffee = SnapshotDrink(id: "coffee", name: "Café", symbol: "mug.fill", tintHex: 0x8b5a2b, factor: 0.8)

private func key(_ ml: Double, coffee isCoffee: Bool = false) -> SnapshotPreset {
    isCoffee
        ? SnapshotPreset(ml: ml, drinkID: "coffee", name: "Café", symbol: "mug.fill", tintHex: 0x8b5a2b, factor: 0.8)
        : SnapshotPreset.water(ml)
}

private func snapshot(keys: [SnapshotPreset]?, presetsMl: [Double]? = nil) -> HydrationSnapshot {
    HydrationSnapshot(currentMl: 0, targetMl: 2_000, unit: "cl", lastUpdated: .now, weekHistory: [],
                      presetsMl: presetsMl, presets: keys, drinks: [coffee])
}

private let six = [key(200), key(250, coffee: true), key(330), key(500), key(750), key(1_000)]

@Test func widgetKeysWithoutChoicesTakeTheAppKeys() {
    let appKeys = snapshot(keys: six)
    #expect(WidgetKeys.resolve([], snapshot: appKeys, count: WidgetKeys.smallCount) == Array(six.prefix(2)))
    #expect(WidgetKeys.resolve([], snapshot: appKeys, count: WidgetKeys.mediumCount) == Array(six.prefix(4)))
}

@Test func widgetKeysFieldsFallBackOneByOne() {
    let keys = WidgetKeys.resolve([WidgetKeyChoice(ml: 330, drinkID: nil),
                                   WidgetKeyChoice(ml: nil, drinkID: "water"),
                                   WidgetKeyChoice(ml: 150, drinkID: "coffee")],
                                  snapshot: snapshot(keys: six), count: 4)
    #expect(keys.count == 4)
    #expect(keys[0] == SnapshotPreset.water(330))   // boisson de la touche 1 : l'eau
    #expect(keys[1] == SnapshotPreset.water(250))   // quantité de la touche 2, boisson choisie
    #expect(keys[2] == key(150, coffee: true))      // boisson lue dans l'instantané
    #expect(keys[3] == six[3])                      // aucun choix : la touche 4
}

@Test func widgetKeysKeepAnUnknownDrinkForTheApp() {
    let keys = WidgetKeys.resolve([WidgetKeyChoice(ml: 250, drinkID: "gone")], snapshot: snapshot(keys: six), count: 2)
    #expect(keys.first?.drinkID == "gone")
    #expect(keys.first?.ml == 250)
    #expect(keys.first?.factor == 1)
}

@Test func widgetKeysSkipSlotsWithoutAmount() {
    let three = Array(six.prefix(3))
    #expect(WidgetKeys.resolve([], snapshot: snapshot(keys: three), count: 4).count == 3)
    let chosen = WidgetKeys.resolve([WidgetKeyChoice(), WidgetKeyChoice(), WidgetKeyChoice(),
                                     WidgetKeyChoice(ml: 400, drinkID: nil)],
                                    snapshot: snapshot(keys: three), count: 4)
    #expect(chosen.map(\.ml) == [200, 250, 330, 400])
    #expect(chosen.last == SnapshotPreset.water(400))
}

@Test func widgetKeysLimitKeepsTheThreeKeyDefault() {
    let appKeys = snapshot(keys: six)
    #expect(appKeys.widgetPresets == Array(six.prefix(3)))
    #expect(appKeys.widgetPresets(limit: 4) == Array(six.prefix(4)))
    #expect(snapshot(keys: nil, presetsMl: [150, 330, 1_000, 2_000]).widgetPresets(limit: 4).map(\.ml) == [150, 330, 1_000, 2_000])
    #expect(snapshot(keys: nil).widgetPresets(limit: 2).map(\.ml) == [200, 500])
}

@Test func widgetKeysAmountChoicesFollowTheUnit() {
    #expect(WidgetKeys.amountChoicesMl(unit: .cl, appKeys: [275, 250])
            == [100, 150, 200, 250, 275, 330, 400, 500, 750, 1_000])
    #expect(WidgetKeys.amountChoicesMl(unit: .liter, appKeys: []) == WidgetKeys.amountChoicesMl(unit: .ml, appKeys: []))
    let ounces = WidgetKeys.amountChoicesMl(unit: .oz, appKeys: [])
    #expect(ounces.count == 9)
    #expect(abs(ounces[0] - 118.294) < 0.01)   // 4 oz
}

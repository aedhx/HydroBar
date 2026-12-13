//
//  QuickPresetTests.swift
//  HydroBarTests
//
//  Touches typées (spec § 3.4) : migration de `presetsMl`, retour à l'eau
//  d'une boisson archivée, suggestions par boisson et volume, file du widget
//  avec `drinkID`, instantané du widget.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private let now = utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 12))!

private func drinks(_ ml: Double, _ drinkID: String?, count: Int) -> [IntakeEvent] {
    (0..<count).map { day in
        IntakeEvent(date: now.addingTimeInterval(-Double(day + 1) * 86_400), amountMl: ml,
                    drinkID: drinkID, factor: drinkID == nil ? nil : 0.8)
    }
}

private let waterPresets = [200.0, 500, 750].map(QuickPreset.water)

// MARK: - Stockage

@Test func legacyVolumesBecomeWaterPresets() {
    #expect(QuickPresetStorage.load(quickRaw: nil, legacyRaw: "[250, 330]")
            == [QuickPreset.water(250), QuickPreset.water(330)])
}

@Test func theNewKeyWinsOverTheLegacyOne() {
    let typed = [QuickPreset(ml: 250, drinkID: "coffee")]
    #expect(QuickPresetStorage.load(quickRaw: QuickPresetStorage.encode(typed), legacyRaw: "[500]") == typed)
}

@Test func invalidStorageFallsBackToDefaults() {
    #expect(QuickPresetStorage.load(quickRaw: "", legacyRaw: nil) == QuickPresetStorage.defaults)
    #expect(QuickPresetStorage.load(quickRaw: "[]", legacyRaw: "pas du json") == QuickPresetStorage.defaults)
    #expect(QuickPresetStorage.defaults == waterPresets)
}

@Test func aPresetOfAnArchivedOrUnknownDrinkGoesBackToWater() throws {
    var kombucha = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                      tint: DrinkPalette.amber, factor: 0.9, now: now))
    kombucha.archived = true
    let presets = [QuickPreset(ml: 330, drinkID: kombucha.id), QuickPreset(ml: 250, drinkID: "coffee"),
                   QuickPreset(ml: 400, drinkID: "gone")]
    #expect(QuickPresetStorage.resolvingArchived(presets, custom: [kombucha])
            == [.water(330), QuickPreset(ml: 250, drinkID: "coffee"), .water(400)])
}

@Test func storedPresetsAreDetectedUnderEitherKey() throws {
    let defaults = try #require(UserDefaults(suiteName: "QuickPresetTests-\(UUID().uuidString)"))
    #expect(!QuickPresetStorage.hasStored(in: defaults))
    defaults.set("[250]", forKey: QuickPresetStorage.legacyKey)
    #expect(QuickPresetStorage.hasStored(in: defaults))
}

// MARK: - Suggestions

@Test func suggestionsAreTypedByDrinkAndVolume() throws {
    let events = drinks(250, "coffee", count: 6) + drinks(500, nil, count: 4)
    let suggestion = try #require(PresetSuggestion.suggest(events: events, presets: waterPresets,
                                                           now: now, calendar: utc))
    #expect(suggestion.preset == QuickPreset(ml: 250, drinkID: "coffee"))
    #expect(suggestion.replacingIndex == 2)
}

@Test func aWaterPresetDoesNotCoverACoffeeOfTheSameVolume() {
    let events = drinks(500, "coffee", count: 6)
    let suggestion = PresetSuggestion.suggest(events: events, presets: waterPresets, now: now, calendar: utc)
    #expect(suggestion?.preset == QuickPreset(ml: 500, drinkID: "coffee"))
    #expect(PresetSuggestion.suggest(events: events, presets: [.water(200), QuickPreset(ml: 500, drinkID: "coffee")],
                                     now: now, calendar: utc) == nil)
}

@Test func dismissedTokensReadLegacyNumbersAsWater() {
    #expect(PresetSuggestion.dismissedTokens("330,coffee:250") == ["water:330", "coffee:250"])
    #expect(PresetSuggestion.suggest(events: drinks(330, nil, count: 6), presets: waterPresets, now: now,
                                     dismissed: PresetSuggestion.dismissedTokens("330"), calendar: utc) == nil)
}

// MARK: - File du widget

@Test func aPendingDrinkCarriesItsDrink() throws {
    let defaults = try #require(UserDefaults(suiteName: "QuickPresetTests-\(UUID().uuidString)"))
    let coffee = PendingDrink(date: now, amountMl: 250, drinkID: "coffee")
    defaults.set(coffee.storedValue, forKey: "value")
    #expect(PendingDrink(storedValue: defaults.object(forKey: "value")) == coffee)
    // L'ancien format, `[t, ml]`, reste de l'eau.
    defaults.set([now.timeIntervalSinceReferenceDate, 250.0], forKey: "legacy")
    #expect(PendingDrink(storedValue: defaults.object(forKey: "legacy"))?.drinkID == nil)
    #expect(PendingDrink(storedValue: [now.timeIntervalSinceReferenceDate, 250, 7] as [Any]) == nil)
}

@Test func aPendingCoffeeKeepsItsFactorInTheStore() throws {
    let store = HydrationStore(calendar: utc, now: { now })
    let event = try #require(store.addPending(PendingDrink(date: now, amountMl: 250, drinkID: "coffee"), goalMl: 2000))
    #expect(event.factor == 0.8)
    #expect(store.todayTotal == 200)
}

// MARK: - Instantané du widget

@Test func snapshotPresetsCarryTheirDrinkAndOldSnapshotsStillDecode() throws {
    #expect(SnapshotPreset.waterID == DrinkCatalog.waterID)
    let coffee = SnapshotPreset(ml: 250, drinkID: "coffee", name: "Coffee", symbol: "mug.fill",
                                tintHex: 0xa9744f, factor: 0.8)
    let typed = HydrationSnapshot(currentMl: 0, targetMl: 2000, unit: "ml", lastUpdated: now, weekHistory: [],
                                  presetsMl: [250], presets: [coffee], drinks: nil)
    #expect(typed.widgetPresets == [coffee])
    #expect(typed.asOf(now.addingTimeInterval(86_400), calendar: utc).presets == [coffee])

    let legacy = #"{"currentMl":500,"targetMl":2000,"unit":"ml","lastUpdated":0,"weekHistory":[],"presetsMl":[330]}"#
    let decoded = try JSONDecoder().decode(HydrationSnapshot.self, from: Data(legacy.utf8))
    #expect(decoded.widgetPresets == [.water(330)])
}

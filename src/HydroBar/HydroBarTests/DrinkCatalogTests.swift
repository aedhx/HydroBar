//
//  DrinkCatalogTests.swift
//  HydroBarTests
//
//  Catalogue des boissons (spec § 3.1 et § 3.2) : boissons intégrées,
//  palette, symboles disponibles sur iOS 18 et macOS 15, règles des
//  boissons perso.
//

import Testing
import Foundation
import AppKit
@testable import HydroBar

@Test func builtInsAreTheEightOfTheSpecWithWaterFirst() {
    #expect(DrinkCatalog.builtIns.map(\.id)
            == ["water", "sparkling", "tea", "coffee", "milk", "juice", "soda", "soup"])
    #expect(DrinkCatalog.water.id == DrinkCatalog.waterID)
    let allBuiltIn = DrinkCatalog.builtIns.allSatisfy { $0.isBuiltIn && !$0.archived }
    #expect(allBuiltIn)
}

@Test func builtInFactorsMatchTheSpec() {
    let factors = Dictionary(uniqueKeysWithValues: DrinkCatalog.builtIns.map { ($0.id, $0.factor) })
    #expect(factors == ["water": 1.0, "sparkling": 1.0, "tea": 0.9, "coffee": 0.8,
                        "milk": 0.9, "juice": 0.8, "soda": 0.6, "soup": 0.9])
}

@Test func thePaletteHasTenTintsAndNeverTheGoalGreen() {
    let hexes = DrinkPalette.tints.map(\.hex)
    #expect(hexes.count == 10)
    #expect(Set(hexes).count == 10)
    #expect(!hexes.contains(0x30d158))   // Brand.goal
    #expect(!hexes.contains(0x66d4cf))   // Brand.goalLight
    #expect(DrinkPalette.tint(at: 99) == DrinkPalette.tints[DrinkPalette.water])
}

/// Chaque symbole existe sur ce Mac, et la table d'Apple le date au plus tard
/// de 2024 (iOS 18.0, macOS 15.0) : les cibles de déploiement l'affichent.
@Test func everySymbolShipsWithIOS18AndMacOS15() throws {
    let url = URL(fileURLWithPath: "/System/Library/CoreServices/CoreGlyphs.bundle/Contents/Resources/name_availability.plist")
    let plist = try #require(NSDictionary(contentsOf: url) as? [String: Any])
    let years = try #require(plist["symbols"] as? [String: Any])
    let symbols = Set(DrinkCatalog.builtIns.map(\.symbol) + DrinkCatalog.customSymbols + DrinkTraits.all.map(\.symbol))
    for symbol in symbols.sorted() {
        #expect(NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil, "\(symbol) absent")
        let year = Double("\(years[symbol] ?? "9999")") ?? 9999
        #expect(year <= 2024, "\(symbol) date de \(year)")
    }
}

@Test func customSymbolsAreTwentyFourDistinctOnes() {
    #expect(DrinkCatalog.customSymbols.count == 24)
    #expect(Set(DrinkCatalog.customSymbols).count == 24)
}

@Test func aNameIsTrimmedAndLimitedToThirtyCharacters() {
    #expect(DrinkCatalog.validatedName("  Kombucha ") == "Kombucha")
    #expect(DrinkCatalog.validatedName("   ") == nil)
    #expect(DrinkCatalog.validatedName(String(repeating: "a", count: 30)) != nil)
    #expect(DrinkCatalog.validatedName(String(repeating: "a", count: 31)) == nil)
}

@Test func factorsSnapToFiveHundredthsWithinTheRange() {
    #expect(DrinkCatalog.snappedFactor(0.83) == 0.85)
    #expect(DrinkCatalog.snappedFactor(0.8) == 0.8)
    #expect(DrinkCatalog.snappedFactor(1.5) == 1.2)
    #expect(DrinkCatalog.snappedFactor(-0.3) == 0)
    #expect(DrinkCatalog.snappedFactor(.nan) == 1)
}

@Test func aNewCustomDrinkSanitizesItsInputs() throws {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let drink = try #require(DrinkCatalog.newCustom(name: " Kéfir ", symbol: "not.a.symbol",
                                                   tint: 42, factor: 0.93, now: now))
    #expect(UUID(uuidString: drink.id) != nil)
    #expect(drink.name == "Kéfir")
    #expect(drink.symbol == DrinkCatalog.customSymbols[0])
    #expect(drink.tint == DrinkPalette.water)
    #expect(drink.factor == 0.95)
    #expect(drink.modifiedAt == now)
    #expect(!drink.isBuiltIn)
    #expect(DrinkCatalog.newCustom(name: "", symbol: "leaf.fill", tint: 0, factor: 1, now: now) == nil)
}

@Test func resolvingKeepsArchivedCustomsAndFallsBackToWater() throws {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    var kombucha = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                      tint: DrinkPalette.amber, factor: 0.9, now: now))
    kombucha.archived = true
    #expect(DrinkCatalog.resolve(nil, custom: [kombucha]).id == "water")
    #expect(DrinkCatalog.resolve("coffee", custom: []).factor == 0.8)
    #expect(DrinkCatalog.resolve(kombucha.id, custom: [kombucha]) == kombucha)
    #expect(DrinkCatalog.resolve("from-a-newer-version", custom: []).id == "water")
}

@Test func visibleDrinksHideWhatIsHiddenButNeverWater() throws {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let kombucha = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                      tint: DrinkPalette.amber, factor: 0.9, now: now))
    var archived = try #require(DrinkCatalog.newCustom(name: "Old", symbol: "leaf.fill",
                                                      tint: DrinkPalette.amber, factor: 0.9, now: now))
    archived.archived = true
    let visible = DrinkCatalog.visible(custom: [kombucha, archived], hidden: ["water", "soda", "tea"])
    #expect(visible.map(\.id) == ["water", "sparkling", "coffee", "milk", "juice", "soup", kombucha.id])
    let selectable = DrinkCatalog.selectable(custom: [kombucha, archived])
    #expect(selectable.count == 9)
}

@Test func builtInNamesAreLocalizedAndCustomNamesKept() throws {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let kombucha = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                      tint: DrinkPalette.amber, factor: 0.9, now: now))
    #expect(DrinkCatalog.displayName(kombucha) == "Kombucha")
    let names = DrinkCatalog.builtIns.map(DrinkCatalog.displayName)
    #expect(names.allSatisfy { !$0.isEmpty })
    #expect(Set(names).count == 8)
}

@Test func savingAnEditorKeepsWhatChangedElsewhereAndNeverUnarchives() throws {
    let now = Date(timeIntervalSince1970: 1_790_000_000)
    let opened = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                    tint: DrinkPalette.amber, factor: 0.9, now: now))
    // Archivée sur un autre appareil pendant que l'éditeur était ouvert.
    var archived = opened
    archived.archived = true
    archived.modifiedAt = now.addingTimeInterval(60)
    #expect(DrinkCatalog.applyingEdits(to: archived, name: "Kombu", symbol: "leaf.fill",
                                       tint: 0, factor: 1, traits: []) == nil)
    #expect(DrinkCatalog.applyingEdits(to: nil, name: "Kombu", symbol: "leaf.fill", tint: 0, factor: 1, traits: []) == nil)

    // Toujours là : seuls les champs de l'éditeur changent.
    let edited = try #require(DrinkCatalog.applyingEdits(to: opened, name: "Kombu", symbol: "mug.fill",
                                                         tint: 2, factor: 0.5, traits: [.caffeinated, .sugary]))
    #expect(edited.id == opened.id)
    #expect(!edited.archived)
    #expect(edited.modifiedAt == opened.modifiedAt)
    #expect([edited.name, edited.symbol] == ["Kombu", "mug.fill"])
    #expect(edited.tint == 2 && edited.factor == 0.5)
    #expect(edited.traits == [.caffeinated, .sugary])
    let beer = DrinkCatalog.newCustom(name: "Bière", symbol: "mug.fill", tint: 2, factor: 0.9, traits: .alcoholic, now: now)
    #expect(beer?.traits == .alcoholic)
}

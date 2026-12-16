//
//  DrinkTraitsTests.swift
//  HydroBarTests
//
//  Traits des boissons (spec Défis « sans X » § 2) : fixes pour les
//  intégrées, lus par la prise, tolérants à la lecture, gardés par la
//  sauvegarde, départagés de la même façon sur tous les appareils.
//

import Testing
import Foundation
@testable import HydroBar

private let traitsDate = Date(timeIntervalSince1970: 1_790_000_000)

private func traitsCustom(_ id: String, _ traits: DrinkTraits, archived: Bool = false) -> DrinkKind {
    DrinkKind(id: id, name: id.capitalized, symbol: "leaf.fill", tint: DrinkPalette.violet, factor: 1,
              archived: archived, modifiedAt: traitsDate, traits: traits)
}

@Test func drinkTraitsOfBuiltInsAreFixed() {
    let traits = Dictionary(uniqueKeysWithValues: DrinkCatalog.builtIns.map { ($0.id, $0.traits) })
    #expect(traits == ["water": [], "sparkling": [], "tea": .caffeinated, "coffee": .caffeinated,
                       "milk": [], "juice": .sugary, "soda": .sugary, "soup": []])
    // Le soda n'est pas caféiné ; aucune boisson intégrée n'est alcoolisée.
    #expect(!DrinkCatalog.builtIns.contains { $0.traits.contains(.alcoholic) })
    #expect(DrinkTraits.all == [.caffeinated, .sugary, .alcoholic])
}

@Test func drinkTraitsAreReadFromTheIntakeDrink() {
    let beer = traitsCustom("beer", .alcoholic)
    let oldCola = traitsCustom("cola", [.caffeinated, .sugary], archived: true)
    let custom = [beer, oldCola]
    #expect(DrinkCatalog.traits(of: nil, custom: custom) == [])
    #expect(DrinkCatalog.traits(of: "coffee", custom: custom) == .caffeinated)
    #expect(DrinkCatalog.traits(of: "beer", custom: custom) == .alcoholic)
    // Archivée : ses prises passées gardent ses traits.
    #expect(DrinkCatalog.traits(of: "cola", custom: custom) == [.caffeinated, .sugary])
    // Inconnue (version plus récente) : affichée comme de l'eau, sans trait.
    #expect(DrinkCatalog.traits(of: "future", custom: custom) == [])
    #expect(DrinkCatalog.hasCustomDrink(with: .alcoholic, in: custom))
    // Seule la perso archivée est caféinée : elle ne compte pas.
    #expect(!DrinkCatalog.hasCustomDrink(with: .caffeinated, in: custom))
}

@Test func drinkTraitsReadOldFilesAndKeepUnknownBits() throws {
    let decoder = IntakeLogStore.decoder
    let body = #""id":"c1","name":"Kombucha","symbol":"leaf.fill","tint":2,"factor":0.9,"archived":false,"modifiedAt":"2026-09-15T08:00:00Z""#
    // Fichier d'avant les défis « sans X » : pas de champ, aucun trait.
    #expect(try decoder.decode(DrinkKind.self, from: Data("{\(body)}".utf8)).traits == [])
    // Un bit d'une version plus récente (8) est gardé.
    #expect(try decoder.decode(DrinkKind.self, from: Data("{\(body),\"traits\":9}".utf8)).traits
            == DrinkTraits(rawValue: 9))
    // Une valeur illisible ne fait jamais perdre la boisson.
    #expect(try decoder.decode(DrinkKind.self, from: Data("{\(body),\"traits\":\"sucre\"}".utf8)).traits == [])
    #expect(try decoder.decode(DrinkKind.self, from: Data("{\(body),\"traits\":-1}".utf8)).traits == [])
    // Sans trait, rien n'est écrit : le fichier reste celui d'avant.
    let plain = try IntakeLogStore.encoder.encode(traitsCustom("plain", []))
    #expect(String(bytes: plain, encoding: .utf8)?.contains("traits") == false)
    let tagged = traitsCustom("tagged", [.sugary, .alcoholic])
    let encoded = try IntakeLogStore.encoder.encode(tagged)
    #expect(String(bytes: encoded, encoding: .utf8)?.contains(#""traits":6"#) == true)
    #expect(try decoder.decode(DrinkKind.self, from: encoded) == tagged)
}

@Test func drinkTraitsSurviveABackup() throws {
    let beer = traitsCustom("beer", .alcoholic)
    let log = IntakeLog(events: [IntakeEvent(date: traitsDate, amountMl: 330, drinkID: beer.id, factor: 1)],
                        customDrinks: [beer, traitsCustom("plain", [])])
    let restored = try DataPortability.readBackup(DataPortability.backupJSON(from: log),
                                                  calendar: Calendar(identifier: .gregorian), defaultGoal: 2000)
    #expect(restored.customDrinks == log.customDrinks)
    #expect(restored.customDrinks.first { $0.id == "beer" }?.traits == .alcoholic)
}

@Test func drinkTraitsBreakATieTheSameWayEverywhere() {
    // Même date de modification, seuls les traits diffèrent : les deux
    // appareils gardent la même version, quel que soit l'ordre d'arrivée.
    let plain = traitsCustom("cola", [])
    let tagged = traitsCustom("cola", [.caffeinated, .sugary])
    var first = IntakeLog(customDrinks: [plain])
    first.mergeCustomDrink(tagged)
    var second = IntakeLog(customDrinks: [tagged])
    second.mergeCustomDrink(plain)
    #expect(first.customDrinks == second.customDrinks)
    #expect(first.customDrinks.first?.traits == [.caffeinated, .sugary])
}

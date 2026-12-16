//
//  DrinkTraitsSyncTests.swift
//  HydroBarTests
//
//  Les traits dans la fiche `Drink` (spec Défis « sans X » § 7) : un champ
//  seulement s'il y a des traits, même version de format, fiches anciennes
//  ou illisibles gardées, champ effacé quand on les retire, champ inconnu
//  ignoré (c'est ainsi qu'une version précédente lit `traits`).
//

import Testing
import Foundation
import CloudKit
@testable import HydroBar

private let syncDate = Date(timeIntervalSince1970: 1_790_000_000)
private let plainCola = DrinkKind(id: "cola", name: "Cola", symbol: "takeoutbag.and.cup.and.straw.fill",
                                  tint: DrinkPalette.red, factor: 0.6, archived: false, modifiedAt: syncDate)
private var taggedCola: DrinkKind {
    var drink = plainCola
    drink.traits = [.caffeinated, .sugary]
    return drink
}

@Test func drinkTraitsTravelInTheDrinkRecord() {
    // Sans trait, la fiche est celle des versions précédentes.
    #expect(SyncMapper.record(for: plainCola).fields["traits"] == nil)
    let record = SyncMapper.record(for: taggedCola)
    #expect(record.fields["traits"] == .number(3))
    // Pas de nouvelle version de format : les versions précédentes liraient
    // sinon toutes les fiches comme « plus récentes » et les ignoreraient.
    #expect(record.schema == 3)
    #expect(SyncRecordKind.drink.fieldKeys.contains("traits"))
    #expect(SyncMapper.decode(record) == .drink(taggedCola))
}

@Test func drinkTraitsMissingOrGarbledKeepTheDrink() {
    var record = SyncMapper.record(for: taggedCola)
    record.fields["traits"] = nil
    #expect(SyncMapper.decode(record) == .drink(plainCola))
    for garbled: SyncValue in [.number(-1), .number(1.5), .string("sucre"), .date(syncDate)] {
        record.fields["traits"] = garbled
        #expect(SyncMapper.decode(record) == .drink(plainCola))
    }
}

@Test func drinkTraitsClearOnTheServerAndUnknownFieldsAreIgnored() {
    let tagged = RecordCodec.encode(SyncMapper.record(for: taggedCola), onto: nil)
    #expect(tagged.object(forKey: "traits") as? Double == 3)
    #expect(RecordCodec.decode(tagged) == SyncMapper.record(for: taggedCola))
    // Retirer tous les traits efface le champ de la fiche connue.
    let cleared = RecordCodec.encode(SyncMapper.record(for: plainCola), onto: tagged)
    #expect(cleared.object(forKey: "traits") == nil)
    // Un champ que cette version ne connaît pas est ignoré, la boisson reste.
    let future = RecordCodec.encode(SyncMapper.record(for: taggedCola), onto: nil)
    future.setObject("x" as NSString, forKey: "futureField")
    #expect(RecordCodec.decode(future) == SyncMapper.record(for: taggedCola))
}

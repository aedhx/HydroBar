//
//  TodayLayoutTests.swift
//  HydroBarTests
//
//  Disposition de l'écran Aujourd'hui (spec Personnalisation § 4) : ordre
//  et visibilité des blocs, lecture tolérante (notes de fusion, § 12),
//  boisson du maintien, clés locales.
//

import Testing
import Foundation
@testable import HydroBar

@Test func todayLayoutStandardIsTodaysScreen() {
    let layout = TodayLayout.decode(nil)
    #expect(layout == .standard)
    #expect(layout.order == [.drinks, .streak, .challenge, .bonus, .log])
    #expect(TodayBlock.allCases.allSatisfy(layout.isVisible))
    #expect(layout.isStandard)
    #expect(!TodayBlock.holdButton.isMovable)
}

@Test func todayLayoutRoundTripsThroughItsString() {
    let layout = TodayLayout.standard.moving(.log, by: -4).setting(.challenge, visible: false)
    #expect(layout.order == [.log, .drinks, .streak, .challenge, .bonus])
    #expect(TodayLayout.decode(layout.encoded()) == layout)
}

@Test func todayLayoutIgnoresUnknownBlocksAndInsertsMissingOnes() {
    // Un bloc d'une autre version (« future ») est ignoré ; les blocs absents
    // reviennent juste avant le premier bloc qui les suit par défaut
    // (« bonus » avant « log », « streak » avant « challenge »), sauf
    // « drinks », premier par défaut : toujours en tête, sous l'anneau.
    let raw = #"{"hidden":["future","log"],"order":["future","log","challenge"]}"#
    let layout = TodayLayout.decode(raw)
    #expect(layout.order == [.drinks, .bonus, .log, .streak, .challenge])
    #expect(layout.hidden == [.log])
    // Des blocs manquants en tête reprennent leur place devant leur suivant.
    #expect(TodayLayout.normalized(["bonus", "log"]) == [.drinks, .streak, .challenge, .bonus, .log])
    // Une disposition enregistrée avant « drinks » le reçoit en tête, même si
    // son premier bloc n'est pas le suivant par défaut.
    #expect(TodayLayout.normalized(["log", "bonus", "challenge"]) == [.drinks, .log, .bonus, .streak, .challenge])
}

@Test func todayLayoutUnreadableValueFallsBackToStandard() {
    #expect(TodayLayout.decode("") == .standard)
    #expect(TodayLayout.decode("pas du JSON") == .standard)
    #expect(TodayLayout.decode(#"{"order":["log","log","holdButton"]}"#) == .standard)
}

@Test func todayLayoutMovesWithinBounds() {
    let standard = TodayLayout.standard
    #expect(standard.moving(.log, by: -1).order == [.drinks, .streak, .challenge, .log, .bonus])
    #expect(standard.moving(.challenge, by: 1).order == [.drinks, .streak, .bonus, .challenge, .log])
    #expect(!standard.canMove(.drinks, by: -1))
    #expect(!standard.canMove(.log, by: 1))
    #expect(standard.moving(.drinks, by: -1) == standard)
    #expect(standard.moving(.holdButton, by: 1) == standard)
}

@Test func todayLayoutHidesAndShowsBlocks() {
    let hidden = TodayLayout.standard.setting(.holdButton, visible: false).setting(.bonus, visible: false)
    #expect(!hidden.isVisible(.holdButton))
    #expect(hidden.visibleOrder == [.drinks, .streak, .challenge, .log])
    #expect(!hidden.isStandard)
    #expect(hidden.setting(.holdButton, visible: true).setting(.bonus, visible: true).isStandard)
}

@Test func todayLayoutStandardEncodesAsEmptyString() {
    #expect(TodayLayout.standard.encoded().isEmpty)
    let layout = TodayLayout.standard.setting(.holdButton, visible: false)
    #expect(layout.encoded() == #"{"hidden":["holdButton"],"order":["drinks","streak","challenge","bonus","log"]}"#)
}

@Test func todayLayoutHoldDrinkFallsBackToWater() throws {
    var kombucha = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                      tint: DrinkPalette.violet, factor: 0.9, now: .now))
    #expect(TodayLayout.holdDrinkID(nil, custom: []) == DrinkCatalog.waterID)
    #expect(TodayLayout.holdDrinkID("", custom: []) == DrinkCatalog.waterID)
    #expect(TodayLayout.holdDrinkID("coffee", custom: []) == "coffee")
    #expect(TodayLayout.holdDrinkID(kombucha.id, custom: [kombucha]) == kombucha.id)
    kombucha.archived = true
    #expect(TodayLayout.holdDrinkID(kombucha.id, custom: [kombucha]) == DrinkCatalog.waterID)
    #expect(TodayLayout.holdDrinkID("gone", custom: []) == DrinkCatalog.waterID)
}

@Test func todayLayoutKeysStayOnTheDevice() {
    #expect(TodayLayout.key == "todayLayout")
    #expect(TodayLayout.holdDrinkKey == "holdDrinkID")
    #expect(SyncedSettings.keys.isDisjoint(with: [TodayLayout.key, TodayLayout.holdDrinkKey]))
}

@Test func todayLayoutHoldChoicesAddTheHiddenCurrentDrink() throws {
    // La liste du segment « Choisir la boisson » et du mode Modifier (spec
    // Correctifs perso § 6) : les visibles, plus l'actuelle si elle est masquée.
    let water = DrinkCatalog.water
    let coffee = try #require(DrinkCatalog.builtIn("coffee"))
    let tea = try #require(DrinkCatalog.builtIn("tea"))
    #expect(TodayLayout.holdDrinkChoices(visible: [water, coffee], current: coffee).map(\.id) == ["water", "coffee"])
    #expect(TodayLayout.holdDrinkChoices(visible: [water, coffee], current: tea).map(\.id) == ["water", "coffee", "tea"])
}

@Test func todayLayoutHoldChoiceOfWaterIsStoredEmpty() {
    #expect(TodayLayout.holdDrinkRaw(forChoice: DrinkCatalog.waterID) == "")
    #expect(TodayLayout.holdDrinkRaw(forChoice: "coffee") == "coffee")
}

@Test func todayLayoutDrinksRowJoinsSavedLayoutsUnderTheRing() {
    // Une disposition enregistrée avant la ligne « Boissons du jour » (spec
    // Boissons sous l'anneau § 3) la reçoit en tête, visible, sans perdre ses choix.
    let saved = TodayLayout.decode(#"{"hidden":["bonus"],"order":["challenge","bonus","log"]}"#)
    #expect(saved.order == [.drinks, .streak, .challenge, .bonus, .log])
    #expect(saved.isVisible(.drinks))
    #expect(saved.hidden == [.bonus])
    // Masquée puis relue : elle le reste.
    let hidden = saved.setting(.drinks, visible: false)
    #expect(TodayLayout.decode(hidden.encoded()).hidden == [.bonus, .drinks])
}

@Test func todayLayoutStreakJoinsSavedLayoutsBeforeTheChallenge() {
    // Une disposition enregistrée avant la fusion de la série calme reçoit le
    // bloc « Série » juste avant la pastille du défi, visible, sans perdre ses choix.
    let saved = TodayLayout.decode(#"{"hidden":["bonus"],"order":["drinks","log","challenge","bonus"]}"#)
    #expect(saved.order == [.drinks, .log, .streak, .challenge, .bonus])
    #expect(saved.isVisible(.streak))
    #expect(saved.hidden == [.bonus])
}

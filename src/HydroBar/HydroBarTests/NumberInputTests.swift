//
//  NumberInputTests.swift
//  HydroBarTests
//
//  Lecture des nombres saisis dans les réglages. Les champs utilisaient
//  Double(String), qui ignore la locale : « 1,5 » était refusé en français.
//

import Testing
import Foundation
@testable import HydroBar

private let french = Locale(identifier: "fr_FR")
private let english = Locale(identifier: "en_US")

// MARK: - Séparateur décimal de la locale

@Test func readsTheLocaleDecimalSeparator() {
    #expect(NumberInput.parse("1,5", locale: french) == 1.5)
    #expect(NumberInput.parse("0,75", locale: french) == 0.75)
    #expect(NumberInput.parse("1.5", locale: english) == 1.5)
}

// MARK: - L'autre séparateur

@Test func readsTheOtherSeparatorAsDecimalWhenFollowedByOneOrTwoDigits() {
    // Un francophone sur un clavier anglais, et inversement.
    #expect(NumberInput.parse("1.5", locale: french) == 1.5)
    #expect(NumberInput.parse("1,5", locale: english) == 1.5)
    #expect(NumberInput.parse("12,34", locale: english) == 12.34)
}

@Test func readsTheOtherSeparatorAsGroupingWhenFollowedByThreeDigits() {
    #expect(NumberInput.parse("1.500", locale: french) == 1500)
    #expect(NumberInput.parse("1,500", locale: english) == 1500)
    #expect(NumberInput.parse("2,000,000", locale: english) == 2_000_000)
}

@Test func readsGroupingAndDecimalTogether() {
    #expect(NumberInput.parse("1.500,5", locale: french) == 1500.5)
    #expect(NumberInput.parse("1,500.5", locale: english) == 1500.5)
}

// MARK: - Espaces

@Test func ignoresSpacesUsedAsGroupingSeparators() {
    #expect(NumberInput.parse("1 500", locale: french) == 1500)
    #expect(NumberInput.parse("1\u{00A0}500", locale: french) == 1500)
    #expect(NumberInput.parse("1\u{202F}500,5", locale: french) == 1500.5)
    #expect(NumberInput.parse("  250 ", locale: english) == 250)
}

// MARK: - Rejets

@Test func rejectsEmptyAndNonNumericInput() {
    #expect(NumberInput.parse("", locale: french) == nil)
    #expect(NumberInput.parse("   ", locale: french) == nil)
    #expect(NumberInput.parse("abc", locale: english) == nil)
    #expect(NumberInput.parse("1,2,3", locale: french) == nil)
}

@Test func rejectsNonFiniteValues() {
    #expect(NumberInput.parse("inf", locale: english) == nil)
    #expect(NumberInput.parse("nan", locale: english) == nil)
}

// MARK: - Mise en forme

@Test func formatsFieldTextWithoutGroupingSoItReadsBack() throws {
    let text = NumberInput.fieldText(1500, fractionDigits: 0...0, locale: french)
    #expect(text == "1500")
    #expect(NumberInput.parse(text, locale: french) == 1500)
}

@Test func formatsFieldTextWithTheLocaleDecimalSeparator() {
    #expect(NumberInput.fieldText(1.5, fractionDigits: 0...2, locale: french) == "1,5")
    #expect(NumberInput.fieldText(0.25, fractionDigits: 0...2, locale: english) == "0.25")
    #expect(NumberInput.fieldText(2, fractionDigits: 0...2, locale: english) == "2")
}

// MARK: - Changement d'unité pendant la saisie

@Test func aTypedAmountFollowsTheUnit() {
    #expect(NumberInput.converted("2500", from: .ml, to: .cl, locale: french) == "250")
    #expect(NumberInput.converted("2,5", from: .liter, to: .ml, locale: french) == "2500")
    #expect(NumberInput.converted("2.5", from: .liter, to: .ml, locale: english) == "2500")
    #expect(NumberInput.converted("", from: .ml, to: .cl, locale: french) == nil)
    #expect(NumberInput.converted("abc", from: .ml, to: .cl, locale: french) == nil)
}

@Test func switchingUnitsAndBackDoesNotDrift() throws {
    // 1234 ml s'affiche « 1,23 L » : relu tel quel, il reviendrait à 1230.
    let liters = try #require(UnitDraft.following(nil, text: "1234", from: .ml, to: .liter, locale: french))
    #expect(liters.shown == "1,23")
    let back = try #require(UnitDraft.following(liters, text: liters.shown, from: .liter, to: .ml, locale: french))
    #expect(back.shown == "1234")
}

@Test func retypingAfterAUnitChangeStartsFromWhatWasTyped() throws {
    let liters = try #require(UnitDraft.following(nil, text: "1234", from: .ml, to: .liter, locale: french))
    let edited = try #require(UnitDraft.following(liters, text: "2", from: .liter, to: .ml, locale: french))
    #expect(edited.shown == "2000")
    #expect(UnitDraft.following(liters, text: "", from: .liter, to: .ml, locale: french) == nil)
}

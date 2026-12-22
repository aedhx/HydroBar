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

// MARK: - État du champ

/// Un champ qui montre `stored` et dans lequel on a tapé `typed`.
private func field(showing stored: String, typing typed: String) -> NumberFieldState {
    var state = NumberFieldState()
    state.show(stored)
    state.text = typed
    return state
}

private func bounds(_ ml: ClosedRange<Double>, in unit: AppUnit) -> ClosedRange<Double> {
    unit.fromMl(ml.lowerBound)...unit.fromMl(ml.upperBound)
}

private func committedMl(_ state: NumberFieldState, current: String, ml: ClosedRange<Double>,
                         unit: AppUnit) -> Double? {
    let entry = state.entry(current: current, range: bounds(ml, in: unit), unit: unit,
                            clearable: false, locale: french)
    guard case .value(let value) = entry else { return nil }
    return unit.toMl(value)
}

@Test func aConvertedEntryIsSavedAsTypedNotAsShown() throws {
    var state = field(showing: "250", typing: "125")
    state.follow(from: .ml, to: .liter, current: "0,25", locale: french)
    #expect(state.text == "0,12")
    let ml = try #require(committedMl(state, current: "0,25", ml: HydrationLimits.single, unit: .liter))
    #expect(abs(ml - 125) < 1e-9)
}

@Test func aConvertedEntryShownLikeTheStoredValueIsStillSaved() throws {
    // 120 ml enregistrés, 125 tapés : les deux s'affichent « 0,12 ».
    var state = field(showing: "120", typing: "125")
    state.follow(from: .ml, to: .liter, current: "0,12", locale: french)
    let ml = try #require(committedMl(state, current: "0,12", ml: HydrationLimits.single, unit: .liter))
    #expect(abs(ml - 125) < 1e-9)
}

@Test func aTypedBoundIsAcceptedInAnyUnit() throws {
    var goal = field(showing: "2000", typing: "200")
    goal.follow(from: .ml, to: .ozUK, current: "70,4", locale: french)
    #expect(goal.text == "7")
    let low = try #require(committedMl(goal, current: "70,4", ml: HydrationLimits.goal, unit: .ozUK))
    #expect(abs(low - 200) < 1e-9)

    var preset = field(showing: "250", typing: "5000")
    preset.follow(from: .ml, to: .oz, current: "8,5", locale: french)
    #expect(preset.text == "169,1")
    let high = try #require(committedMl(preset, current: "8,5", ml: HydrationLimits.single, unit: .oz))
    #expect(abs(high - 5_000) < 1e-9)
}

@Test func aBoundSurvivesEveryUnitRoundTrip() {
    for limit in [HydrationLimits.goal.lowerBound, HydrationLimits.goal.upperBound] {
        for unit in AppUnit.allCases {
            var state = field(showing: "1", typing: NumberInput.fieldText(limit, fractionDigits: 0...0, locale: french))
            state.follow(from: .ml, to: unit, current: "x", locale: french)
            if unit != .ml {
                #expect(committedMl(state, current: "x", ml: HydrationLimits.goal, unit: unit) != nil, "\(limit) \(unit)")
            }
        }
    }
}

@Test func aSecondUnitSwitchKeepsTheTypedAmount() throws {
    // 250 ml enregistrés, 2500 tapés : en cl le champ montre « 250 ».
    var state = field(showing: "250", typing: "2500")
    state.follow(from: .ml, to: .cl, current: "25", locale: french)
    #expect(state.text == "250")
    state.follow(from: .cl, to: .liter, current: "0,25", locale: french)
    #expect(state.text == "2,5")
    state.follow(from: .liter, to: .ml, current: "250", locale: french)
    #expect(state.text == "2500")
    let ml = try #require(committedMl(state, current: "250", ml: HydrationLimits.single, unit: .ml))
    #expect(ml == 2_500)
}

@Test func anUntouchedFieldShowsTheStoredValueInTheNewUnit() {
    var state = field(showing: "250", typing: "250")
    state.follow(from: .ml, to: .cl, current: "25", locale: french)
    #expect(state.text == "25")
    #expect(state.entry(current: "25", range: 1...500, unit: .cl, clearable: false, locale: french) == .unchanged)
}

@Test func aDecimalCommaFollowsTheUnit() {
    var state = field(showing: "1", typing: "2,5")
    state.follow(from: .liter, to: .cl, current: "100", locale: french)
    #expect(state.text == "250")
    state.follow(from: .cl, to: .liter, current: "1", locale: french)
    #expect(state.text == "2,5")
}

@Test func anEmptiedFieldStaysEmpty() {
    var state = field(showing: "250", typing: "")
    state.follow(from: .ml, to: .cl, current: "25", locale: french)
    #expect(state.text == "")
    #expect(state.entry(current: "25", range: 1...500, unit: .cl, clearable: true, locale: french) == .cleared)
    #expect(state.entry(current: "25", range: 1...500, unit: .cl, clearable: false, locale: french) == .refused)
}

@Test func anInvalidEntryGivesWayToTheStoredValue() {
    var state = field(showing: "250", typing: "abc")
    #expect(state.entry(current: "250", range: 1...5_000, unit: .ml, clearable: false, locale: french) == .refused)
    state.follow(from: .ml, to: .cl, current: "25", locale: french)
    #expect(state.text == "25")
}

@Test func anEmptiedFieldForgetsTheConvertedEntry() throws {
    // 2500 ml tapés, montrés « 250 » en cl, puis effacés avant de revenir en
    // ml : « 250 » retapé vaut 250 ml, pas la saisie oubliée.
    var state = field(showing: "300", typing: "2500")
    state.follow(from: .ml, to: .cl, current: "30", locale: french)
    #expect(state.text == "250")
    state.text = ""
    state.follow(from: .cl, to: .ml, current: "300", locale: french)
    #expect(state.text == "")
    state.text = "250"
    let ml = try #require(committedMl(state, current: "300", ml: HydrationLimits.single, unit: .ml))
    #expect(ml == 250)
}

@Test func retypingTheOldDigitsAfterAnEmptiedFieldIsAnEntry() throws {
    // 70 oz enregistrés, effacés ; l'unité passe en ml, puis « 70 » est retapé.
    var state = field(showing: "70", typing: "")
    state.follow(from: .oz, to: .ml, current: "2070", locale: french)
    #expect(state.text == "")
    #expect(state.entry(current: "2070", range: 1...5_000, unit: .ml, clearable: true, locale: french) == .cleared)
    #expect(state.entry(current: "2070", range: 1...5_000, unit: .ml, clearable: false, locale: french) == .refused)
    state.text = "70"
    #expect(state.entry(current: "2070", range: 1...5_000, unit: .ml, clearable: false, locale: french) == .value(70))
}

@Test func aFieldThatWasAlreadyEmptyIsStillUntouched() {
    // Vide au départ, tapé puis effacé : une valeur reçue d'iCloud n'est pas effacée.
    var state = field(showing: "", typing: "2500")
    state.follow(from: .ml, to: .cl, current: "", locale: french)
    state.text = ""
    state.follow(from: .cl, to: .ml, current: "300", locale: french)
    #expect(state.entry(current: "300", range: 1...5_000, unit: .ml, clearable: true, locale: french) == .unchanged)
}

@Test func aFieldOnlySelectedKeepsTheValueJustReceived() {
    // Le champ montre 250 ; iCloud apporte 300 pendant qu'il est sélectionné.
    var state = NumberFieldState()
    state.show("250")
    #expect(state.entry(current: "300", range: 1...5_000, unit: .ml, clearable: false, locale: french) == .unchanged)
    // Vide et sans valeur, il n'efface pas non plus celle qui arrive.
    state.show("")
    #expect(state.entry(current: "300", range: 1...5_000, unit: .ml, clearable: true, locale: french) == .unchanged)
}

//
//  CaffeineTests.swift
//  HydroBarTests
//
//  L'estimation de caféine d'un jour (spec Coach § A4).
//

import Foundation
import Testing
@testable import HydroBar

private let mate = DrinkKind(id: "maté", name: "Maté", symbol: "leaf.fill", tint: 0, factor: 1, archived: true,
                             modifiedAt: Date(timeIntervalSince1970: 0), traits: .caffeinated)
private let syrup = DrinkKind(id: "sirop", name: "Sirop", symbol: "drop.fill", tint: 0, factor: 1, archived: false,
                              modifiedAt: Date(timeIntervalSince1970: 0), traits: .sugary)

@Suite struct CaffeineTests {
    private func mg(_ drinkID: String?, _ ml: Double) -> Double {
        Caffeine.milligrams(drinkID: drinkID, amountMl: ml, custom: [mate, syrup])
    }

    private func estimate(_ drinks: [(String?, Double)]) -> Caffeine.DayEstimate? {
        let events = drinks.map { IntakeEvent(date: Date(timeIntervalSince1970: 1_790_000_000), amountMl: $0.1, drinkID: $0.0, factor: 0.5) }
        return Caffeine.estimate(events: events, custom: [mate, syrup])
    }

    @Test(arguments: ["coffee", "maté"])
    func anEspressoIsEightyThenItFollowsTheVolume(_ drink: String) {
        #expect(mg(drink, 30) == 80)
        #expect(mg(drink, 80) == 80)
        // Pas de baisse juste après 80 ml.
        #expect(mg(drink, 81) == 80)
        #expect(mg(drink, 150) == 80)
        #expect(abs(mg(drink, 200) - 90) < 0.001)
        #expect(abs(mg(drink, 400) - 180) < 0.001)
    }

    @Test func teaFollowsTheVolume() {
        #expect(abs(mg("tea", 200) - 44) < 0.001)
        #expect(abs(mg("tea", 50) - 11) < 0.001)
    }

    @Test func theRestHasNone() {
        for drink in [nil, "water", "soda", "juice", "sirop", "inconnue"] { #expect(mg(drink, 300) == 0) }
        for ml in [0, -200, Double.nan, .infinity] {
            #expect(mg("coffee", ml) == 0)
            #expect(mg("tea", ml) == 0)
        }
    }

    /// Le volume bu, pas la part comptée (`factor`), arrondi à la dizaine.
    @Test func aDayAddsUpAndRoundsToTen() {
        #expect(estimate([("coffee", 80), (nil, 500), ("coffee", 200), ("maté", 220)]) == .init(mg: 270, includesTea: false))
        #expect(estimate([("coffee", 80), ("tea", 200)]) == .init(mg: 120, includesTea: true))
        #expect(estimate([("tea", 200)]) == .init(mg: 40, includesTea: true))
    }

    @Test func nothingWithoutCaffeine() {
        #expect(estimate([]) == nil)
        #expect(estimate([(nil, 500), ("soda", 330), ("sirop", 200)]) == nil)
        // Une gorgée de thé : « environ 0 mg » ne dit rien.
        #expect(estimate([("tea", 20)]) == nil)
        #expect(estimate([("coffee", 80), ("tea", 0)]) == .init(mg: 80, includesTea: false))
    }

    @Test func anImportedTotalIsNotACoffee() {
        let events = [IntakeEvent(date: Date(timeIntervalSince1970: 1_790_000_000), amountMl: 1800, isAggregate: true, drinkID: "coffee")]
        #expect(Caffeine.estimate(events: events, custom: []) == nil)
    }

    @Test func theReferenceIsFourHundred() {
        #expect(Caffeine.adultReferenceMg == 400)
    }
}

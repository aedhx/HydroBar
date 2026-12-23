//
//  CoachAmountTests.swift
//  HydroBarTests
//
//  La quantité proposée par le coach (spec Coach § A2) : celle de la
//  personne, simple dans son unité, entre 100 et 300 ml.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct CoachAmountTests {
    private let start = Date(timeIntervalSince1970: 1_790_000_000)

    private func glasses(_ amounts: [Double], drinkID: String? = nil, aggregate: Bool = false) -> [IntakeEvent] {
        amounts.enumerated().map { index, ml in
            IntakeEvent(date: start.addingTimeInterval(Double(index) * 3600), amountMl: ml, isAggregate: aggregate, drinkID: drinkID)
        }
    }

    private func amount(_ events: [IntakeEvent], _ presets: [QuickPreset] = [.water(500), .water(150)], unit: AppUnit = .ml) -> Double {
        Coach.usualAmountMl(events: events, presets: presets, unit: unit)
    }

    @Test func theMostFrequentGlassWins() {
        #expect(amount(glasses([250, 250, 200])) == 250)
        #expect(amount(glasses([250, 250, 200], drinkID: "water")) == 250)
        // À égalité, la plus récente, quel que soit l'ordre reçu.
        #expect(amount(glasses([250, 200, 250, 200])) == 200)
        #expect(amount(glasses([250, 200, 250, 200]).reversed()) == 200)
    }

    @Test func onlyWaterFromOneToThreeHundredCounts() {
        #expect(amount(glasses([500, 500, 500, 300])) == 300)
        #expect(amount(glasses([99, 99, 100])) == 100)
        #expect(amount(glasses([301, 301, 99])) == 150)
        #expect(amount(glasses([250, 250], drinkID: "coffee")) == 150)
        #expect(amount(glasses([250, 250], aggregate: true)) == 150)
    }

    /// 8 oz, à une erreur d'arrondi près, est une seule quantité.
    @Test func roundingNoiseDoesNotSplitAnAmount() {
        #expect(amount(glasses([236.588, 236.588_000_1, 200]), unit: .oz) == AppUnit.oz.toMl(8))
    }

    /// « Boire 27,7 cl » devient « Boire 30 cl ».
    @Test func anOddAmountIsRoundedToFiftyMillilitres() {
        #expect(amount(glasses([277])) == 300)
        #expect(amount(glasses([262]), unit: .cl) == 250)
        #expect(amount(glasses([104]), unit: .liter) == 100)
        #expect(amount(glasses([236.588])) == 250)
        // Déjà ronde : telle quelle.
        #expect(amount(glasses([270])) == 270)
        #expect(amount(glasses([130]), unit: .cl) == 130)
    }

    @Test func aQuickKeyStaysAsItIs() {
        #expect(amount(glasses([277]), [.water(277), .water(500)]) == 277)
        #expect(amount([], [.water(277), .water(500)]) == 277)
        // La touche d'une autre boisson ne compte pas.
        #expect(amount(glasses([277]), [QuickPreset(ml: 277, drinkID: "coffee")]) == 300)
    }

    /// « 10.1 oz » dépasserait le plafond écrit dans les réglages.
    @Test func aThreeHundredMillilitreKeyStaysUnderTheCeilingInOunces() {
        for events in [glasses([300]), []] {
            #expect(amount(events, [.water(300), .water(500)], unit: .oz) == AppUnit.oz.toMl(10))
            #expect(amount(events, [.water(300), .water(500)], unit: .ozUK) == AppUnit.ozUK.toMl(10.5))
            #expect(amount(events, [.water(300), .water(500)], unit: .cl) == 300)
        }
    }

    /// Une touche aussi : la quantité ajoutée est celle que le bouton affiche, dans la plage.
    @Test func whatTheButtonShowsIsWhatItAdds() {
        for unit in AppUnit.allCases {
            let digits = unit == .liter ? 100.0 : unit == .ml ? 1 : 10
            for ml in stride(from: 100.0, through: 300, by: 0.7) {
                for events in [glasses([ml]), []] {
                    let proposed = amount(events, [.water(ml), .water(900)], unit: unit)
                    let shown = unit.fromMl(proposed) * digits
                    #expect(abs(shown - shown.rounded()) < 1e-6, "\(ml) \(unit)")
                    #expect((Coach.minAmountMl...Coach.maxAmountMl(in: unit) + 1e-6).contains(proposed), "\(ml) \(unit)")
                }
            }
        }
        // « 8.5 oz » sur la touche de 250 ml, et sur le bouton du coach.
        #expect(amount(glasses([250]), [.water(250)], unit: .oz) == AppUnit.oz.toMl(8.5))
    }

    @Test func ouncesAreRoundedToTheOunce() {
        for unit in [AppUnit.oz, .ozUK] {
            #expect(amount(glasses([unit.toMl(8.5)]), unit: unit) == unit.toMl(8.5))
            #expect(amount(glasses([unit.toMl(7.7)]), unit: unit) == unit.toMl(8))
            #expect(amount(glasses([101]), unit: unit) == unit.toMl(4))
            #expect(amount(glasses([300]), unit: unit) == unit.toMl(10))
        }
        #expect(amount(glasses([250]), unit: .oz) == AppUnit.oz.toMl(8))
    }

    /// Toujours dans la plage, et ce que le bouton affiche est ce qu'il ajoute.
    @Test func theAmountIsAlwaysSimpleAndWithinBounds() {
        for unit in AppUnit.allCases {
            let digits = unit == .liter ? 100.0 : 10.0
            for ml in stride(from: 100.0, through: 300, by: 0.7) {
                let proposed = amount(glasses([ml]), [], unit: unit)
                #expect((Coach.minAmountMl...Coach.maxAmountMl).contains(proposed), "\(ml) \(unit)")
                let shown = unit.fromMl(proposed) * digits
                #expect(abs(shown - shown.rounded()) < 1e-6, "\(ml) \(unit)")
            }
        }
    }

    /// Le plafond écrit dans les réglages : rond dans l'unité, jamais sous une quantité proposée.
    @Test func theCeilingIsRoundInEveryUnit() {
        let english = Locale(identifier: "en_US")
        let shown = AppUnit.allCases.map { $0.format(ml: Coach.maxAmountMl(in: $0), locale: english) }
        #expect(shown == ["300 ml", "30 cl", "0.3 L", "10 oz", "10.5 oz"])
        for unit in AppUnit.allCases {
            #expect(Coach.maxAmountMl(in: unit) <= Coach.maxAmountMl)
            for ml in stride(from: 100.0, through: 300, by: 0.7) {
                #expect(amount(glasses([ml]), [], unit: unit) <= Coach.maxAmountMl(in: unit) + 1e-6, "\(ml) \(unit)")
            }
        }
    }

    @Test func otherwiseTheSmallestWaterPresetWithinBounds() {
        #expect(amount([]) == 150)
        #expect(amount([], [.water(500), .water(750)]) == 300)
        #expect(amount([], [.water(50), .water(200)]) == 100)
        #expect(amount([], [QuickPreset(ml: 120, drinkID: "coffee"), .water(200)]) == 200)
        #expect(amount([], [QuickPreset(ml: 120, drinkID: "coffee")]) == 250)
        #expect(amount([], []) == 250)
        #expect(amount([], [.water(.nan), .water(-5)]) == 250)
    }
}

//
//  Caffeine.swift
//  HydroBar
//
//  La caféine d'un jour, estimée (spec Coach § A4) : un ordre de grandeur, à
//  côté du repère européen, jamais un reproche. Sur le volume bu, pas sur la
//  part comptée. Pur.
//

import Foundation

enum Caffeine {
    /// Repère de l'EFSA pour un adulte, par jour.
    static let adultReferenceMg = 400.0

    /// Un café court fait 80 mg quel que soit son volume ; au-delà, on suit le volume.
    static let espressoMg = 80.0
    private static let coffeeMgPerMl = 0.45, teaMgPerMl = 0.22
    private static let teaID = "tea"

    struct DayEstimate: Equatable {
        let mg: Double
        /// Thé et infusions partagent une boisson : la valeur est alors un maximum.
        let includesTea: Bool
    }

    /// Un café, ou une boisson perso caféinée ; le thé non.
    static func isCoffeeLike(_ drinkID: String?, custom: [DrinkKind]) -> Bool {
        drinkID != teaID && DrinkCatalog.traits(of: drinkID, custom: custom).contains(.caffeinated)
    }

    static func milligrams(drinkID: String?, amountMl: Double, custom: [DrinkKind]) -> Double {
        guard amountMl.isFinite, amountMl > 0 else { return 0 }
        if drinkID == teaID { return teaMgPerMl * amountMl }
        // `max` couvre aussi les 80 premiers millilitres, sans marche ensuite.
        return isCoffeeLike(drinkID, custom: custom) ? max(espressoMg, coffeeMgPerMl * amountMl) : 0
    }

    /// La somme de ces prises, sans arrondi.
    static func totalMg(events: [IntakeEvent], custom: [DrinkKind]) -> Double {
        events.reduce(0) { sum, event in
            event.isAggregate ? sum : sum + milligrams(drinkID: event.drinkID, amountMl: event.amountMl, custom: custom)
        }
    }

    /// Les prises d'une journée. `nil` sans boisson caféinée, ou si le total
    /// s'arrondit à zéro (une gorgée de thé). Arrondi à la dizaine.
    static func estimate(events: [IntakeEvent], custom: [DrinkKind]) -> DayEstimate? {
        let rounded = (totalMg(events: events, custom: custom) / 10).rounded() * 10
        guard rounded > 0 else { return nil }
        let teas = events.filter { $0.drinkID == teaID }
        return DayEstimate(mg: rounded, includesTea: totalMg(events: teas, custom: custom) > 0)
    }
}

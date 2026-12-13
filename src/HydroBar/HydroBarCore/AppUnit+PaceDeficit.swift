//
//  AppUnit+PaceDeficit.swift
//  HydroBar
//
//  Arrondi du retard affiché dans la légende d'Aujourd'hui sur iPhone.
//  Logique pure : la légende partagée du Mac n'y touche pas.
//

import Foundation

extension AppUnit {
    /// Pas naturel d'un retard affiché, en unités : 10 ml, 1 cl, 0,1 L, 1 oz.
    private var paceDeficitStep: Double {
        switch self {
        case .ml:         return 10
        case .cl:         return 1
        case .liter:      return 0.1
        case .oz, .ozUK:  return 1
        }
    }

    /// Retard arrondi au pas de l'unité (« 59,9 cl » devient « 60 cl »), en
    /// millilitres. Jamais moins d'un pas : un retard réel ne s'affiche pas
    /// « 0 ».
    func roundedForPaceDeficit(ml: Double) -> Double {
        let steps = max(1, (fromMl(ml) / paceDeficitStep).rounded())
        return steps * (paceDeficitStep * millilitersPerUnit)
    }
}

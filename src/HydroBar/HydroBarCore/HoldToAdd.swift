//
//  HoldToAdd.swift
//  HydroBarCore
//
//  Rythme du « Maintenir pour ajouter », partagé par l'iPhone. Le Mac garde
//  ses propres constantes, de mêmes valeurs (MainView).
//

import Foundation

enum HoldToAdd {
    /// 10 ml toutes les 50 ms : 200 ml par seconde (AUDIT § P2-3).
    static let gulpMl: Double = 10
    static let tickInterval: TimeInterval = 0.05
    /// Le bouton est plein à 750 ml, la taille d'une grande bouteille.
    static let fullFillMl: Double = 750
    /// Un retour haptique tous les 100 ml.
    static let hapticStepMl: Double = 100

    /// Nombre de paliers franchis en passant de `previous` à `current`.
    static func stepsCrossed(from previous: Double, to current: Double, step: Double = hapticStepMl) -> Int {
        guard step > 0, current > previous else { return 0 }
        return Int((current / step).rounded(.down)) - Int((previous / step).rounded(.down))
    }
}

//
//  HoldToAdd.swift
//  HydroBarCore
//
//  Rythme et plafond du « Maintenir pour ajouter », partagés par l'iPhone
//  et le Mac.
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
    /// Un maintien s'arrête là : au-delà, c'est un doigt oublié, pas un verre.
    static let sessionLimitMl: Double = 2_000

    static func poured(from total: Double, adding ml: Double) -> Double {
        min(total + max(ml, 0), sessionLimitMl)
    }

    /// Nombre de paliers franchis en passant de `previous` à `current`.
    static func stepsCrossed(from previous: Double, to current: Double, step: Double = hapticStepMl) -> Int {
        guard step > 0, current > previous else { return 0 }
        return Int((current / step).rounded(.down)) - Int((previous / step).rounded(.down))
    }
}

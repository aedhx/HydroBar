//
//  RingFill.swift
//  HydroBar
//
//  Ce que l'anneau d'eau de l'iPhone dessine pour une progression donnée
//  (total du jour / objectif) : l'arc, sur deux tours au plus comme sur le
//  site, et la hauteur de l'eau dans le trou, plafonnée à plein. L'état commun
//  aux deux anneaux, Verre et Feutrine, est ici aussi : le widget compile ce fichier.
//

import Foundation

/// Tout ce que l'anneau affiche. Les valeurs sont déjà calculées et amorties
/// par l'appelant (LiveWaterRing sur l'écran Aujourd'hui, le widget à plat).
struct WaterRingState: Equatable {
    /// Total du jour / objectif ; peut dépasser 1 (second tour).
    var progress: Double
    /// Où l'on devrait être à cette heure, 0…1 ; nil sans allure.
    var paceFraction: Double?
    /// Inclinaison de la surface de l'eau, en radians, déjà amortie.
    var tiltRadians: Double
    /// Phase de l'ondulation, en radians ; avance avec le temps.
    var wavePhase: Double
    var isGoalReached: Bool
    /// Petites bulles qui montent dans l'eau (« Maintenir pour ajouter »).
    var bubbles: Bool
    /// Hauteur des vagues : 1 au calme, jusqu'à 2,5 après une secousse
    /// (spec Sensations § 3.3). 1 par défaut : widget et onboarding plats.
    var waveAmplitudeScale: Double = 1

    /// Le pourcentage du centre, lu sur la progression animée et borné du côté de
    /// l'arrivée : le ressort de l'eau dépasse un instant sa cible, pas le texte.
    func percentText(within bounds: ClosedRange<Double>?) -> String {
        let shown = bounds.map { min(max(progress, $0.lowerBound), $0.upperBound) } ?? progress
        return "\(ProgressPercent.whole(shown))%"
    }
}

enum RingFill {
    /// Fractions des deux tours de l'arc, chacune dans [0, 1].
    static func arcFractions(progress: Double) -> (first: Double, second: Double) {
        let value = sanitized(progress)
        return (min(value, 1), min(max(value - 1, 0), 1))
    }

    /// Hauteur de l'eau dans le trou de l'anneau : 0 vide, 1 plein.
    static func waterLevel(progress: Double) -> Double {
        min(sanitized(progress), 1)
    }

    private static func sanitized(_ progress: Double) -> Double {
        progress.isFinite ? max(progress, 0) : 0
    }
}

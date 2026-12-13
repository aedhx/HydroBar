//
//  RingFill.swift
//  HydroBar
//
//  Ce que l'anneau d'eau de l'iPhone dessine pour une progression donnée
//  (total du jour / objectif) : l'arc, sur deux tours au plus comme sur le
//  site, et la hauteur de l'eau dans le trou, plafonnée à plein.
//

import Foundation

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

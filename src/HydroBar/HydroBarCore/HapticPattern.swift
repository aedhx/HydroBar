//
//  HapticPattern.swift
//  HydroBar
//
//  Un motif haptique décrit comme des données (spec Sensations § 2) :
//  l'iPhone le traduit en CHHapticPattern, les tests vérifient sa forme.
//

import Foundation

/// Un événement d'un motif : un tap (transitoire) ou une vibration tenue
/// (continu). Force et netteté dans 0…1, temps en secondes.
struct HapticEvent: Equatable {
    enum Kind: Equatable { case transient, continuous }

    var kind: Kind
    var time: Double
    /// 0 pour un transitoire.
    var duration: Double
    var intensity: Double
    var sharpness: Double

    static func transient(at time: Double, intensity: Double, sharpness: Double) -> HapticEvent {
        HapticEvent(kind: .transient, time: max(time, 0), duration: 0,
                    intensity: unit(intensity), sharpness: unit(sharpness))
    }

    static func continuous(at time: Double, duration: Double, intensity: Double, sharpness: Double) -> HapticEvent {
        HapticEvent(kind: .continuous, time: max(time, 0), duration: max(duration, 0),
                    intensity: unit(intensity), sharpness: unit(sharpness))
    }

    private static func unit(_ value: Double) -> Double { value.unitClamped }
}

extension Double {
    /// La valeur bornée à 0…1 ; 0 si elle n'est pas finie.
    var unitClamped: Double { isFinite ? min(max(self, 0), 1) : 0 }
}

/// Un point de la courbe de force : un multiplicateur 0…1 appliqué aux
/// continus du motif à partir de `time`.
struct HapticCurvePoint: Equatable {
    var time: Double
    var value: Double
}

struct HapticPattern: Equatable {
    /// Nom lisible, pour le journal de debug (`-HBHaptics log`).
    let name: String
    /// Triés par temps.
    var events: [HapticEvent]
    var intensityCurve: [HapticCurvePoint] = []

    /// Fin du dernier événement, en secondes.
    var duration: Double {
        events.map { $0.time + $0.duration }.max() ?? 0
    }
}

//
//  HapticSettings.swift
//  HydroBar
//
//  Les deux interrupteurs de vibrations de l'iPhone (spec Sensations § 7) :
//  propres à l'appareil, jamais synchronisés, activés par défaut.
//

import Foundation

enum HapticSettings {
    /// « Vibrations » : coupe tout.
    static let enabledKey = "hapticsEnabled"
    /// « Sentir l'eau » : coupe la texture et les chocs de l'eau.
    static let waterKey = "waterHapticsEnabled"
    static let keys: Set<String> = [enabledKey, waterKey]

    /// Absent : vrai.
    static func isEnabled(_ defaults: UserDefaults) -> Bool {
        defaults.object(forKey: enabledKey) as? Bool ?? true
    }

    /// Faux dès que « Vibrations » est coupé.
    static func isWaterEnabled(_ defaults: UserDefaults) -> Bool {
        isEnabled(defaults) && (defaults.object(forKey: waterKey) as? Bool ?? true)
    }
}

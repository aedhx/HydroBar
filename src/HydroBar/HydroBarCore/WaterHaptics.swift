//
//  WaterHaptics.swift
//  HydroBar
//
//  L'eau de l'anneau sous la main (spec Sensations § 5.1) : quand la
//  texture continue démarre, se met à jour ou s'arrête, et quand un choc
//  contre le bord se fait sentir. Pur : l'iPhone applique la sortie.
//

import Foundation

struct WaterHaptics: Equatable {
    /// Hystérésis : la texture démarre au-dessus de `startEnergy` et ne
    /// s'arrête que sous `stopEnergy`.
    static let startEnergy = 0.08
    static let stopEnergy = 0.03
    static let maxIntensity = 0.35
    /// Au plus 30 mises à jour par seconde.
    static let updateInterval = 1.0 / 30
    /// Au plus un choc toutes les 120 ms.
    static let knockInterval = 0.12

    enum Texture: Equatable {
        case none
        case start(intensity: Double, sharpness: Double)
        case update(intensity: Double, sharpness: Double)
        case stop
    }

    struct Output: Equatable {
        var texture: Texture
        var knock: HapticPattern?
    }

    private(set) var isPlaying = false
    private var lastUpdate = -Double.infinity
    private var lastKnock = -Double.infinity

    static func textureIntensity(energy: Double) -> Double {
        maxIntensity * unit(energy)
    }

    static func textureSharpness(energy: Double) -> Double {
        0.1 + 0.2 * unit(energy)
    }

    /// Une image de l'eau : `energy` (0…1), le choc du pas s'il y en a un,
    /// `now` en secondes (horloge monotone de l'appelant).
    mutating func update(energy: Double, impact: Double?, now: Double) -> Output {
        let level = Self.unit(energy)
        let intensity = Self.textureIntensity(energy: level)
        let sharpness = Self.textureSharpness(energy: level)
        var texture = Texture.none
        if !isPlaying, level > Self.startEnergy {
            isPlaying = true
            lastUpdate = now
            texture = .start(intensity: intensity, sharpness: sharpness)
        } else if isPlaying, level < Self.stopEnergy {
            isPlaying = false
            texture = .stop
        } else if isPlaying, now - lastUpdate >= Self.updateInterval {
            lastUpdate = now
            texture = .update(intensity: intensity, sharpness: sharpness)
        }
        var knock: HapticPattern?
        if let impact, now - lastKnock >= Self.knockInterval {
            lastKnock = now
            knock = HapticPatterns.waterKnock(strength: impact)
        }
        return Output(texture: texture, knock: knock)
    }

    /// L'eau s'arrête (pause, écran couvert) : renvoie vrai si la texture
    /// jouait et doit être coupée.
    mutating func reset() -> Bool {
        defer {
            isPlaying = false
            lastUpdate = -.infinity
        }
        return isPlaying
    }

    private static func unit(_ value: Double) -> Double {
        value.isFinite ? min(max(value, 0), 1) : 0
    }
}

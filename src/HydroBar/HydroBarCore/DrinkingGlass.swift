//
//  DrinkingGlass.swift
//  HydroBar
//
//  Le verre caché « Cul sec ! » (spec Sensations § 6) : un clin d'œil aux
//  premières apps où l'on « buvait » en penchant le téléphone. Notre verre,
//  de l'eau. Pur : l'écran lui donne la gravité et le temps.
//

import Foundation

struct DrinkingGlass: Equatable {
    /// Ce que « Ajouter » compte dans la journée : un verre d'eau de 25 cl.
    static let volumeMl = 250.0
    /// Sous cette bascule, rien ne coule.
    static let pourAngle = 60.0 * .pi / 180
    /// Au-delà de `pourAngle`, ces 30° mènent au débit 1.
    static let fullFlowSpan = 30.0 * .pi / 180
    static let maxFlow = 1.5
    /// Part du verre bue par seconde au débit 1 : un verre plein en 4 s.
    static let drainPerSecond = 0.25
    /// Une gorgée (VoiceOver, ou un tap sans capteur).
    static let sipFraction = 0.25
    /// La surface du verre peut pencher jusqu'à l'horizontale du téléphone.
    static let surfaceLimit = Double.pi / 2
    /// Gravité z sous laquelle l'écran regarde le ciel : on ne boit pas.
    static let screenUpGravity = -0.7

    /// 1 plein, 0 vide.
    private(set) var level = 1.0

    var isEmpty: Bool { level <= 0 }

    /// La bascule : angle entre l'axe long du téléphone et la verticale
    /// (0 debout, π/2 couché), dans toutes les directions. nil quand l'écran
    /// regarde le ciel : un téléphone posé sur la table ne boit pas.
    static func lean(gravityY: Double, gravityZ: Double) -> Double? {
        guard gravityY.isFinite, gravityZ.isFinite, gravityZ >= screenUpGravity else { return nil }
        return acos(min(max(-gravityY, -1), 1))
    }

    /// Le débit pour une bascule : 0 sous 60°, puis croissant, plafonné à 1,5.
    static func flow(lean: Double) -> Double {
        guard lean.isFinite, lean > pourAngle else { return 0 }
        return min((lean - pourAngle) / fullFlowSpan, maxFlow)
    }

    /// L'angle de la surface dans le plan de l'écran : l'eau reste
    /// horizontale, jusqu'à π/2. Même pondération à plat que
    /// `SloshPhysics.tiltTarget`. Au-delà de l'horizontale du téléphone
    /// (gravité y positive, le haut penche vers le bas), le côté n'est plus
    /// qu'un bruit de capteur : le poids fond jusqu'à 0 et la surface se
    /// pose à plat au lieu de basculer d'un bord à l'autre.
    static func surfaceTarget(gravityX: Double, gravityY: Double) -> Double {
        guard gravityX.isFinite, gravityY.isFinite else { return 0 }
        let length = hypot(gravityX, gravityY)
        guard length >= SloshPhysics.flatGravity else { return 0 }
        let weight = min((length - SloshPhysics.flatGravity) / (SloshPhysics.fullGravity - SloshPhysics.flatGravity), 1)
        let pastHorizontal = 1 - min(max(gravityY / SloshPhysics.flatGravity, 0), 1)
        let angle = min(max(atan2(gravityX, -gravityY), -surfaceLimit), surfaceLimit)
        return angle * weight * pastHorizontal
    }

    /// Boit pendant `dt` à cette bascule ; vrai quand ce pas vide le verre.
    mutating func drink(lean: Double, dt: Double) -> Bool {
        guard !isEmpty, dt.isFinite, dt > 0 else { return false }
        let flow = Self.flow(lean: lean)
        guard flow > 0 else { return false }
        level = max(0, level - Self.drainPerSecond * flow * dt)
        return isEmpty
    }

    /// Une gorgée ; vrai quand elle vide le verre.
    mutating func sip() -> Bool {
        guard !isEmpty else { return false }
        level = max(0, level - Self.sipFraction)
        if level < 1e-9 { level = 0 }
        return isEmpty
    }

    mutating func refill() {
        level = 1
    }
}

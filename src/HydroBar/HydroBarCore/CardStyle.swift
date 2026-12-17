//
//  CardStyle.swift
//  HydroBar
//
//  Le style des cartes (spec 2026-12-17 § 3) : Vitre, Liquide, Plein ou
//  Contour. Le choix reste sur l'appareil : sa clé n'entre pas dans
//  `SyncedSettings.registry`. Le style effectif tient compte de
//  « Réduire la transparence » (toujours Plein) et de l'absence de Liquid
//  Glass (Liquide retombe sur Vitre).
//

import Foundation

enum CardStyle: String, CaseIterable {
    case glass, liquid, solid, outline

    static let storageKey = "cardStyle"
    /// Clé lue en Debug avant la valeur stockée (argument de lancement `-HBCardStyle`).
    static let debugKey = "HBCardStyle"

    static func effective(stored: String?, reduceTransparency: Bool, supportsLiquidGlass: Bool) -> CardStyle {
        if reduceTransparency { return .solid }
        let style = stored.flatMap(CardStyle.init(rawValue:)) ?? .glass
        if style == .liquid && !supportsLiquidGlass { return .glass }
        return style
    }

    /// Le style à montrer comme choisi dans le réglage : comme `effective`
    /// sans « Réduire la transparence », pour que le choix de l'utilisateur
    /// reste visible pendant que le pied de page explique la substitution.
    static func selectable(stored: String?, supportsLiquidGlass: Bool) -> CardStyle {
        effective(stored: stored, reduceTransparency: false, supportsLiquidGlass: supportsLiquidGlass)
    }

    static func available(supportsLiquidGlass: Bool) -> [CardStyle] {
        allCases.filter { $0 != .liquid || supportsLiquidGlass }
    }
}

/// Niveau d'une surface : carte, plaque (la plus en relief) ou pastille.
enum SurfaceLevel { case card, plate, pill }

/// Teinte d'une surface.
enum SurfaceTint { case neutral, deep, goal, raised }

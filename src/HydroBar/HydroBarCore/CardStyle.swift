//
//  CardStyle.swift
//  HydroBar
//
//  Le style des cartes (spec 2026-12-17 § 3) : Vitre, Liquide, Plein ou
//  Contour. Le choix reste sur l'appareil : sa clé n'entre pas dans
//  `SyncedSettings.registry`. Le style effectif tient compte de
//  « Réduire la transparence » (toujours Plein) et de l'absence de Liquid
//  Glass (Liquide retombe sur Vitre). Sous le thème Feutrine, les surfaces
//  sont en feutrine : ce style-là ne se choisit pas ici (spec 2026-12-24 § 1).
//

import Foundation

enum CardStyle: String, CaseIterable {
    case glass, liquid, solid, outline
    /// Les surfaces du thème Feutrine : jamais enregistré ni proposé.
    case felt

    static let storageKey = "cardStyle"
    /// Clé lue en Debug avant la valeur stockée (argument de lancement `-HBCardStyle`).
    static let debugKey = "HBCardStyle"

    /// La feutrine est opaque : « Réduire la transparence » ne la change pas.
    static func effective(stored: String?, theme: AppTheme, reduceTransparency: Bool, supportsLiquidGlass: Bool) -> CardStyle {
        if theme == .felt { return .felt }
        if reduceTransparency { return .solid }
        let style = stored.flatMap(CardStyle.init(rawValue:)) ?? .glass
        return available(supportsLiquidGlass: supportsLiquidGlass).contains(style) ? style : .glass
    }

    /// Le style à montrer comme choisi dans le réglage : comme `effective`
    /// sans « Réduire la transparence », pour que le choix de l'utilisateur
    /// reste visible pendant que le pied de page explique la substitution.
    static func selectable(stored: String?, supportsLiquidGlass: Bool) -> CardStyle {
        effective(stored: stored, theme: .glass, reduceTransparency: false, supportsLiquidGlass: supportsLiquidGlass)
    }

    static func available(supportsLiquidGlass: Bool) -> [CardStyle] {
        allCases.filter { $0 != .felt && ($0 != .liquid || supportsLiquidGlass) }
    }
}

/// Niveau d'une surface : carte, plaque (la plus en relief) ou pastille.
enum SurfaceLevel { case card, plate, pill }

/// Teinte d'une surface.
enum SurfaceTint { case neutral, deep, goal, raised }

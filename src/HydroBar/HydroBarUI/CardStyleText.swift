//
//  CardStyleText.swift
//  HydroBarUI
//
//  Les libellés du réglage « Apparence », partagés par l'iPhone et le Mac
//  (spec 2026-12-17 § 5).
//

import Foundation

enum ThemeText {
    static let title = String(localized: "Theme", comment: "Appearance settings section: the look of the whole app, Glass or Felt")

    static func name(_ theme: AppTheme) -> String {
        switch theme {
        case .glass: String(localized: "theme.glass", defaultValue: "Glass", comment: "Theme name: the dark frosted glass look of the whole app")
        case .felt: String(localized: "theme.felt", defaultValue: "Felt", comment: "Theme name: cut and sewn felt fabric")
        }
    }

    static let footer = String(localized: "On this device only. Felt follows light and dark mode.",
                               comment: "Appearance settings, under the theme choice; Felt is a theme name")
}

enum CardStyleText {
    static func name(_ style: CardStyle) -> String {
        switch style {
        case .glass: String(localized: "Glass", comment: "Card style name: translucent frosted glass")
        case .liquid: String(localized: "Liquid", comment: "Card style name: Liquid Glass (iOS 26)")
        case .solid: String(localized: "Solid", comment: "Card style name: opaque flat fill")
        // Jamais affiché : `CardStyle.available` ne le propose pas.
        case .felt: "Felt"
        case .outline: String(localized: "Outline", comment: "Card style name: light veil with a crisp outline")
        }
    }

    static let reducedTransparencyFooter = String(
        localized: "Reduce Transparency is on: the Solid style applies.",
        comment: "Appearance settings footer shown when the system Reduce Transparency option forces the Solid card style")
}

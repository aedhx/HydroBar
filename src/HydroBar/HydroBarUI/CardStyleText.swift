//
//  CardStyleText.swift
//  HydroBarUI
//
//  Les libellés du réglage « Apparence », partagés par l'iPhone et le Mac
//  (spec 2026-12-17 § 5).
//

import Foundation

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

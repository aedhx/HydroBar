//
//  DashboardTextWidth.swift
//  HydroBar
//
//  Largeur réelle des petits textes du tableau de bord, à la taille choisie
//  par l'utilisateur : elle décide lesquels ont la place de s'afficher. Compter
//  les lettres ne suffit pas, un caractère japonais en vaut presque deux.
//

import SwiftUI

enum DashboardTextWidth {
    /// Les dates et les quantités sous le graphique Volume.
    static func axis(_ text: String, _ size: DynamicTypeSize) -> CGFloat {
        #if os(iOS)
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size))
        return width(text, UIFont.preferredFont(forTextStyle: .caption2, compatibleWith: traits))
        #else
        return width(text, NSFont.preferredFont(forTextStyle: .caption1))
        #endif
    }

    /// Les noms des mois du calendrier (`StatsFont.footnote`, `Theme.Font.footnote`).
    static func footnote(_ text: String, _ size: DynamicTypeSize) -> CGFloat {
        #if os(iOS)
        return width(text, StatsFont.footnoteUIFont(size))
        #else
        return width(text, NSFont.systemFont(ofSize: 10))
        #endif
    }

    #if os(iOS)
    typealias PlatformFont = UIFont
    #else
    typealias PlatformFont = NSFont
    #endif

    static func width(_ text: String, _ font: PlatformFont) -> CGFloat {
        ceil((text as NSString).size(withAttributes: [.font: font]).width)
    }
}

//
//  BrandPalette.swift
//  HydroBarBrand
//
//  Les couleurs, dégradés et courbes du site (§ 3 de la spec).
//

import SwiftUI

enum Brand {
    static let water = Color(red: 10 / 255, green: 132 / 255, blue: 1)                     // #0a84ff
    static let waterLight = Color(red: 100 / 255, green: 210 / 255, blue: 1)               // #64d2ff
    static let goal = Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255)               // #30d158
    static let goalLight = Color(red: 102 / 255, green: 212 / 255, blue: 207 / 255)        // #66d4cf
    static let action = Color(red: 0, green: 104 / 255, blue: 214 / 255)                   // #0068d6
    static let actionPressed = Color(red: 0, green: 94 / 255, blue: 194 / 255)             // #005ec2
    static let waterTint = water.opacity(0.25)
    static let waterTintStrong = water.opacity(0.4)
    static let track = Color(red: 142 / 255, green: 142 / 255, blue: 147 / 255).opacity(0.3)
    static let matDark = Color(red: 24 / 255, green: 26 / 255, blue: 33 / 255).opacity(0.62)
    static let matDeep = Color(red: 14 / 255, green: 16 / 255, blue: 22 / 255).opacity(0.72)
    static let matGoal = Color(red: 14 / 255, green: 40 / 255, blue: 30 / 255).opacity(0.66)
    static let plate = Color(red: 48 / 255, green: 50 / 255, blue: 60 / 255).opacity(0.66)
    static let glassControl = Color.white.opacity(0.14)
    static let labelOnDark = Color.white
    static let labelOnDark2 = Color(red: 201 / 255, green: 214 / 255, blue: 238 / 255)     // #c9d6ee
    static let recapDeep = Color(red: 0, green: 88 / 255, blue: 196 / 255)                 // #0058c4
    static let recapBright = Color(red: 10 / 255, green: 108 / 255, blue: 214 / 255)       // #0a6cd6
    static let fill = Color(red: 120 / 255, green: 120 / 255, blue: 128 / 255).opacity(0.32)

    static let waterGradient = LinearGradient(colors: [water, waterLight], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let goalGradient = LinearGradient(colors: [goal, goalLight], startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Courbe des transitions du site, cubic-bezier(.16, 1, .3, 1).
    static func uiCurve(_ duration: Double) -> Animation { .timingCurve(0.16, 1, 0.3, 1, duration: duration) }
    /// Ressort des objets de l'app : l'eau, la pastille ✓, une touche.
    static let springy = Animation.spring(response: 0.45, dampingFraction: 0.72)
}

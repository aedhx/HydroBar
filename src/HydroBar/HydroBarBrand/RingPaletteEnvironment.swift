//
//  RingPaletteEnvironment.swift
//  HydroBarBrand
//
//  La teinte de l'anneau et de l'eau (pack Soutien, spec § 5.1), passée par
//  l'environnement. Par défaut : Océan, identique aux constantes `Brand`.
//

import SwiftUI

struct RingColors: Equatable {
    let water: Color, waterLight: Color, goal: Color, goalLight: Color
    let waterLap2: Color, goalLap2: Color
    var waterGradient: LinearGradient { LinearGradient(colors: [water, waterLight], startPoint: .topLeading, endPoint: .bottomTrailing) }
    var goalGradient: LinearGradient { LinearGradient(colors: [goal, goalLight], startPoint: .topLeading, endPoint: .bottomTrailing) }

    init(_ theme: RingTheme) {
        if theme == .ocean {
            water = Brand.water; waterLight = Brand.waterLight; goal = Brand.goal; goalLight = Brand.goalLight
            waterLap2 = Brand.waterLap2; goalLap2 = Brand.goalLap2
            return
        }
        let p = theme.palette
        water = Color(ringHex: p.water); waterLight = Color(ringHex: p.waterLight)
        goal = Color(ringHex: p.goal); goalLight = Color(ringHex: p.goalLight)
        waterLap2 = Color(ringHex: p.water, scale: 0.6); goalLap2 = Color(ringHex: p.goal, scale: 0.65)
    }
}

private struct RingColorsKey: EnvironmentKey { static let defaultValue = RingColors(.ocean) }

private struct WaterOpacityKey: EnvironmentKey { static let defaultValue = 1.0 }

extension EnvironmentValues {
    /// Opacité du trou de l'anneau et de son eau. Le widget en rendu teinté la
    /// baisse : sans couleurs, c'est elle qui détache le pourcentage de l'eau.
    var waterOpacity: Double {
        get { self[WaterOpacityKey.self] }
        set { self[WaterOpacityKey.self] = newValue }
    }

    var ringColors: RingColors {
        get { self[RingColorsKey.self] }
        set { self[RingColorsKey.self] = newValue }
    }
}

extension View {
    /// Teinte l'anneau et l'eau de `WaterRingView` dans cette hiérarchie (pack Soutien).
    func ringTheme(_ theme: RingTheme) -> some View { environment(\.ringColors, RingColors(theme)) }
}

extension Color {
    init(ringHex hex: UInt32, scale: Double = 1) {
        self.init(red: Double((hex >> 16) & 0xff) / 255 * scale,
                  green: Double((hex >> 8) & 0xff) / 255 * scale,
                  blue: Double(hex & 0xff) / 255 * scale)
    }
}

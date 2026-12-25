//
//  RingPaletteEnvironment.swift
//  HydroBarBrand
//
//  La teinte de l'anneau et de l'eau (pack Soutien, spec § 5.1), passée par
//  l'environnement. Par défaut : Océan. Ce sont les couleurs du Verre : l'anneau
//  en feutrine n'en lit que `theme`, d'où il tire les siennes (`FeltPalette.ringTones`).
//

import SwiftUI

struct RingColors: Equatable {
    /// L'anneau en feutrine en tire son boudin et ses vagues.
    let theme: RingTheme
    let water: Color, waterLight: Color, goal: Color, goalLight: Color
    let waterLap2: Color, goalLap2: Color
    var waterGradient: LinearGradient { LinearGradient(colors: [water, waterLight], startPoint: .topLeading, endPoint: .bottomTrailing) }
    var goalGradient: LinearGradient { LinearGradient(colors: [goal, goalLight], startPoint: .topLeading, endPoint: .bottomTrailing) }

    static func colors(for theme: RingTheme) -> RingColors { RingColors(theme) }

    init(_ theme: RingTheme) {
        let p = theme.palette
        // Océan garde ses seconds tours, écrits en entier (#064f99, #1f9e45).
        let laps = theme == .ocean
            ? (water: Color(ringHex: 0x064f99), goal: Color(ringHex: 0x1f9e45))
            : (water: Color(ringHex: p.water, scale: 0.6), goal: Color(ringHex: p.goal, scale: 0.65))
        self.theme = theme
        water = Color(ringHex: p.water)
        waterLight = Color(ringHex: p.waterLight)
        goal = Color(ringHex: p.goal)
        goalLight = Color(ringHex: p.goalLight)
        waterLap2 = laps.water
        goalLap2 = laps.goal
    }
}

private struct RingColorsKey: EnvironmentKey { static let defaultValue = RingColors.colors(for: .ocean) }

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
    /// Teinte l'anneau et l'eau dans cette hiérarchie (pack Soutien).
    func ringTheme(_ theme: RingTheme) -> some View { environment(\.ringColors, .colors(for: theme)) }
}

extension Color {
    init(ringHex hex: UInt32, scale: Double = 1) {
        self.init(red: Double((hex >> 16) & 0xff) / 255 * scale,
                  green: Double((hex >> 8) & 0xff) / 255 * scale,
                  blue: Double(hex & 0xff) / 255 * scale)
    }
}

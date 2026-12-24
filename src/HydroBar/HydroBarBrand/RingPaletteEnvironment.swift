//
//  RingPaletteEnvironment.swift
//  HydroBarBrand
//
//  La teinte de l'anneau et de l'eau (pack Soutien, spec § 5.1), passée par
//  l'environnement. Par défaut : Océan. Sous la Feutrine, chaque teinte donne
//  celle du boudin et des vagues (`FeltPalette.ringFelt`).
//

import SwiftUI

struct RingColors: Equatable {
    /// L'anneau en feutrine en tire son boudin et ses vagues.
    let theme: RingTheme
    let water: Color, waterLight: Color, goal: Color, goalLight: Color
    let waterLap2: Color, goalLap2: Color
    /// Le bord brun d'un arc miel ou or sous la Feutrine ; transparent partout ailleurs.
    let waterEdge: Color, goalEdge: Color
    var waterGradient: LinearGradient { LinearGradient(colors: [water, waterLight], startPoint: .topLeading, endPoint: .bottomTrailing) }
    var goalGradient: LinearGradient { LinearGradient(colors: [goal, goalLight], startPoint: .topLeading, endPoint: .bottomTrailing) }

    /// Une fois pour toutes : une couleur qui suit le thème n'est égale qu'à
    /// elle-même, la refaire redessinerait l'anneau à chaque passage.
    private static let all = Dictionary(uniqueKeysWithValues: RingTheme.allCases.map { ($0, RingColors($0)) })
    static func colors(for theme: RingTheme) -> RingColors { all[theme] ?? RingColors(theme) }

    private init(_ theme: RingTheme) {
        let p = theme.palette
        // Océan garde ses seconds tours, écrits en entier (#064f99, #1f9e45).
        let laps = theme == .ocean
            ? (water: Color(ringHex: 0x064f99), goal: Color(ringHex: 0x1f9e45))
            : (water: Color(ringHex: p.water, scale: 0.6), goal: Color(ringHex: p.goal, scale: 0.65))
        let day = FeltPalette.day.ringFelt(for: theme), night = FeltPalette.night.ringFelt(for: theme)
        self.theme = theme
        // Sous la Feutrine, pour l'eau du verre « Cul sec » et l'arc d'un jour passé.
        water = Color(ringHex: p.water).felt(day: day.water.waves[2], night: night.water.waves[2])
        waterLight = Color(ringHex: p.waterLight).felt(day: day.water.tube, night: night.water.tube)
        goal = Color(ringHex: p.goal).felt(day: day.goal.waves[2], night: night.goal.waves[2])
        goalLight = Color(ringHex: p.goalLight).felt(day: day.goal.tube, night: night.goal.tube)
        waterLap2 = laps.water.felt(day: day.water.secondLap, night: night.water.secondLap)
        goalLap2 = laps.goal.felt(day: day.goal.secondLap, night: night.goal.secondLap)
        let none = FeltTone(0, alpha: 0)
        waterEdge = Color.clear.felt(day: day.water.edge ?? none, night: night.water.edge ?? none)
        goalEdge = Color.clear.felt(day: day.goal.edge ?? none, night: night.goal.edge ?? none)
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

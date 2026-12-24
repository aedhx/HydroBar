//
//  RingTheme.swift
//  HydroBarCore
//
//  Couleurs de l'anneau et de l'eau (pack Soutien, spec § 5.1). Données
//  pures en hexadécimal 0xRRGGBB : la conversion en Color vit côté
//  interface. Ce fichier est aussi compilé dans le widget iPhone.
//  Valeurs brutes stockées dans les préférences : ne jamais les renommer.
//
//  Les couleurs du thème Feutrine sont ici aussi : `Brand` (compilé par le
//  widget, qui ne voit pas le reste de Core), le Mac et les tests en ont
//  besoin, et seul ce fichier de couleurs est dans les quatre cibles.
//

import Foundation

enum RingTheme: String, CaseIterable, Codable {
    case ocean, lagoon, amber, coral, violet

    struct Palette: Equatable {
        let water: UInt32
        let waterLight: UInt32
        let goal: UInt32
        let goalLight: UInt32
    }

    var palette: Palette {
        switch self {
        case .ocean:  return Palette(water: 0x0a84ff, waterLight: 0x64d2ff, goal: 0x30d158, goalLight: 0x66d4cf)
        case .lagoon: return Palette(water: 0x00a3a3, waterLight: 0x5ee6d8, goal: 0x7ed957, goalLight: 0xc5f27a)
        case .amber:  return Palette(water: 0xff9f0a, waterLight: 0xffd166, goal: 0x30d158, goalLight: 0x9be15d)
        case .coral:  return Palette(water: 0xff6b5a, waterLight: 0xffb199, goal: 0xffd60a, goalLight: 0xffe680)
        case .violet: return Palette(water: 0x8e5cf6, waterLight: 0xc4a7ff, goal: 0xff7ad9, goalLight: 0xffc2ec)
        }
    }

    var isFree: Bool { self == .ocean }
    static let defaultItem = RingTheme.ocean

    init(storedValue: String?) {
        self = storedValue.flatMap(RingTheme.init(rawValue:)) ?? .defaultItem
    }
}

// MARK: - Feutrine

/// Une couleur en entier 0xRRGGBB et son opacité : 1 pour un aplat, moins pour un voile.
struct FeltTone: Equatable, ExpressibleByIntegerLiteral {
    let hex: UInt32
    let alpha: Double

    init(_ hex: UInt32, alpha: Double = 1) {
        self.hex = hex
        self.alpha = alpha
    }

    init(integerLiteral value: UInt32) { self.init(value) }

    /// Rouge, vert et bleu, de 0 à 1.
    var channels: [Double] { [16, 8, 0].map { Double(hex >> $0 & 0xFF) / 255 } }

    /// Ce qu'on voit une fois ce voile posé sur un aplat.
    func over(_ background: FeltTone) -> FeltTone { background.mixed(with: FeltTone(hex), by: alpha) }

    /// `share` de l'autre couleur, le reste de celle-ci.
    func mixed(with other: FeltTone, by share: Double) -> FeltTone {
        FeltTone(zip(channels, other.channels).reduce(0) { hex, pair in
            hex << 8 | UInt32(((pair.0 * (1 - share) + pair.1 * share) * 255).rounded())
        })
    }

    /// Rapport de contraste WCAG entre deux aplats, de 1 à 21.
    func contrast(with other: FeltTone) -> Double {
        let (a, b) = (luminance, other.luminance)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    private var luminance: Double {
        let linear = channels.map { $0 <= 0.03928 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
    }

    /// La même teinte, tirée vers `end` juste assez pour atteindre `ratio` sur `background`.
    fileprivate func pulled(toward end: FeltTone, until ratio: Double, on background: FeltTone) -> FeltTone {
        stride(from: 0, through: 1, by: 0.01).lazy.map { mixed(with: end, by: $0) }
            .first { $0.contrast(with: background) >= ratio } ?? end
    }
}

/// Les couleurs de la Feutrine, de jour et de nuit (spec 2026-12-24 § 4).
/// Contrastes vérifiés par `FeltPaletteTests` : 4,5 pour un texte, 3 pour une
/// icône, un gros chiffre ou un repère.
struct FeltPalette {
    let isNight: Bool

    // Les pièces.
    let sky, card, plate, key, keyStrong: FeltTone
    let action, actionPressed: FeltTone
    let rail, railStitch, hole, cardStitch: FeltTone
    /// La mer du bas de l'écran, du fond vers l'avant.
    let sea: [FeltTone]
    /// Les fils : du bouton principal, puis des trois vagues de la mer.
    let actionStitch: FeltTone
    let seaStitch: [FeltTone]
    /// Les petites étoiles du ciel de nuit.
    let star: FeltTone
    /// La pastille d'icône d'une plaque, et son icône.
    let badge, onBadge: FeltTone

    // Les textes, icônes et repères.
    let ink, ink2: FeltTone
    /// Le texte secondaire posé à même le ciel.
    let skyInk2: FeltTone
    /// Un lien posé à même le ciel : `accent` y serait trop pâle de jour.
    let skyAccent: FeltTone
    /// Liens, icônes et choix en cours ; `water` pour les aplats d'eau.
    let accent, water: FeltTone
    let goal, goalLight, warning: FeltTone
    /// Les barres et les cases du tableau de bord : de grands aplats, plus vifs que les textes.
    let barWater, barGoal, barBeyond: FeltTone
    /// Un geste qui retire quelque chose.
    let danger: FeltTone
    /// Sur le vert de l'objectif (la pastille ✓).
    let onGoal: FeltTone
    /// Le bouton d'allure et ses trous.
    let pace, paceHoles: FeltTone
    /// Le pourcentage, sur l'eau.
    let onWater: FeltTone

    // Les voiles : d'encre le jour, de crème la nuit.
    let control, controlRim, keyRim, rim, hairline: FeltTone
    /// Le bouton rond posé sur le ciel : une pièce, pas un voile.
    let skyControl: FeltTone
    let inset, pill, emptyCell, well: FeltTone
    /// La paroi du verre de « Cul sec ».
    let glass: FeltTone
    /// Les Réglages, formulaires du système : le sable du fond et le papier des lignes.
    let settingsGround, settingsRow: FeltTone

    static let day = FeltPalette(
        isNight: false,
        sky: 0xF79A63, card: 0xFBF3E1, plate: 0xFFE3A1, key: 0xCBE6F1, keyStrong: 0xA3D3E8,
        action: 0x1C67D0, actionPressed: 0x1757B2,
        rail: 0xD5E6EA, railStitch: 0x7FB4CF, hole: 0xC3E2EE, cardStitch: 0xF2A077,
        sea: [0x4AA9EA, 0x2B87E3, 0x1C67D0],
        actionStitch: 0xBFE2FF, seaStitch: [0xD3F0FF, 0xBFE2FF, 0xA9D6FF], star: 0xFFE9A8, badge: 0xDF5F2F, onBadge: 0xFFFFFF,
        ink: 0x14255C, ink2: 0x475385, skyInk2: 0x3A2A5E, skyAccent: 0x12357A,
        accent: 0x1756AE, water: 0x2B87E3,
        goal: 0x17693A, goalLight: 0x3E9B66, warning: 0x9A4008,
        barWater: 0x2478D2, barGoal: 0x2F8A57, barBeyond: 0x17693A, danger: 0xAE1C28, onGoal: 0xFFFFFF,
        pace: 0xFFCF5C, paceHoles: 0x3A2404, onWater: 0xFBF3E1,
        control: ink(0.07), controlRim: ink(0.14), keyRim: ink(0.12), rim: ink(0.10), hairline: ink(0.16), skyControl: 0xFBF3E1,
        inset: ink(0.05), pill: ink(0.07), emptyCell: ink(0.10), well: ink(0.07), glass: 0xE3F1F5,
        settingsGround: 0xEFE1C3, settingsRow: 0xFBF3E1)

    static let night = FeltPalette(
        isNight: true,
        sky: 0x232B66, card: 0x19204F, plate: 0x28326C, key: 0x28397F, keyStrong: 0x34489A,
        action: 0x1F6BD6, actionPressed: 0x1A5ABB,
        rail: 0x2C3674, railStitch: 0x6F7FCF, hole: 0x10163B, cardStitch: 0x4C5AA8,
        sea: [0x2B57A8, 0x1F438C, 0x163370],
        actionStitch: 0xA9D6FF, seaStitch: [0x8FB6EE, 0x7FA6E2, 0x6C92D2], star: 0xFFE9A8, badge: 0x5FB6EC, onBadge: 0x14255C,
        ink: 0xFBF3E1, ink2: 0xC3CDF0, skyInk2: 0xC3CDF0, skyAccent: 0x8FD0F7,
        accent: 0x8FD0F7, water: 0x3F9FEE,
        goal: 0x63D391, goalLight: 0xB9F0D0, warning: 0xFFB25C,
        barWater: 0x3F9FEE, barGoal: 0x63D391, barBeyond: 0xB9F0D0, danger: 0xFF9C94, onGoal: 0x10163B,
        pace: 0xFFCF5C, paceHoles: 0x3A2404, onWater: 0xFBF3E1,
        control: cream(0.12), controlRim: cream(0.16), keyRim: cream(0.12), rim: cream(0.10), hairline: cream(0.16), skyControl: 0x323C80,
        inset: cream(0.06), pill: cream(0.12), emptyCell: cream(0.12), well: cream(0.12), glass: 0x5A6BC0,
        settingsGround: 0x19204F, settingsRow: 0x28326C)

    /// L'eau qui monte dans « Maintenir pour ajouter » : un voile blanc sous la valeur, blanche elle aussi.
    static let holdVeil = FeltTone(0xFFFFFF, alpha: 0.16)

    private static func ink(_ alpha: Double) -> FeltTone { FeltTone(0x14255C, alpha: alpha) }
    private static func cream(_ alpha: Double) -> FeltTone { FeltTone(0xFBF3E1, alpha: alpha) }
}

/// Le boudin de l'anneau et l'eau, en feutrine : avant l'objectif, puis une fois atteint.
struct RingFelt: Equatable {
    struct Tones: Equatable {
        /// Le boudin et son second tour, plus foncé.
        let tube, secondLap: FeltTone
        /// Les trois vagues, du fond vers l'avant.
        let waves: [FeltTone]
        /// Le pourcentage sur l'eau : marine ou crème, ce qui s'y lit le mieux. La nuit, le chiffre
        /// passe du trou à l'eau d'un seul crème, cerné de marine : cette encre ne sert que le jour.
        let number: FeltTone
        /// Le bord cousu d'un boudin trop clair pour se détacher seul de la carte.
        var edge: FeltTone?
    }

    let water, goal: Tones
}

extension FeltPalette {
    /// Océan reprend la spec, la vague du milieu à peine plus sombre : la trame l'éclaircit
    /// par endroits, et le pourcentage crème doit y tenir 3. Les autres couleurs d'anneau, et le vert de
    /// l'objectif, sont tirés vers le sombre (ou vers le clair, la nuit) juste
    /// assez pour que le boudin se lise sur le rail et le pourcentage sur l'eau.
    /// Le miel (ambre) et l'or (corail, à l'objectif) restent francs, de jour comme de nuit :
    /// assombris, ils tournaient au brun et à l'olive. Le chiffre y est marine, le boudin bordé de brun.
    func ringFelt(for theme: RingTheme) -> RingFelt {
        let palette = theme.palette
        switch theme {
        case .ocean:
            let tube: FeltTone = isNight ? 0x3F9FEE : 0x2982DC
            return RingFelt(water: tones(tube: tube, waves: isNight ? [0x5FB6EC, 0x2B80D8, 0x1C67D0] : [0x74C6EE, 0x2982DC, 0x1C67D0]),
                            goal: tones(from: FeltTone(palette.goal)))
        case .amber:
            return RingFelt(water: tones(tube: 0xF5A623, secondLap: 0xC9760F, waves: [0xFFD98A, 0xF9B53C, 0xF2A221], edge: Self.brown),
                            goal: tones(from: FeltTone(palette.goal)))
        case .coral:
            return RingFelt(water: tones(from: FeltTone(palette.water)),
                            goal: tones(tube: 0xF9C11B, secondLap: 0xCB8A0E, waves: [0xFFE899, 0xFFD044, 0xF9C11B], edge: Self.brown))
        case .lagoon, .violet:
            return RingFelt(water: tones(from: FeltTone(palette.water)), goal: tones(from: FeltTone(palette.goal)))
        }
    }

    private static let brown: FeltTone = 0x8A4B08

    private func tones(from base: FeltTone) -> RingFelt.Tones {
        let tube = base.pulled(toward: isNight ? 0xFFFFFF : 0x000000, until: 3, on: rail)
        let front = base.pulled(toward: 0x000000, until: 4.5, on: onWater)
        let middle = base.pulled(toward: 0x000000, until: 3.5, on: onWater)
        return tones(tube: tube, waves: [middle.mixed(with: 0xFFFFFF, by: 0.42), middle, front])
    }

    private func tones(tube: FeltTone, secondLap: FeltTone? = nil, waves: [FeltTone], edge: FeltTone? = nil) -> RingFelt.Tones {
        // La vague du fond ne porte jamais que de l'encre : on juge sur les deux de devant.
        func worst(_ number: FeltTone) -> Double { waves.dropFirst().map { number.contrast(with: $0) }.min() ?? 0 }
        let ink = Self.day.ink
        return .init(tube: tube, secondLap: secondLap ?? tube.mixed(with: 0x000000, by: 0.38), waves: waves,
                     number: worst(ink) > worst(onWater) ? ink : onWater, edge: edge)
    }
}

//
//  Theme.swift
//  HydroBar
//
//  Jetons de design : couleurs sémantiques, typographie, rayons, animations.
//  Avant, 127 tailles de police et une vingtaine de couleurs étaient écrites en
//  dur dans les vues, avec deux bleus différents pour la même eau. Une valeur
//  se change désormais ici, une fois.
//
//  Les couleurs sont celles du système : elles s'adaptent au mode sombre et au
//  contraste augmenté, contrairement aux valeurs RVB qu'elles remplacent.
//

import SwiftUI
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

enum Theme {

    // MARK: - Couleurs

    /// Le texte : couleur du système sous le Verre, encre ou crème sous la Feutrine.
    static let label = ThemedLabel(isSecondary: false)
    static let label2 = ThemedLabel(isSecondary: true)

    /// L'eau : progression, presets, graphiques.
    #if os(iOS)
    static let water = Color.blue.felt(\.water)
    #else
    static let water = Color.blue
    #endif
    static let waterLight = Color.cyan
    /// Objectif atteint.
    static let goal = Color.green
    static let goalLight = Color.mint
    /// En retard sur l'allure, avertissements.
    #if os(iOS)
    static let warning = Brand.warning
    #else
    static let warning = Color.orange
    #endif
    /// Pastille de rappel.
    static let alert = Color.red
    /// Piste vide de l'anneau.
    static let track = Color.gray.opacity(0.3)
    /// Jour sans prise du calendrier : un voile du côté du texte, plus clair que la
    /// carte dans le noir, plus sombre dans le clair, quel que soit son style.
    static let emptyDay = Color.primary.opacity(0.12)
    /// Fond des boutons de preset.
    static let presetFill = water.opacity(0.1)

    /// Couleurs de l'anneau selon le thème du pack Soutien. Océan garde les
    /// couleurs du système : le défaut ne change pas.
    static func ringColors(_ theme: RingTheme) -> (water: Color, waterLight: Color, goal: Color, goalLight: Color) {
        guard theme != .ocean else { return (water, waterLight, goal, goalLight) }
        let palette = theme.palette
        return (Color(hex: palette.water), Color(hex: palette.waterLight),
                Color(hex: palette.goal), Color(hex: palette.goalLight))
    }

    #if os(macOS)
    /// Équivalents AppKit, pour les vues dessinées à la main.
    enum NS {
        static let water = NSColor.systemBlue
        static let goal = NSColor.systemGreen

        static func ringColors(_ theme: RingTheme) -> (water: NSColor, waterLight: NSColor, goal: NSColor, goalLight: NSColor) {
            guard theme != .ocean else { return (water, .systemCyan, goal, .systemMint) }
            let palette = theme.palette
            return (NSColor(hex: palette.water), NSColor(hex: palette.waterLight),
                    NSColor(hex: palette.goal), NSColor(hex: palette.goalLight))
        }
    }
    #endif

    // MARK: - Typographie
    //
    // Valeurs reprises à l'identique des vues : l'introduction des jetons ne
    // change rien à l'écran. Les noms disent le rôle, pas la taille.

    enum Font {
        /// Gros chiffre au centre de l'anneau.
        static let ringValue = SwiftUI.Font.system(size: 32, weight: .bold, design: .rounded)
        /// Valeur des cartes de statistiques.
        static let kpiValue = SwiftUI.Font.system(size: 24, weight: .bold, design: .rounded)
        /// Légendes sous le chiffre de l'anneau.
        static let ringCaption = SwiftUI.Font.system(size: 11, weight: .medium, design: .rounded)
        static let ringFootnote = SwiftUI.Font.system(size: 10, weight: .medium, design: .rounded)

        static let control = SwiftUI.Font.system(size: 14)
        static let controlMedium = SwiftUI.Font.system(size: 14, weight: .medium)

        static let body = SwiftUI.Font.system(size: 13)
        static let bodyMedium = SwiftUI.Font.system(size: 13, weight: .medium)
        static let bodyEmphasis = SwiftUI.Font.system(size: 13, weight: .semibold)

        static let callout = SwiftUI.Font.system(size: 12)
        static let calloutMedium = SwiftUI.Font.system(size: 12, weight: .medium)
        static let calloutEmphasis = SwiftUI.Font.system(size: 12, weight: .semibold)

        static let caption = SwiftUI.Font.system(size: 11)
        static let captionMedium = SwiftUI.Font.system(size: 11, weight: .medium)
        /// Titres de section en capitales.
        static let sectionTitle = SwiftUI.Font.system(size: 11, weight: .semibold)

        static let footnote = SwiftUI.Font.system(size: 10)
        static let footnoteEmphasis = SwiftUI.Font.system(size: 10, weight: .semibold)
        static let micro = SwiftUI.Font.system(size: 9)

        static let mono = SwiftUI.Font.system(size: 12, design: .monospaced)
    }

    // MARK: - Formes

    enum Radius {
        static let control: CGFloat = 8
        static let row: CGFloat = 6
        static let card: CGFloat = 12
        static let popover: CGFloat = 16
    }

    // MARK: - Espacements
    //
    // Une marge et un rythme vertical, d'abord pour les statistiques : leurs
    // blocs avaient chacun leur retrait (16 ou 20 pt) et leurs écarts (de 2 à
    // 16 pt), et rien ne tombait sur la même ligne.

    enum Spacing {
        /// Marge du contenu : tout bloc commence et finit là.
        static let inset: CGFloat = 20
        /// Entre deux sections.
        static let section: CGFloat = 20
        /// Entre un titre de section et son contenu, ou entre deux éléments
        /// d'un même bloc (grille et légende, phrase et graphique).
        static let title: CGFloat = 8
        /// Entre deux tuiles côte à côte.
        static let tile: CGFloat = 12
        /// Entre les cases de la heatmap. Avec la marge ci-dessus, le contenu
        /// fait 280 pt : 7 cases de 34 pt et 6 écarts de 7 pt, au pixel près
        /// même sur un écran non Retina. À 4 pt, la largeur ne se divisait pas :
        /// les cases faisaient 36 ou 37 pt selon la colonne.
        static let cell: CGFloat = 7
    }

    // MARK: - Verre
    //
    // Le verre du site et du popover : un matériau translucide, jamais dessiné
    // sans son liseré (DESIGN.md, « The Rim Rule ») — reflet clair en haut,
    // filet intérieur, ombre douce. Les valeurs sont celles du site.

    enum Glass {
        /// Voile posé sur le matériau : la carte se détache du fond de la
        /// fenêtre, plus claire que lui dans les deux apparences.
        static let veil = dynamic(light: .white(0.5), dark: .white(0.07))
        /// Reflet du bord supérieur.
        static let rimHighlight = dynamic(light: .white(0.9), dark: .white(0.26))
        /// Filet intérieur, tout autour.
        static let rimHairline = dynamic(light: .white(0.55), dark: .white(0.12))
        static let rimWidth: CGFloat = 1
        static let shadow = dynamic(light: .black(0.10), dark: .black(0.22))
        static let shadowRadius: CGFloat = 10
        static let shadowOffset: CGFloat = 4
        /// Filet entre deux lignes d'une carte.
        static let separator = dynamic(light: RGBA(red: 60 / 255, green: 60 / 255, blue: 67 / 255, alpha: 0.16),
                                       dark: .white(0.12))

        /// Composantes d'une couleur, sans dépendre d'AppKit ni d'UIKit.
        struct RGBA {
            var red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat
            static func white(_ alpha: CGFloat) -> RGBA { RGBA(red: 1, green: 1, blue: 1, alpha: alpha) }
            static func black(_ alpha: CGFloat) -> RGBA { RGBA(red: 0, green: 0, blue: 0, alpha: alpha) }
        }

        private static func dynamic(light: RGBA, dark: RGBA) -> Color {
            #if canImport(AppKit)
            Color(nsColor: NSColor(name: nil) { appearance in
                let rgba = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
                return NSColor(srgbRed: rgba.red, green: rgba.green, blue: rgba.blue, alpha: rgba.alpha)
            })
            #else
            Color(uiColor: UIColor { traits in
                let rgba = traits.userInterfaceStyle == .dark ? dark : light
                return UIColor(red: rgba.red, green: rgba.green, blue: rgba.blue, alpha: rgba.alpha)
            })
            #endif
        }
    }

    // MARK: - Animations
    //
    // Toutes passent par `motion(_:reduceMotion:)` : avec « Réduire les
    // animations », elles deviennent instantanées.

    enum Motion {
        /// Remplissage de l'anneau : léger dépassement à l'arrivée.
        static let ring = Animation.spring(response: 0.55, dampingFraction: 0.68)
        /// Chiffres qui roulent, lignes du journal.
        static let snappy = Animation.snappy(duration: 0.35)
        static let quick = Animation.easeOut(duration: 0.2)
    }

    static func motion(_ animation: Animation, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : animation
    }
}

extension Color {
    /// La teinte d'une boisson (`DrinkPalette`), en sRGB.
    init(drinkTint tint: DrinkTint) {
        self.init(.sRGB, red: tint.red, green: tint.green, blue: tint.blue)
    }
}

/// `Color.primary` et `Color.secondary` sous le Verre ; le texte de la feutrine
/// sinon. Un style plutôt qu'une couleur : il lit le thème dans l'environnement,
/// sur Mac comme sur iPhone, et laisse intacte la couleur du système.
struct ThemedLabel: ShapeStyle {
    let isSecondary: Bool

    func resolve(in environment: EnvironmentValues) -> Color {
        guard environment.isFelt else {
            #if os(iOS)
            // Dans une ligne sable des Réglages, `.secondary` ne ferait que 3,9:1 (`settingsNote`).
            if isSecondary, environment.hasFeltSettings { return Color(uiColor: .secondaryLabel) }
            #endif
            return isSecondary ? .secondary : .primary
        }
        let palette = environment.colorScheme == .dark ? FeltPalette.night : .day
        return Color(isSecondary ? palette.ink2 : palette.ink)
    }
}

#if os(macOS)
extension Color {
    /// Une couleur de la Feutrine ; l'iPhone a la sienne dans HydroBarBrand.
    init(_ tone: FeltTone) {
        self.init(.sRGB, red: tone.channels[0], green: tone.channels[1], blue: tone.channels[2], opacity: tone.alpha)
    }
}
#endif

private extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255)
    }
}

#if os(macOS)
private extension NSColor {
    convenience init(hex: UInt32) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xff) / 255,
                  green: CGFloat((hex >> 8) & 0xff) / 255,
                  blue: CGFloat(hex & 0xff) / 255, alpha: 1)
    }
}
#endif

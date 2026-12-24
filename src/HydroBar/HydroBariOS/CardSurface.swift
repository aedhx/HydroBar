//
//  CardSurface.swift
//  HydroBariOS
//
//  La surface unique de l'app sur iPhone : trois niveaux (carte, plaque,
//  pastille), quatre teintes, quatre styles (spec 2026-12-17 § 2 et § 3).
//  Le style effectif vient de `\.cardStyle`, posé à la racine par
//  `CardStyleRoot`. Ce fichier est dans HydroBariOS (et non HydroBarBrand) :
//  le widget compile HydroBarBrand sans Core ni UI.
//

import SwiftUI

extension Brand {
    // Style Plein : aplats opaques, sans matériau ni ombre.
    /// Plein, teinte `neutral` (#151A2C).
    static let solidNeutral = Color(red: 0x15 / 255, green: 0x1A / 255, blue: 0x2C / 255)
    /// Plein, teinte `deep` (#0E1016).
    static let solidDeep = Color(red: 0x0E / 255, green: 0x10 / 255, blue: 0x16 / 255)
    /// Plein, teinte `goal`, objectif atteint (#0E281E).
    static let solidGoal = Color(red: 0x0E / 255, green: 0x28 / 255, blue: 0x1E / 255)
    /// Plein, teinte `raised` et niveau `pill` (#232A40).
    static let solidRaised = Color(red: 0x23 / 255, green: 0x2A / 255, blue: 0x40 / 255)
    /// Plein : filet blanc 8 %.
    static let solidRim = Color.white.opacity(0.08)

    // Style Contour : un voile léger et un filet net.
    /// Contour : voile #0A1432 à 10 %.
    static let outlineVeil = Color(red: 0x0A / 255, green: 0x14 / 255, blue: 0x32 / 255).opacity(0.10)
    /// Contour : filet blanc 42 %, 1,5 pt.
    static let outlineRim = Color.white.opacity(0.42)
    /// Contour, teinte `goal` : filet vert de l'objectif à 70 %.
    static let outlineGoalRim = Brand.goal.opacity(0.70)
}

private struct CardSurfaceModifier: ViewModifier {
    let level: SurfaceLevel
    let tint: SurfaceTint
    let isSewn: Bool
    @Environment(\.cardStyle) private var style

    func body(content: Content) -> some View {
        switch level {
        case .card: surfaced(content, shape: RoundedRectangle(cornerRadius: 26, style: .continuous))
        case .plate: surfaced(content, shape: RoundedRectangle(cornerRadius: 18, style: .continuous))
        case .pill: surfaced(content, shape: Capsule())
        }
    }

    @ViewBuilder
    private func surfaced<S: InsettableShape>(_ content: Content, shape: S) -> some View {
        switch style {
        case .glass: glass(content, shape: shape)
        case .liquid: liquid(content, shape: shape)
        case .felt: content.clipShape(shape).background { felt }
        case .solid:
            content
                .clipShape(shape)
                .background { shape.fill(solidColor) }
                .overlay { shape.strokeBorder(Brand.solidRim, lineWidth: 1) }
        case .outline:
            content
                .clipShape(shape)
                .background { shape.fill(Brand.outlineVeil) }
                .overlay {
                    shape.strokeBorder(tint == .goal ? Brand.outlineGoalRim : Brand.outlineRim, lineWidth: 1.5)
                }
        }
    }

    @ViewBuilder
    private func liquid<S: InsettableShape>(_ content: Content, shape: S) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .clipShape(shape)
                .glassEffect(.regular.tint(solidColor.opacity(0.25)), in: shape)
        } else {
            glass(content, shape: shape)
        }
        #else
        glass(content, shape: shape)
        #endif
    }

    /// Vitre : le rendu historique de `glassPane` (niveau `card`), sans
    /// ombre pour `plate` ; capsule de contrôle pour `pill`.
    @ViewBuilder
    private func glass<S: InsettableShape>(_ content: Content, shape: S) -> some View {
        if level == .pill {
            content
                .clipShape(shape)
                .background { shape.fill(Brand.glassControl) }
                .overlay { shape.strokeBorder(Brand.glassControlRim, lineWidth: 1) }
        } else {
            content
                .overlay {
                    // Liseré : filet intérieur de 1 pt et reflet de 1 pt en haut
                    // (26 % au bord, propre à ce dégradé).
                    shape.strokeBorder(Brand.rim, lineWidth: 1)
                    shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(0.26), .clear],
                                                      startPoint: .top, endPoint: .center), lineWidth: 1)
                }
                .clipShape(shape)
                // La vitre et son ombre en fond, hors du découpage : l'ombre ne
                // porte que sur la forme, pas sur le contenu qui change à chaque
                // image (l'eau de l'anneau), et n'est plus recalculée avec lui.
                .background {
                    glassPane(shape)
                        .overlay(shape.fill(glassTint))
                }
        }
    }

    /// Le verre ; l'ombre n'existe que pour `card` (pas de passe de rendu en plus
    /// pour les plaques et les pastilles).
    @ViewBuilder
    private func glassPane<S: InsettableShape>(_ shape: S) -> some View {
        if level == .card {
            shape.fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.22), radius: 30, y: 24)
        } else {
            shape.fill(.ultraThinMaterial)
        }
    }

    private var glassTint: Color {
        switch tint {
        case .neutral: Brand.matDark
        case .deep: Brand.matDeep
        case .goal: Brand.matGoal
        case .raised: Brand.plate
        }
    }

    /// L'objectif atteint garde la couleur de la carte : c'est l'eau qui passe
    /// au vert (spec 2026-12-24 § 4).
    private var felt: FeltFill {
        switch level {
        case .card: FeltFill(.card, \.card, grain: FeltFill.cardGrain, lift: .card, stitch: isSewn ? \.cardStitch : nil)
        case .plate: FeltFill(.plate, \.plate)
        case .pill: FeltFill(.capsule, \.plate)
        }
    }

    private var solidColor: Color {
        if level == .pill { return Brand.solidRaised }
        switch tint {
        case .neutral: return Brand.solidNeutral
        case .deep: return Brand.solidDeep
        case .goal: return Brand.solidGoal
        case .raised: return Brand.solidRaised
        }
    }
}

extension View {
    /// Fond de surface : carte (rayon 26), plaque (18) ou pastille (capsule),
    /// dans le style de carte courant. `isSewn` : la grande carte d'Aujourd'hui,
    /// seule à porter une couture sous la Feutrine.
    func cardSurface(_ level: SurfaceLevel, tint: SurfaceTint = .neutral, isSewn: Bool = false) -> some View {
        modifier(CardSurfaceModifier(level: level, tint: tint, isSewn: isSewn))
    }
}

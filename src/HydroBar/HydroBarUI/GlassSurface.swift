//
//  GlassSurface.swift
//  HydroBarUI
//
//  La surface des cartes sur Mac, selon le style de carte effectif
//  (spec 2026-12-17 § 4). Partagée par le popover et les réglages.
//

#if os(macOS)
import SwiftUI

/// Surface d'une carte : une vitre plus claire posée sur le matériau de la
/// fenêtre, coins continus, et le liseré du verre de HydroBar (reflet clair
/// en haut, filet intérieur, ombre douce). Les valeurs sont dans `Theme.Glass`.
///
/// Le flou vient de la fenêtre (NSVisualEffectView, derrière la fenêtre) :
/// la carte ne le refait pas. Un `Material` SwiftUI par-dessus floutait une
/// seconde fois ce qui l'est déjà et ramenait sa propre teinte grise ; un
/// simple voile laisse passer la couleur du bureau, comme le verre du site.
struct GlassSurface: ViewModifier {
    var cornerRadius: CGFloat = Theme.Radius.card
    @Environment(\.cardStyle) private var style
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        switch style {
        case .glass:
            glass(content, shape: shape)
        case .liquid:
            #if compiler(>=6.2)
            if #available(macOS 26.0, *) {
                content.glassEffect(.regular, in: shape)
            } else {
                glass(content, shape: shape)
            }
            #else
            glass(content, shape: shape)
            #endif
        case .solid:
            content
                .background(shape.fill(Color(nsColor: .controlBackgroundColor)))
                .overlay { shape.strokeBorder(Theme.Glass.separator, lineWidth: 1) }
        case .outline:
            content
                .overlay { shape.strokeBorder(Color.primary.opacity(0.18), lineWidth: 1) }
        case .felt:
            // Aplat, en attendant la matière.
            content
                .background(shape.fill(Color((colorScheme == .dark ? FeltPalette.night : .day).card)))
        }
    }

    private func glass(_ content: Content, shape: RoundedRectangle) -> some View {
        content
            .background {
                // L'ombre ne tombe qu'autour de la carte : sous un voile
                // translucide, elle l'assombrirait de l'intérieur.
                shape
                    .fill(.black)
                    .shadow(color: Theme.Glass.shadow, radius: Theme.Glass.shadowRadius, y: Theme.Glass.shadowOffset)
                    .mask {
                        Rectangle()
                            .padding(-3 * Theme.Glass.shadowRadius)
                            .overlay(shape.blendMode(.destinationOut))
                            .compositingGroup()
                    }
                shape.fill(Theme.Glass.veil)
            }
            .overlay {
                shape.strokeBorder(Theme.Glass.rimHairline, lineWidth: Theme.Glass.rimWidth)
            }
            .overlay {
                // Le reflet ne tient que le bord supérieur : il s'éteint dans
                // le premier tiers de la carte.
                shape
                    .strokeBorder(LinearGradient(colors: [Theme.Glass.rimHighlight, Theme.Glass.rimHighlight.opacity(0)],
                                                 startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.35)),
                                  lineWidth: Theme.Glass.rimWidth)
            }
    }
}

#endif

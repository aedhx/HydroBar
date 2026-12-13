//
//  Glass.swift
//  HydroBarBrand
//
//  La vitre sombre du site : matériau iOS teinté, reflet en haut, filet
//  intérieur et ombre portée.
//

import SwiftUI

enum GlassStyle { case dark, deep, goal, plate }

private struct GlassPaneModifier: ViewModifier {
    let style: GlassStyle
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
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
                shape.fill(.ultraThinMaterial)
                    .shadow(color: .black.opacity(0.22), radius: 30, y: 24)
                    .overlay(shape.fill(tint))
            }
    }

    private var tint: Color {
        switch style {
        case .dark: Brand.matDark
        case .deep: Brand.matDeep
        case .goal: Brand.matGoal
        case .plate: Brand.plate
        }
    }
}

extension View {
    func glassPane(_ style: GlassStyle = .dark, cornerRadius: CGFloat = 30) -> some View {
        modifier(GlassPaneModifier(style: style, cornerRadius: cornerRadius))
    }
}

/// Bouton rond en verre (44 pt) portant une icône SF Symbol.
struct GlassIconButton: View {
    let systemImage: String
    let label: String
    let action: () -> Void

    init(systemImage: String, label: String, action: @escaping () -> Void) {
        self.systemImage = systemImage
        self.label = label
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Brand.labelOnDark)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Brand.glassControl))
                .overlay(Circle().strokeBorder(Brand.glassControlRim, lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
    }
}

/// Échelle 0,97 et liseré éclairci à l'appui.
struct PressableStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .brightness(configuration.isPressed ? 0.06 : 0)
            .animation(reduceMotion ? nil : Brand.uiCurve(0.2), value: configuration.isPressed)
    }
}

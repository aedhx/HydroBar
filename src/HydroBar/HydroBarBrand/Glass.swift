//
//  Glass.swift
//  HydroBarBrand
//
//  Les contrôles en verre du site (la surface des cartes est dans
//  `CardSurface.swift`).
//

import SwiftUI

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

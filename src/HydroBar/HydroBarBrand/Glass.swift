//
//  Glass.swift
//  HydroBarBrand
//
//  L'appui des contrôles du site. La surface des cartes est dans
//  `CardSurface.swift`, le bouton rond dans `GlassIconButton.swift`.
//

import SwiftUI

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

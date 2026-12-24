//
//  PrivacyMask.swift
//  HydroBariOS
//
//  Ce que l'on tape peut être intime : le sélecteur d'apps, et l'image qu'iOS y
//  garde, ne le montrent pas. Rien n'est démonté : la saisie et le clavier restent.
//

import SwiftUI

struct PrivacyMask: ViewModifier {
    /// Faux : il n'y a rien à cacher.
    let isPrivate: Bool
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isHidden: Bool { isPrivate && scenePhase != .active }

    func body(content: Content) -> some View {
        content
            // Pas zéro : le champ, jugé caché, perdrait le clavier. À un millième, rien ne se voit.
            .opacity(isHidden ? 0.001 : 1)
            // Masqué d'un coup, avant l'image ; rendu en fondu.
            .animation(isHidden || reduceMotion ? nil : Brand.uiCurve(0.2), value: isHidden)
    }
}

//
//  GlassIconButton.swift
//  HydroBariOS
//
//  Le bouton rond posé sur le fond de l'écran. Ici et non dans HydroBarBrand :
//  le widget compile ce dossier sans la matière de la Feutrine.
//

import SwiftUI

/// Bouton rond (44 pt), en verre ou en feutrine, portant une icône SF Symbol.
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
                .background { PieceFill(Circle(), Brand.skyControl, felt: FeltFill(.capsule, \.skyControl)) }
                .overlay { GlassRim(Circle(), Brand.glassControlRim) }
                .contentShape(Circle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
    }
}

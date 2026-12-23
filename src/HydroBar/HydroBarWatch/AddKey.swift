//
//  AddKey.swift
//  HydroBarWatch
//
//  La grande touche d'ajout. `AddKeyLabel` est le dessin, sans rien de la
//  montre : il se rend aussi sur le Mac. `AddKey` le branche.
//

import SwiftUI

struct AddKeyLabel: View {
    let key: SnapshotPreset
    let unit: AppUnit
    /// Taille du volume, texte dynamique compris.
    let size: CGFloat

    var body: some View {
        // Un long volume rapetisse avec son symbole.
        ViewThatFits(in: .horizontal) {
            content(size)
            content(size * 0.85)
            content(size * 0.7)
        }
        .foregroundStyle(Brand.labelOnDark)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Capsule().fill(Brand.action))
        .overlay(Capsule().strokeBorder(Brand.keyRim, lineWidth: 1))
        .contentShape(Capsule())
    }

    private func content(_ size: CGFloat) -> some View {
        HStack(spacing: size * 0.3) {
            Image(systemName: key.symbol)
                .font(.system(size: size * 0.72, weight: .semibold))
            Text(verbatim: "+\u{00A0}\(unit.format(ml: key.ml))")
                .font(BrandFonts.display(fixed: size, weight: .bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
    }
}

#if os(watchOS)
struct AddKey: View {
    let key: SnapshotPreset
    let unit: AppUnit
    let size: CGFloat
    /// « Toucher deux fois » agit même sous une feuille : seulement si la touche se voit.
    let takesHandGesture: Bool
    let add: () -> Void
    /// Un cran de plus ou de moins, pour VoiceOver.
    let turn: (Int) -> Void

    var body: some View {
        Button(action: add) { AddKeyLabel(key: key, unit: unit, size: size) }
            .buttonStyle(PressableStyle())
            .handGestureShortcut(.primaryAction, isEnabled: takesHandGesture)
            .accessibilityLabel(Text("Add a Drink", comment: "Watch: VoiceOver label of the add key; its value is the amount and the drink"))
            // La valeur seule est relue après un balayage.
            .accessibilityValue(Text(verbatim: WatchText.key(key, unit: unit)))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: turn(1)
                case .decrement: turn(-1)
                @unknown default: break
                }
            }
    }
}
#endif

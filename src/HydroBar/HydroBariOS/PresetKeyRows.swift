//
//  PresetKeyRows.swift
//  HydroBariOS
//
//  Les touches de l'écran Aujourd'hui, de 3 à 6 (spec Personnalisation
//  § 3) : une rangée jusqu'à 4, sinon deux rangées équilibrées. En mode
//  Modifier, une touche « + » en pointillés suit les touches tant qu'il y
//  en a moins de 6 ; elle ajoute une touche et ouvre aussitôt son éditeur.
//

import SwiftUI

struct PresetKeyRows: View {
    @ObservedObject var manager: HydrationManager
    let isEditing: Bool
    let onAdded: (IntakeEvent) -> Void
    /// Ouvre l'éditeur de la touche de ce rang.
    let onEdit: (Int) -> Void
    let onAdd: (CGPoint) -> Void

    var body: some View {
        let presets = manager.quickPresets
        let hasTypedKey = presets.contains { !$0.isWater }
        let showsAddKey = isEditing && manager.canAddQuickPreset
        let count = presets.count + (showsAddKey ? 1 : 0)
        VStack(spacing: 10) {
            ForEach(QuickPresetLayout.rows(count: count, maxPerRow: QuickPresetLayout.phoneMaxPerRow),
                    id: \.lowerBound) { row in
                HStack(spacing: 10) {
                    ForEach(row, id: \.self) { index in
                        if index < presets.count {
                            PresetKey(manager: manager, preset: presets[index], reservesBadgeRow: hasTypedKey,
                                      isEditing: isEditing, onEdit: { onEdit(index) },
                                      onAdded: onAdded, onAdd: onAdd)
                        } else {
                            AddKeyButton {
                                if let index = manager.appendQuickPreset() { onEdit(index) }
                            }
                        }
                    }
                }
                // Touches d'eau et touches typées à la même hauteur.
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// La touche « + » du mode Modifier : contour en pointillés, sans fond.
private struct AddKeyButton: View {
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Brand.labelOnDark)
                .frame(maxWidth: .infinity, minHeight: 52, maxHeight: .infinity)
                .overlay(shape.strokeBorder(Brand.keyRim, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])))
                .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(String(localized: "Add a Key", comment: "Button: add a quick key (from 3 to 6)"))
    }
}

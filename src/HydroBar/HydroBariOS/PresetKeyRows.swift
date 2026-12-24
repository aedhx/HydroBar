//
//  PresetKeyRows.swift
//  HydroBariOS
//
//  Les touches de l'écran Aujourd'hui, de 3 à 6 (spec Personnalisation
//  § 3) : une rangée jusqu'à 4, sinon deux rangées équilibrées. En mode
//  Modifier, une touche « + » en pointillés suit les touches tant qu'il y
//  en a moins de 6 ; elle ajoute une touche et ouvre aussitôt son éditeur.
//  Les touches s'y réordonnent par glisser-déposer et, pour VoiceOver, par
//  « Déplacer à gauche / à droite » (spec Correctifs perso § 2).
//

import SwiftUI

struct PresetKeyRows: View {
    @ObservedObject var manager: HydrationManager
    let isEditing: Bool
    /// La touche que la suggestion de touche remplacerait.
    var highlightedIndex: Int?
    let onAdded: (IntakeEvent) -> Void
    /// Ouvre l'éditeur de la touche de ce rang.
    let onEdit: (Int) -> Void
    let onAdd: (CGPoint) -> Void
    /// La touche survolée pendant un glisser-déposer.
    @State private var dropTarget: Int?
    /// Un tic de sélection par déplacement réussi.
    @State private var moves = 0
    /// La touche que VoiceOver garde en focus (par rang) : après « Déplacer »,
    /// le focus suit la touche à son nouveau rang, sinon un second ordre
    /// déplacerait la touche qui a pris sa place.
    @AccessibilityFocusState private var focusedKey: Int?

    var body: some View {
        let presets = manager.quickPresets
        let showsAddKey = isEditing && manager.canAddQuickPreset
        let count = presets.count + (showsAddKey ? 1 : 0)
        VStack(spacing: 10) {
            ForEach(QuickPresetLayout.rows(count: count, maxPerRow: QuickPresetLayout.phoneMaxPerRow),
                    id: \.lowerBound) { row in
                HStack(spacing: 10) {
                    ForEach(row, id: \.self) { index in
                        if index < presets.count {
                            PresetKey(manager: manager, preset: presets[index],
                                      isEditing: isEditing, onEdit: { onEdit(index) },
                                      onAdded: onAdded, onAdd: onAdd)
                                .modifier(KeyReordering(manager: manager, index: index, isEditing: isEditing,
                                                        dropTarget: $dropTarget,
                                                        focusedKey: $focusedKey) { newIndex in
                                    moves += 1
                                    focusedKey = newIndex
                                })
                                .overlay { if highlightedIndex == index { TargetedKeyMark() } }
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
        .gatedSensoryFeedback(.selection, trigger: moves)
    }
}

/// Mode Modifier : un appui maintenu soulève la touche, la déposer sur une
/// autre la place à ce rang (un seul enregistrement, au dépôt). VoiceOver :
/// « Déplacer à gauche / à droite », absents en bout de liste. Hors mode
/// Modifier, rien : l'appui long reste le menu des boissons.
private struct KeyReordering: ViewModifier {
    @ObservedObject var manager: HydrationManager
    let index: Int
    let isEditing: Bool
    @Binding var dropTarget: Int?
    var focusedKey: AccessibilityFocusState<Int?>.Binding
    /// Appelé avec le nouveau rang de la touche déplacée.
    let onMoved: (Int) -> Void

    func body(content: Content) -> some View {
        if isEditing {
            content
                .draggable(QuickPresetDrag.token(for: index))
                .dropDestination(for: String.self) { items, _ in
                    guard let source = items.first.flatMap(QuickPresetDrag.index(from:)),
                          let moved = manager.moveQuickPreset(from: source, to: index) else { return false }
                    onMoved(moved)
                    return true
                } isTargeted: { targeted in
                    if targeted {
                        dropTarget = index
                    } else if dropTarget == index {
                        dropTarget = nil
                    }
                }
                .accessibilityFocused(focusedKey, equals: index)
                .overlay {
                    if dropTarget == index {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Brand.action, lineWidth: 2)
                            .allowsHitTesting(false)
                    }
                }
                .accessibilityActions {
                    ForEach([-1, 1], id: \.self) { offset in
                        if manager.canMoveQuickPreset(at: index, by: offset) {
                            Button(PresetKeyEditor.moveTitle(by: offset)) {
                                if let moved = manager.moveQuickPreset(from: index, to: index + offset) { onMoved(moved) }
                            }
                        }
                    }
                }
        } else {
            content
        }
    }
}

/// La touche visée par la suggestion : fond d'eau clair et contour en pointillés.
/// Sous la Feutrine, un trait plein et sans voile : des pointillés se liraient comme une couture.
private struct TargetedKeyMark: View {
    @Environment(\.isFelt) private var isFelt

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        shape.fill(Brand.waterLight.opacity(isFelt ? 0 : 0.16))
            .overlay(shape.strokeBorder(Brand.waterLight,
                                        style: StrokeStyle(lineWidth: isFelt ? 2.5 : 1.5, dash: isFelt ? [] : [5, 4])))
            .allowsHitTesting(false)
    }
}

/// La touche « + » du mode Modifier : contour en pointillés, sans fond ; une pièce pâle sous la Feutrine.
private struct AddKeyButton: View {
    let action: () -> Void
    @Environment(\.isFelt) private var isFelt

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Brand.labelOnDark)
                .frame(maxWidth: .infinity, minHeight: 52, maxHeight: .infinity)
                .background {
                    if isFelt {
                        FeltFill(.key, \.rail)
                    } else {
                        shape.strokeBorder(Brand.keyRim, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    }
                }
                .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(String(localized: "Add a Key", comment: "Button: add a quick key (from 3 to 6)"))
    }
}

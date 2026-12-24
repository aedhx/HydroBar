//
//  PresetKeyEditor.swift
//  HydroBariOS
//
//  L'éditeur d'une touche, ouvert depuis le mode Modifier d'Aujourd'hui
//  (spec Personnalisation § 3.2) : quantité, boisson (toutes, masquées
//  comprises, comme les Réglages), « Déplacer à gauche / à droite » (spec
//  Correctifs perso § 2) et « Retirer cette touche », désactivé à
//  trois touches. Chaque changement s'écrit aussitôt dans le réglage
//  synchronisé `quickPresets`.
//

import SwiftUI
import UIKit

/// La touche en cours d'édition, pour `.sheet(item:)`.
struct EditedKey: Identifiable {
    let index: Int
    var id: Int { index }
}

struct PresetKeyEditor: View {
    @ObservedObject var manager: HydrationManager
    /// Le rang de la touche éditée : il suit la touche quand on la déplace.
    @State private var index: Int
    @Environment(\.dismiss) private var dismiss
    /// Posé avant de retirer la touche : une saisie tardive du champ (perte du
    /// focus, disparition de la feuille) ne doit plus écrire, car l'indice
    /// désignerait alors la touche suivante.
    @State private var isRemoving = false

    init(manager: HydrationManager, index: Int) {
        self.manager = manager
        _index = State(initialValue: index)
    }

    /// Libellé du bouton de l'éditeur et de l'action VoiceOver de la touche.
    static func moveTitle(by offset: Int) -> String {
        offset < 0
            ? String(localized: "Move Left", comment: "Key editor button and VoiceOver action: move the quick key one place to the left")
            : String(localized: "Move Right", comment: "Key editor button and VoiceOver action: move the quick key one place to the right")
    }

    /// Abandonne le focus (le champ valide sa saisie), puis agit au tour
    /// suivant : la quantité tapée est écrite avant la fermeture.
    private func endEditing(then action: @escaping () -> Void) {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        DispatchQueue.main.async(execute: action)
    }

    /// La quantité en cours de saisie s'écrit d'abord sur cette touche
    /// (`endEditing`), puis la touche change de rang et l'éditeur la suit.
    private func moveButton(by offset: Int) -> some View {
        Button {
            endEditing {
                if let moved = manager.moveQuickPreset(from: index, to: index + offset) { index = moved }
            }
        } label: {
            Label(Self.moveTitle(by: offset), systemImage: offset < 0 ? "arrow.left" : "arrow.right")
                .feltText(manager.canMoveQuickPreset(at: index, by: offset) ? \.accent : \.ink2)
        }
        .disabled(!manager.canMoveQuickPreset(at: index, by: offset))
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    // La synchro a pu retirer la touche pendant l'édition.
                    if manager.quickPresets.indices.contains(index) {
                        Section {
                            AmountRow(manager: manager, title: Text("Amount", comment: "Past drink form: amount"),
                                      valueMl: manager.quickPresets[index].ml, rangeMl: HydrationLimits.single) {
                                guard !isRemoving else { return }
                                manager.setPresetVolume($0, at: index)
                            }
                            Picker(selection: Binding(get: { manager.presetDrinkID(at: index) },
                                                      set: { manager.setPresetDrink($0, at: index) })) {
                                ForEach(manager.selectableDrinks) { drink in
                                    Label(manager.drinkName(drink), systemImage: drink.symbol).tag(drink.id)
                                }
                            } label: {
                                Text("Drink", comment: "Label: the drink type of a preset").feltText(\.ink)
                            }
                        }
                        Section {
                            moveButton(by: -1)
                            moveButton(by: 1)
                        }
                        Section {
                            Button(role: .destructive) {
                                // Sans validation : la saisie va à une touche qui disparaît.
                                isRemoving = true
                                manager.removeQuickPreset(at: index)
                                dismiss()
                            } label: {
                                Text("Remove This Key", comment: "Button: remove a quick key (at least 3 stay)")
                                    .feltText(manager.canRemoveQuickPreset ? \.danger : \.ink2)
                            }
                            .disabled(!manager.canRemoveQuickPreset)
                        } footer: {
                            if !manager.canRemoveQuickPreset {
                                Text("Keep at least three keys.", comment: "Key editor: why the key cannot be removed")
                                    .feltText(\.skyInk2)
                            }
                        }
                    }
                }
                .feltRows()
            }
            .feltForm()
            .modifier(KeyboardDoneToolbar())
            .navigationTitle(Text(String(format: String(localized: "Key %lld", comment: "iPhone key editor title with the key's position"),
                                         index + 1)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { endEditing { dismiss() } } label: {
                        Text("Done", comment: "Onboarding navigation")
                    }
                }
            }
        }
        .feltSheet()
        .presentationDetents([.medium, .large])
    }
}

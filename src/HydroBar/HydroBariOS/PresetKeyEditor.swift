//
//  PresetKeyEditor.swift
//  HydroBariOS
//
//  L'éditeur d'une touche, ouvert depuis le mode Modifier d'Aujourd'hui
//  (spec Personnalisation § 3.2) : quantité, boisson (toutes, masquées
//  comprises, comme les Réglages) et « Retirer cette touche », désactivé à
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
    let index: Int
    @Environment(\.dismiss) private var dismiss
    /// Posé avant de retirer la touche : une saisie tardive du champ (perte du
    /// focus, disparition de la feuille) ne doit plus écrire, car l'indice
    /// désignerait alors la touche suivante.
    @State private var isRemoving = false

    /// Abandonne le focus (le champ valide sa saisie), puis agit au tour
    /// suivant : la quantité tapée est écrite avant la fermeture.
    private func endEditing(then action: @escaping () -> Void) {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        DispatchQueue.main.async(execute: action)
    }

    var body: some View {
        NavigationStack {
            Form {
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
                            Text("Drink", comment: "Label: the drink type of a preset")
                        }
                    }
                    Section {
                        Button(role: .destructive) {
                            // Sans validation : la saisie va à une touche qui disparaît.
                            isRemoving = true
                            manager.removeQuickPreset(at: index)
                            dismiss()
                        } label: {
                            Text("Remove This Key", comment: "Button: remove a quick key (at least 3 stay)")
                        }
                        .disabled(!manager.canRemoveQuickPreset)
                    } footer: {
                        if !manager.canRemoveQuickPreset {
                            Text("Keep at least three keys.", comment: "Key editor: why the key cannot be removed")
                        }
                    }
                }
            }
            .modifier(KeyboardDoneToolbar())
            .navigationTitle(Text(String(format: String(localized: "Preset %lld", comment: "Preset label with index"),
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
        .presentationDetents([.medium, .large])
    }
}

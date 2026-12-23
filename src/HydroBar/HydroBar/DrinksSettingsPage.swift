//
//  DrinksSettingsPage.swift
//  HydroBar
//
//  Réglages › Boissons sur Mac (spec § 3.5), en composants natifs : afficher
//  ou masquer les boissons intégrées (l'eau reste), créer, modifier ou
//  archiver une boisson perso.
//

import SwiftUI

struct DrinksSettingsPage: View {
    @ObservedObject var manager: HydrationManager
    @State private var editing: EditorTarget?

    private enum EditorTarget: Identifiable {
        case new
        case edit(DrinkKind)

        var id: String {
            switch self {
            case .new: return "new"
            case .edit(let drink): return drink.id
            }
        }

        var drink: DrinkKind? {
            if case .edit(let drink) = self { return drink }
            return nil
        }
    }

    var body: some View {
        SettingsPage {
            // Boissons intégrées, sans titre : l'onglet le dit déjà.
            SettingsCard(footer: Text("Hidden drinks no longer appear when you add a drink. Water can't be hidden.",
                                      comment: "Drinks settings footer")) {
                ForEach(DrinkCatalog.builtIns) { drink in
                    LabeledContent {
                        if drink.id != DrinkCatalog.waterID {
                            Toggle(isOn: visibility(of: drink)) { Text(verbatim: manager.drinkName(drink)) }
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.small)
                        }
                    } label: {
                        row(drink)
                    }
                }
            }

            SettingsCard(title: Text("My Drinks", comment: "Settings section: custom drinks")) {
                ForEach(manager.customDrinks.filter { !$0.archived }) { drink in
                    LabeledContent {
                        Button(String(localized: "drinks.edit", defaultValue: "Edit",
                                      comment: "Button that opens the editor of a custom drink (a verb, unlike the Edit menu)")) { editing = .edit(drink) }
                            .controlSize(.small)
                    } label: {
                        row(drink)
                    }
                }
                Button { editing = .new } label: {
                    Label { Text("New Drink", comment: "Drink editor title: new drink") } icon: { Image(systemName: "plus") }
                }
            }
        }
        .sheet(item: $editing) { target in
            DrinkEditor(manager: manager, original: target.drink) { editing = nil }
                .frame(width: 440, height: 680)
        }
    }

    private func row(_ drink: DrinkKind) -> some View {
        HStack(spacing: 10) {
            DrinkIcon(drink: drink, textStyle: .body)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: manager.drinkName(drink))
                // « Compte pour 80 % · Caféine » : les traits des intégrées aussi.
                Text(verbatim: DrinkTraitText.detail(of: drink))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func visibility(of drink: DrinkKind) -> Binding<Bool> {
        Binding(
            get: { !manager.hiddenDrinks.contains(drink.id) },
            set: { shown in
                var hidden = manager.hiddenDrinks
                if shown { hidden.remove(drink.id) } else { hidden.insert(drink.id) }
                manager.hiddenDrinks = hidden
            })
    }
}

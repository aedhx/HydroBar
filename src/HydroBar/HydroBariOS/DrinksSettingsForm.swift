//
//  DrinksSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Boissons (spec § 3.5) : afficher ou masquer les boissons
//  intégrées (l'eau reste), créer, modifier ou archiver une boisson perso.
//  Les coefficients intégrés sont affichés, pas modifiables. Thème système.
//

import SwiftUI

struct DrinksSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    @State private var editing: EditorTarget?
    /// Le thème du système, réappliqué par SettingsSheet : la feuille de
    /// l'éditeur le reprend explicitement, comme la teinte des contrôles.
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.hasFeltSettings) private var hasFeltSettings

    /// Ce que la feuille de l'éditeur ouvre.
    enum EditorTarget: Identifiable {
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

    init(manager: HydrationManager, editing: EditorTarget? = nil) {
        self.manager = manager
        _editing = State(initialValue: editing)
    }

    var body: some View {
        SettingsForm {
            // Boissons intégrées, sans en-tête : le titre de l'écran le dit déjà.
            Section {
                ForEach(DrinkCatalog.builtIns) { drink in
                    if drink.id == DrinkCatalog.waterID {
                        row(drink)
                    } else {
                        Toggle(isOn: visibility(of: drink)) { row(drink) }
                    }
                }
            } footer: {
                Text("Hidden drinks no longer appear when you add a drink. Water can't be hidden.",
                     comment: "Drinks settings footer")
            }

            Section {
                ForEach(manager.customDrinks.filter { !$0.archived }) { drink in
                    Button { editing = .edit(drink) } label: {
                        HStack {
                            row(drink)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                                .accessibilityHidden(true)
                        }
                    }
                    .foregroundStyle(.primary)
                }
                Button { editing = .new } label: {
                    Label { Text("New Drink", comment: "Drink editor title: new drink") } icon: { Image(systemName: "plus") }
                }
            } header: {
                Text("My Drinks", comment: "Settings section: custom drinks")
            }
        }
        .navigationTitle(Text("Drinks", comment: "Settings section and statistics card: drink types"))
        .sheet(item: $editing) { target in
            NavigationStack {
                DrinkEditor(manager: manager, original: target.drink) { editing = nil }
            }
            .tint(colorScheme == .dark ? Brand.waterLight : hasFeltSettings ? Color(FeltPalette.day.accent) : Brand.action)
            .preferredColorScheme(colorScheme)
            .glassSheet()
        }
    }

    private func row(_ drink: DrinkKind) -> some View {
        HStack(spacing: 12) {
            DrinkIcon(drink: drink, textStyle: .body)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: manager.drinkName(drink))
                // « Compte pour 80 % · Caféine » : les traits des intégrées aussi.
                Text(verbatim: DrinkTraitText.detail(of: drink))
                    .font(.footnote)
                    .settingsNote()
            }
        }
        .accessibilityElement(children: .combine)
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

#Preview {
    NavigationStack { DrinksSettingsForm(manager: .shared) }
}

//
//  DrinkEditor.swift
//  HydroBar
//
//  Création et modification d'une boisson perso (spec § 3.2) : nom (1 à 30
//  caractères), ce qu'elle contient (caféine, sucre, alcool : spec Défis
//  « sans X » § 6), icône (liste fermée), teinte (palette), coefficient (0 à
//  120 %, pas de 5 %). « Supprimer » archive. Feuille aux couleurs du système.
//

import SwiftUI

struct DrinkEditor: View {
    @ObservedObject var manager: HydrationManager
    /// `nil` : nouvelle boisson.
    let original: DrinkKind?
    let onDone: () -> Void

    @State private var name: String
    @State private var symbol: String
    @State private var tint: Int
    @State private var factor: Double
    @State private var traits: DrinkTraits
    @State private var confirmsDelete = false

    init(manager: HydrationManager, original: DrinkKind?, onDone: @escaping () -> Void) {
        self.manager = manager
        self.original = original
        self.onDone = onDone
        _name = State(initialValue: original?.name ?? "")
        _symbol = State(initialValue: original?.symbol ?? "cup.and.saucer.fill")
        _tint = State(initialValue: original?.tint ?? DrinkPalette.violet)
        _factor = State(initialValue: original?.factor ?? 1)
        _traits = State(initialValue: original?.traits ?? [])
    }

    private var canSave: Bool { DrinkCatalog.validatedName(name) != nil }
    private var tintColor: Color { Color(drinkTint: DrinkPalette.tint(at: tint)) }
    private var title: Text {
        original == nil ? Text("New Drink", comment: "Drink editor title: new drink")
                        : Text("Edit Drink", comment: "Drink editor title: existing drink")
    }

    var body: some View {
        #if os(macOS)
        // Une feuille Mac n'affiche pas de titre de navigation.
        VStack(spacing: 0) {
            title
                .font(.headline)
                .padding(.top, 16)
            form
        }
        #else
        form
        #endif
    }

    private var form: some View {
        SettingsForm {
            Section {
                TextField(String(localized: "Name", comment: "Drink editor: name field"), text: $name)
                    .onChange(of: name) { _, value in
                        if value.count > DrinkCatalog.maxNameLength { name = String(value.prefix(DrinkCatalog.maxNameLength)) }
                    }
            }

            traitsSection

            Section {
                symbolGrid
            } header: {
                Text("Icon", comment: "Drink editor: symbol picker")
            }

            Section {
                tintGrid
            } header: {
                Text("Color", comment: "Drink editor: tint picker")
            }

            Section {
                LabeledContent {
                    Text(verbatim: factor.formatted(.percent.precision(.fractionLength(0))))
                        .monospacedDigit()
                } label: {
                    Text("Counts toward the goal", comment: "Drink editor: factor slider label")
                }
                Slider(value: $factor, in: DrinkCatalog.factorRange, step: DrinkCatalog.factorStep) {
                    Text("Counts toward the goal", comment: "Drink editor: factor slider label")
                }
                .labelsHidden()
            }

            if let original {
                Section {
                    Button(role: .destructive) { confirmsDelete = true } label: {
                        Text("Delete Drink", comment: "Archive a custom drink")
                    }
                } footer: {
                    Text("Past entries keep this drink. Presets that use it go back to water.",
                         comment: "Explanation under Delete Drink")
                }
                .confirmationDialog(Text("Delete Drink", comment: "Archive a custom drink"),
                                    isPresented: $confirmsDelete) {
                    Button(role: .destructive) {
                        manager.archiveCustomDrink(id: original.id)
                        onDone()
                    } label: {
                        Text("Delete Drink", comment: "Archive a custom drink")
                    }
                } message: {
                    Text("Past entries keep this drink. Presets that use it go back to water.",
                         comment: "Explanation under Delete Drink")
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            #if os(iOS)
            // Titre en Bricolage Grotesque, comme la feuille Réglages.
            ToolbarItem(placement: .principal) {
                title
                    .font(BrandFonts.display(18, relativeTo: .headline))
                    // « Nouvelle boisson » entre « Annuler » et « Enregistrer ».
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
            }
            #endif
            ToolbarItem(placement: .cancellationAction) {
                Button(String(localized: "Cancel", comment: "Cancel button")) { onDone() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(String(localized: "Save", comment: "Save the leave period")) { save() }
                    .disabled(!canSave)
            }
        }
    }

    /// Sous le nom : ce qui définit la boisson, et ce que l'indice de « Sans
    /// alcool » demande de cocher dès la création.
    private var traitsSection: some View {
        Section {
            ForEach(DrinkTraits.all, id: \.rawValue) { trait in
                Toggle(isOn: binding(for: trait)) {
                    Label { Text(verbatim: DrinkTraitText.name(trait)) } icon: { Image(systemName: trait.symbol) }
                }
            }
        } header: {
            Text("Contains", comment: "Drink editor: section above Caffeine, Sugar and Alcohol")
        } footer: {
            Text(verbatim: DrinkTraitText.footer)
        }
    }

    /// Un trait de l'éditeur. Les bits inconnus (version plus récente) restent.
    private func binding(for trait: DrinkTraits) -> Binding<Bool> {
        Binding(get: { traits.contains(trait) },
                set: { isOn in
                    if isOn { traits.insert(trait) } else { traits.remove(trait) }
                })
    }

    /// Six colonnes de symboles ; celui choisi prend la teinte.
    private var symbolGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
            ForEach(DrinkCatalog.customSymbols, id: \.self) { candidate in
                let isSelected = candidate == symbol
                Button { symbol = candidate } label: {
                    Image(systemName: candidate)
                        .font(.system(.title3))
                        .foregroundStyle(isSelected ? tintColor : Color.secondary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(isSelected ? tintColor.opacity(0.18) : .clear))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }

    /// Les dix teintes sur deux rangées : une seule déborderait d'un iPhone.
    private var tintGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
            ForEach(DrinkPalette.tints.indices, id: \.self) { index in
                let isSelected = index == tint
                Button { tint = index } label: {
                    Circle()
                        .fill(Color(drinkTint: DrinkPalette.tints[index]))
                        // Filet discret : la crème reste visible sur fond blanc.
                        .overlay(Circle().strokeBorder(Color.primary.opacity(0.15), lineWidth: 1))
                        .frame(width: 26, height: 26)
                        .overlay(Circle().strokeBorder(Color.primary.opacity(isSelected ? 0.9 : 0), lineWidth: 2)
                            .padding(-5))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Color", comment: "Drink editor: tint picker"))
                .accessibilityValue(Text(verbatim: String(index + 1)))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }

    /// Une boisson archivée ailleurs pendant la modification n'est pas
    /// enregistrée : la feuille se ferme, la boisson a quitté la liste.
    private func save() {
        if let original {
            let current = manager.customDrinks.first { $0.id == original.id }
            if let drink = DrinkCatalog.applyingEdits(to: current, name: name, symbol: symbol,
                                                      tint: tint, factor: factor, traits: traits) {
                manager.saveCustomDrink(drink)
            }
        } else if let drink = DrinkCatalog.newCustom(name: name, symbol: symbol, tint: tint, factor: factor,
                                                     traits: traits, now: Date()) {
            manager.saveCustomDrink(drink)
        }
        onDone()
    }
}

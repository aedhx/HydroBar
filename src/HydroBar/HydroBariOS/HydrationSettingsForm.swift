//
//  HydrationSettingsForm.swift
//  HydroBariOS
//
//  Objectif, objectifs par jour de semaine, unité, presets, mode gourde.
//

import SwiftUI

struct HydrationSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    /// Change à chaque retrait de touche : un enregistrement parti avant le
    /// retrait viserait la touche suivante (voir `removePreset`).
    @State private var presetRemovals = 0

    var body: some View {
        SettingsForm {
            Section {
                AmountRow(manager: manager, title: Text("Your daily goal", comment: "Onboarding step title"),
                          valueMl: manager.defaultTargetMl, rangeMl: HydrationLimits.goal) {
                    manager.targetMl = $0
                }
                if !manager.goalSuggestionsAreOff {
                    GoalOriginButton()
                }
                Picker(selection: Binding(get: { manager.selectedUnit }, set: { manager.selectedUnit = $0 })) {
                    ForEach(AppUnit.allCases, id: \.self) { unit in
                        Text(verbatim: unit.pickerLabel).tag(unit)
                    }
                } label: {
                    Text("Unit", comment: "Settings row: unit used to display amounts")
                }
            } footer: {
                Text("If you're on treatment or a fluid restriction, ask your doctor.",
                     comment: "Medical note under the daily goal setting")
            }

            Section {
                ForEach(orderedWeekdays, id: \.self) { weekday in
                    AmountRow(manager: manager,
                              title: Text(verbatim: Calendar.current.weekdaySymbols[weekday - 1].capitalized),
                              valueMl: manager.weekdayGoals.overrides[weekday],
                              rangeMl: HydrationLimits.goal,
                              placeholderMl: manager.defaultTargetMl,
                              onClear: { setWeekdayGoal(nil, on: weekday) }) {
                        setWeekdayGoal($0, on: weekday)
                    }
                }
            } header: {
                Text("Goal by day of the week", comment: "Settings section title for per-weekday goals")
            } footer: {
                Text("Higher on sports days, lower on weekends. Days without their own goal use the daily goal.",
                     comment: "Explanation of per-weekday goals")
            }

            Section {
                ForEach(manager.presetVolumesMl.indices, id: \.self) { index in
                    let removals = presetRemovals
                    Group {
                        AmountRow(manager: manager,
                                  title: Text(String(format: String(localized: "Preset %lld", comment: "Preset label with index"), index + 1)),
                                  valueMl: manager.presetVolumesMl[index], rangeMl: HydrationLimits.single) {
                            // Une touche a été retirée depuis : cet index ne
                            // désigne plus la même touche.
                            guard removals == presetRemovals else { return }
                            updatePreset(at: index, ml: $0)
                        }
                        // La boisson de la touche : la liste complète, masquées comprises.
                        Picker(selection: Binding(get: { manager.presetDrinkID(at: index) },
                                                  set: { manager.setPresetDrink($0, at: index) })) {
                            ForEach(manager.selectableDrinks) { drink in
                                Label(manager.drinkName(drink), systemImage: drink.symbol).tag(drink.id)
                            }
                        } label: {
                            Text("Drink", comment: "Label: the drink type of a preset")
                        }
                    }
                    // Nouvelles rangées après un retrait : une rangée qui glisse
                    // sur la touche suivante ne garde pas la saisie de l'ancienne.
                    .id(presetRemovals)
                }
                // De 3 à 6 touches (spec Personnalisation § 3.2) : balayer pour retirer.
                .onDelete { offsets in
                    if let index = offsets.first { removePreset(at: index) }
                }
                .deleteDisabled(!manager.canRemoveQuickPreset)
                Button {
                    manager.appendQuickPreset()
                } label: {
                    Label(String(localized: "Add a Key", comment: "Button: add a quick key (from 3 to 6)"),
                          systemImage: "plus.circle")
                }
                .disabled(!manager.canAddQuickPreset)
            } header: {
                Text("Your usual glasses", comment: "Onboarding step title")
            } footer: {
                Text("One tap on a preset logs it. Set them to the glasses and bottles you actually use.",
                     comment: "Onboarding step subtitle (iPhone; the Mac says click)")
            }

            Section {
                Toggle(isOn: Binding(get: { manager.bottleModeEnabled }, set: { manager.bottleModeEnabled = $0 })) {
                    Text("Bottle mode", comment: "Toggle: bottle mode")
                    Text("Drink from a bottle? Log how much of it you've had — a quarter, half, three quarters — and HydroBar records the difference.",
                         comment: "Explanation of bottle mode")
                        .toggleNote()
                }
                if manager.bottleModeEnabled {
                    AmountRow(manager: manager, title: Text("Bottle size", comment: "Bottle mode: capacity label"),
                              valueMl: manager.bottleCapacityMl, rangeMl: Bottle.capacityRange) {
                        manager.bottleCapacityMl = $0
                    }
                }
            }

            Section {
                UsageReasonPicker(manager: manager)
            } footer: {
                if manager.showsSuggestionsOffNote { Text(verbatim: UsageReasonText.suggestionsOffNote) }
            }
        }
        .modifier(KeyboardDoneToolbar())
        .navigationTitle(Text("Hydration", comment: "Settings tab"))
    }

    /// Jours dans l'ordre de la locale (lundi d'abord en France).
    private var orderedWeekdays: [Int] {
        let first = Calendar.current.firstWeekday
        return (0..<7).map { (first - 1 + $0) % 7 + 1 }
    }

    private func updatePreset(at index: Int, ml: Double) {
        manager.setPresetVolume(ml, at: index)
    }

    /// Retirer une touche pendant la saisie d'une autre : la saisie en cours est d'abord
    /// terminée. Si elle ne s'enregistre pas avant le retrait, elle est
    /// abandonnée, jamais écrite sur la touche qui prend sa place.
    private func removePreset(at index: Int) {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        presetRemovals += 1
        manager.removeQuickPreset(at: index)
    }

    private func setWeekdayGoal(_ goal: Double?, on weekday: Int) {
        var goals = manager.weekdayGoals
        goals.overrides[weekday] = goal
        manager.weekdayGoals = goals
    }
}

#Preview {
    NavigationStack { HydrationSettingsForm(manager: .shared) }
}

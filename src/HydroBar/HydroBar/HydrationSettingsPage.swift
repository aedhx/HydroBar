//
//  HydrationSettingsPage.swift
//  HydroBar
//
//  Page « Hydratation » des réglages : l'objectif quotidien à côté de l'anneau
//  du jour, les presets édités sur leurs touches, l'objectif par jour de la
//  semaine et le mode gourde.
//

import SwiftUI

struct HydrationSettingsPage: View {
    @ObservedObject var manager: HydrationManager
    /// Un des objectifs par jour vient d'être refusé : les bornes s'affichent
    /// une fois, sous la rangée.
    @State private var weekdayGoalRejected = false
    /// Change à chaque retrait de touche. Une case garde l'index qu'elle avait
    /// à son dernier affichage : un enregistrement parti avant un retrait
    /// (perte du focus, fermeture de la case) viserait la touche suivante.
    @State private var presetRemovals = 0

    var body: some View {
        SettingsPage {
            goalCard
            streakCard
            reasonCard
            presetsCard
            weekdayGoalsCard
            bottleCard
            ChallengesSettingsCard(manager: manager)
            CoachSettingsCard(manager: manager)
            KnowledgeSettingsCard(goalSuggestionsOff: manager.goalSuggestionsAreOff)
        }
    }

    // MARK: - Objectif

    /// L'anneau du popover, à la progression du jour, et l'objectif en grand.
    private var goalCard: some View {
        SettingsCard(footer: Text("If you're on treatment or a fluid restriction, ask your doctor.",
                                  comment: "Medical note under the daily goal setting")) {
            HStack(spacing: 22) {
                VStack(spacing: 5) {
                    ProgressRingView(manager: manager, diameter: 88, lineWidth: 9, isMiniature: true, theme: manager.effectiveRingTheme)
                    Text(verbatim: "\(manager.displayValue(for: manager.currentMl)) / \(manager.displayValue(for: manager.targetMl))")
                        .font(Theme.Font.caption)
                        .foregroundStyle(.secondary)
                }
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 6) {
                    goalLabel
                        .font(Theme.Font.bodyMedium)
                        .foregroundStyle(.secondary)
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        AmountField(manager: manager, valueMl: manager.defaultTargetMl, rangeMl: HydrationLimits.goal,
                                    fieldWidth: 104, showsUnit: false, isBordered: false) {
                            manager.targetMl = $0
                        }
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .accessibilityLabel(goalLabel)

                        Text(verbatim: manager.selectedUnit.symbol)
                            .font(.system(size: 20, weight: .medium, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    if !manager.goalSuggestionsAreOff {
                        GoalOriginButton()
                            .buttonStyle(.link)
                            .font(.subheadline)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(.vertical, 7)
        }
    }

    private var streakCard: some View {
        SettingsCard {
            Toggle(isOn: Binding(get: { manager.showStreak }, set: { manager.setShowStreak($0) })) {
                Text("Show streak and milestones", comment: "Settings toggle for the streak")
            }
        }
    }

    private var reasonCard: some View {
        SettingsCard(footer: manager.showsSuggestionsOffNote ? Text(verbatim: UsageReasonText.suggestionsOffNote) : nil) {
            UsageReasonPicker(manager: manager)
        }
    }

    private var goalLabel: Text {
        Text("Your daily goal", comment: "Onboarding step title")
    }

    // MARK: - Presets

    /// Les touches du popover (3 à 6), éditées sur place, sur une ou deux
    /// rangées (spec Personnalisation § 3.3).
    private var presetsCard: some View {
        SettingsCard(title: Text("Your usual glasses", comment: "Onboarding step title"),
                     footer: Text("One click on a preset logs it. Set them to the glasses and bottles you actually use.",
                                  comment: "Onboarding step subtitle")) {
            VStack(alignment: .leading, spacing: 12) {
                let volumes = manager.presetVolumesMl
                ForEach(QuickPresetLayout.rows(count: volumes.count, maxPerRow: QuickPresetLayout.macMaxPerRow),
                        id: \.lowerBound) { row in
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(row, id: \.self) { index in
                            // Nouvelles cases après un retrait : une case qui
                            // glisse sur la touche suivante ne garde pas la
                            // saisie de l'ancienne.
                            presetCell(index: index, ml: volumes[index])
                                .id(presetRemovals)
                        }
                    }
                }
                Button {
                    manager.appendQuickPreset()
                } label: {
                    Label(String(localized: "Add a Key", comment: "Button: add a quick key (from 3 to 6)"),
                          systemImage: "plus")
                }
                .disabled(!manager.canAddQuickPreset)
            }
            .padding(.vertical, 5)
        }
    }

    /// Une touche : volume, boisson et « − » (désactivé à 3 touches).
    private func presetCell(index: Int, ml: Double) -> some View {
        let removals = presetRemovals
        return VStack(spacing: 6) {
            AmountField(manager: manager, valueMl: ml, rangeMl: HydrationLimits.single,
                        fieldWidth: 54, isBordered: false) {
                // Une touche a été retirée depuis : cet index ne désigne plus
                // la même touche.
                guard removals == presetRemovals else { return }
                updatePreset(at: index, ml: $0)
            }
            .font(Theme.Font.bodyMedium)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .modifier(PresetSurface())
            .accessibilityLabel(Text(verbatim: HotkeyAction.preset(index).localizedName))

            HStack(spacing: 4) {
                // Menu « Boisson » de la touche (spec § 3.4).
                Picker(selection: Binding(get: { manager.presetDrinkID(at: index) },
                                          set: { manager.setPresetDrink($0, at: index) })) {
                    ForEach(manager.selectableDrinks) { drink in
                        Text(verbatim: manager.drinkName(drink)).tag(drink.id)
                    }
                } label: {
                    Text("Drink", comment: "Label: the drink type of a preset")
                }
                .labelsHidden()
                .controlSize(.small)

                Button {
                    removePreset(at: index)
                } label: {
                    Image(systemName: "minus.circle")
                }
                .buttonStyle(.borderless)
                .disabled(!manager.canRemoveQuickPreset)
                .help(String(localized: "Remove This Key", comment: "Button: remove a quick key (at least 3 stay)"))
                .accessibilityLabel(String(localized: "Remove This Key", comment: "Button: remove a quick key (at least 3 stay)"))
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func updatePreset(at index: Int, ml: Double) {
        manager.setPresetVolume(ml, at: index)
    }

    /// Le « − » sans bordure ne prend pas le focus : la saisie en cours est d'abord
    /// terminée. Si elle ne s'enregistre pas avant le retrait, elle est
    /// abandonnée, jamais écrite sur la touche qui prend sa place.
    private func removePreset(at index: Int) {
        NSApp.keyWindow?.makeFirstResponder(nil)
        presetRemovals += 1
        manager.removeQuickPreset(at: index)
    }

    // MARK: - Objectif par jour de la semaine

    /// Jours dans l'ordre de la locale (lundi d'abord en France).
    private var orderedWeekdays: [Int] {
        let first = Calendar.current.firstWeekday
        return (0..<7).map { (first - 1 + $0) % 7 + 1 }
    }

    /// Une colonne par jour. Un champ vide suit l'objectif quotidien, rappelé
    /// en grisé ; une valeur donne au jour son propre objectif.
    private var weekdayGoalsCard: some View {
        let unit = manager.selectedUnit
        let range = unit.fromMl(HydrationLimits.goal.lowerBound)...unit.fromMl(HydrationLimits.goal.upperBound)
        let format: (Double) -> String = { NumberInput.fieldText($0, fractionDigits: unit.inputFractionDigits) }

        return SettingsCard(title: Text("Goal by day of the week", comment: "Settings section title for per-weekday goals"),
                            footer: Text("Higher on sports days, lower on weekends. Days without their own goal use the daily goal.",
                                         comment: "Explanation of per-weekday goals")) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(orderedWeekdays, id: \.self) { weekday in
                        VStack(spacing: 4) {
                            Text(verbatim: Calendar.current.shortWeekdaySymbols[weekday - 1])
                                .font(Theme.Font.caption)
                                .foregroundStyle(.secondary)
                            ValidatedNumberField(
                                value: manager.weekdayGoals.overrides[weekday].map(unit.fromMl),
                                range: range,
                                format: format,
                                alignment: .center,
                                unit: unit,
                                placeholder: format(unit.fromMl(manager.defaultTargetMl)),
                                onClear: { setWeekdayGoal(nil, on: weekday) },
                                rejection: $weekdayGoalRejected,
                                onCommit: { setWeekdayGoal(manager.mlValue(from: $0), on: weekday) }
                            )
                            .accessibilityLabel(Text(verbatim: Calendar.current.weekdaySymbols[weekday - 1]))
                        }
                    }
                    Text(verbatim: unit.symbol)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 3)
                }

                if weekdayGoalRejected {
                    Text(ValidatedNumberField.boundsHint(range: range, format: format))
                        .font(Theme.Font.footnote)
                        .foregroundStyle(Theme.warning)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func setWeekdayGoal(_ goal: Double?, on weekday: Int) {
        var goals = manager.weekdayGoals
        goals.overrides[weekday] = goal
        manager.weekdayGoals = goals
    }

    // MARK: - Mode gourde

    private var bottleCard: some View {
        SettingsCard {
            Toggle(isOn: Binding(get: { manager.bottleModeEnabled },
                                 set: { manager.bottleModeEnabled = $0 })) {
                Text("Bottle mode", comment: "Toggle: bottle mode")
                Text("Drink from a bottle? Log how much of it you've had — a quarter, half, three quarters — and HydroBar records the difference.",
                     comment: "Explanation of bottle mode")
            }

            if manager.bottleModeEnabled {
                LabeledContent {
                    AmountField(manager: manager, valueMl: manager.bottleCapacityMl, rangeMl: Bottle.capacityRange) {
                        manager.bottleCapacityMl = $0
                    }
                } label: {
                    Text("Bottle size", comment: "Bottle mode: capacity label")
                }
            }
        }
    }
}

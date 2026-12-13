//
//  OnboardingView.swift
//  HydroBar
//
//  Premier lancement (roadmap F8). Avant, l'app apparaissait dans la barre de
//  menu avec un objectif de 2 000 ml et des presets arbitraires, sans
//  explication, et demandait d'emblée l'autorisation des notifications.
//
//  Trois écrans : objectif (avec la suggestion de F21), presets, rappels. C'est
//  au troisième, et seulement si l'utilisateur active les rappels, que
//  l'autorisation des notifications est demandée.
//

import SwiftUI

// MARK: - Vue

struct OnboardingView: View {
    @ObservedObject var manager: HydrationManager
    #if os(macOS)
    @ObservedObject private var launchAtLogin = LaunchAtLoginManager.shared
    #endif
    let onFinish: () -> Void

    @State private var step = 0
    @State private var weightText = ""
    @State private var remindersDenied = false

    private let stepCount = 3
    #if os(iOS)

    /// Vrai dès le premier appui sur « Done » : l'anneau s'envole, et un
    /// second appui ne rappelle pas `onFinish`.
    @State private var isFinishing = false
    /// Champs de preset refusés : les bornes s'affichent une fois sous les
    /// touches, trop étroites pour les porter.
    @State private var rejectedPresets: Set<Int> = []
    @Namespace private var unitSelection
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var weightFieldWidth: CGFloat = 96
    /// Hauteur visible du défilement : chaque étape la remplit au moins, pour
    /// poser son bloc au milieu de la vitre.
    @State private var stepViewportHeight: CGFloat = 0
    /// Preset qui alimente l'anneau d'aperçu de l'étape 2 : le dernier touché
    /// ou modifié, celui du milieu au départ.
    @State private var previewPreset = 1
    #endif

    var body: some View {
        #if os(macOS)
        VStack(alignment: .leading, spacing: 20) {
            Group {
                switch step {
                case 0: goalStep
                case 1: presetsStep
                default: remindersStep
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            footer
        }
        .padding(24)
        .frame(width: 440, height: 400)
        #else
        iosBody
        #endif
    }

    // MARK: Étape 1 — objectif

    #if os(macOS)
    private var goalStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            header(title: String(localized: "Your daily goal", comment: "Onboarding step title"),
                   subtitle: goalSubtitle)

            Picker("", selection: Binding(get: { manager.selectedUnit }, set: { manager.selectedUnit = $0 })) {
                ForEach(AppUnit.allCases, id: \.self) { unit in
                    Text(verbatim: unit.pickerLabel).tag(unit)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                ValidatedNumberField(
                    value: manager.selectedUnit.fromMl(manager.defaultTargetMl),
                    range: displayRange(HydrationLimits.goal),
                    format: formatForInput,
                    onCommit: { manager.targetMl = manager.mlValue(from: $0) }
                )
                .frame(width: 120)
                Text(verbatim: manager.selectedUnit.symbol)
                    .foregroundColor(.secondary)
            }

            Divider()

            // Suggestion (F21)
            Text("Not sure? Get a suggestion from your weight.",
                 comment: "Onboarding: goal suggestion prompt")
                .font(Theme.Font.calloutMedium)
            HStack(spacing: 8) {
                TextField("", text: $weightText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 80)
                Text(verbatim: GoalSuggestion.prefersPounds() ? "lb" : "kg")
                    .foregroundColor(.secondary)
                if let suggestion = suggestedGoal {
                    Button(String(format: String(localized: "Use %@", comment: "Onboarding: apply the suggested goal; %@ is an amount"),
                                  manager.displayValue(for: suggestion))) {
                        manager.targetMl = suggestion
                    }
                }
            }
            Text("About 30 ml per kilogram. A starting point, not medical advice: activity, heat and diet change your needs. Your weight is not saved.",
                 comment: "Onboarding: goal suggestion disclaimer")
                .font(Theme.Font.caption)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
    #endif

    private var goalSubtitle: String {
        #if os(macOS)
        String(localized: "HydroBar shows your progress toward it all day, right in the menu bar.",
               comment: "Onboarding step subtitle")
        #else
        String(localized: "HydroBar shows your progress toward it all day, on your iPhone and in its widgets.",
               comment: "Onboarding step subtitle (iPhone; the Mac says menu bar)")
        #endif
    }

    private var suggestedGoal: Double? {
        guard let value = NumberInput.parse(weightText) else { return nil }
        let kilograms = GoalSuggestion.prefersPounds() ? GoalSuggestion.kilograms(fromPounds: value) : value
        return GoalSuggestion.goalMl(forWeightKg: kilograms)
    }

    // MARK: Étape 2 — presets

    #if os(macOS)
    private var presetsStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            header(title: String(localized: "Your usual glasses", comment: "Onboarding step title"),
                   subtitle: presetsSubtitle)

            HStack(spacing: 12) {
                ForEach(Array(manager.presetsMl.enumerated()), id: \.offset) { index, preset in
                    VStack(spacing: 4) {
                        ValidatedNumberField(
                            value: manager.selectedUnit.fromMl(preset),
                            range: displayRange(HydrationLimits.single),
                            format: formatForInput,
                            alignment: .center,
                            onCommit: { updatePreset(at: index, displayValue: $0) }
                        )
                        Text(String(format: String(localized: "Preset %lld", comment: "Preset label with index"), index + 1))
                            .font(Theme.Font.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            Label {
                Text("You can give each preset a global keyboard shortcut in Settings.",
                     comment: "Onboarding: hint about keyboard shortcuts")
            } icon: {
                Image(systemName: "keyboard")
            }
            .font(Theme.Font.callout)
            .foregroundColor(.secondary)
        }
    }
    #endif

    private var presetsSubtitle: String {
        #if os(macOS)
        String(localized: "One click on a preset logs it. Set them to the glasses and bottles you actually use.",
               comment: "Onboarding step subtitle")
        #else
        String(localized: "One tap on a preset logs it. Set them to the glasses and bottles you actually use.",
               comment: "Onboarding step subtitle (iPhone; the Mac says click)")
        #endif
    }

    // MARK: Étape 3 — rappels

    private var remindersSubtitle: String {
        #if os(macOS)
        String(localized: "HydroBar can remind you to drink when you haven't logged anything for a while. macOS will ask for your permission.",
               comment: "Onboarding step subtitle")
        #else
        String(localized: "HydroBar can remind you to drink when you haven't logged anything for a while. iOS will ask for your permission.",
               comment: "Onboarding step subtitle (iPhone; the Mac says macOS)")
        #endif
    }

    private var remindersDeniedLabel: String {
        #if os(macOS)
        String(localized: "Notifications are turned off for HydroBar in System Settings.",
               comment: "Shown when the user enables reminders but notifications are denied")
        #else
        String(localized: "Notifications are turned off for HydroBar in Settings.",
               comment: "iPhone: shown when the user enables reminders but notifications are denied (the iOS Settings app, not macOS System Settings)")
        #endif
    }

    #if os(macOS)
    private var remindersStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            header(title: String(localized: "Reminders", comment: "Onboarding step title"),
                   subtitle: remindersSubtitle)

            Toggle(String(localized: "Enable reminders", comment: "Toggle label to enable reminders"),
                   isOn: Binding(
                    get: { manager.notificationsEnabled },
                    set: { newValue in
                        manager.setRemindersEnabled(newValue) { granted in
                            remindersDenied = newValue && !granted
                        }
                    }))
                .toggleStyle(.switch)

            if remindersDenied {
                Button(remindersDeniedLabel) {
                    manager.openNotificationSettings()
                }
                .buttonStyle(.link)
                .font(Theme.Font.caption)
            }

            Toggle(String(localized: "Launch at login", comment: "Toggle label for launching the app at login"),
                   isOn: Binding(get: { launchAtLogin.isEnabled }, set: { launchAtLogin.setEnabled($0) }))
                .toggleStyle(.switch)
        }
        .onAppear { launchAtLogin.refresh() }
    }
    #endif

    // MARK: Pied de page

    #if os(macOS)
    private var footer: some View {
        HStack {
            // Indicateur d'étape
            HStack(spacing: 6) {
                ForEach(0..<stepCount, id: \.self) { index in
                    Circle()
                        .fill(index == step ? Color.accentColor : Color.secondary.opacity(0.3))
                        .frame(width: 7, height: 7)
                }
            }
            .accessibilityElement()
            .accessibilityLabel(Text(String(format: String(localized: "Step %lld of %lld", comment: "Onboarding progress for VoiceOver"),
                                            step + 1, stepCount)))

            Spacer()

            if step > 0 {
                Button(String(localized: "Back", comment: "Onboarding navigation")) { step -= 1 }
            }
            if step < stepCount - 1 {
                Button(String(localized: "Next", comment: "Onboarding navigation")) { step += 1 }
                    .keyboardShortcut(.defaultAction)
            } else {
                Button(String(localized: "Done", comment: "Onboarding navigation")) { onFinish() }
                    .keyboardShortcut(.defaultAction)
            }
        }
    }
    #endif

    // MARK: Utilitaires

    #if os(macOS)
    private func header(title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 20, weight: .semibold))
            Text(subtitle)
                .font(Theme.Font.body)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
    #endif

    private func displayRange(_ mlRange: ClosedRange<Double>) -> ClosedRange<Double> {
        let unit = manager.selectedUnit
        return unit.fromMl(mlRange.lowerBound)...unit.fromMl(mlRange.upperBound)
    }

    private func formatForInput(_ value: Double) -> String {
        NumberInput.fieldText(value, fractionDigits: manager.selectedUnit.inputFractionDigits)
    }

    private func updatePreset(at index: Int, displayValue: Double) {
        var presets = manager.presetsMl
        guard presets.indices.contains(index) else { return }
        presets[index] = manager.mlValue(from: displayValue)
        manager.presetsMl = presets
    }
}
#if os(iOS)

// MARK: - iPhone

/// L'accueil iPhone dans le monde du site (spec § 4.2) : le fond d'écran, une
/// vitre sombre, les titres en Bricolage, le nombre géant de l'objectif, le
/// contrôle segmenté et les touches du site. La logique des étapes, les
/// liaisons et les chaînes sont celles du Mac ; seul l'habillage change.
extension OnboardingView {
    var iosBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Hors du défilement : l'anneau reste en place d'une étape à
            // l'autre et peut s'envoler à la fin sans être coupé.
            progressRow
                .padding(.horizontal, 22)
                .padding(.top, 22)
                .zIndex(1)

            ScrollView {
                // Superposées le temps d'une transition, l'étape qui part et
                // celle qui arrive ne se poussent pas.
                ZStack(alignment: .topLeading) {
                    Group {
                        switch step {
                        case 0: iosGoalStep
                        case 1: iosPresetsStep
                        default: iosRemindersStep
                        }
                    }
                    .id(step)
                    .transition(stepTransition)
                }
                .padding(.horizontal, 22)
                .padding(.top, Self.stepInsets.top)
                .padding(.bottom, Self.stepInsets.bottom)
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { stepViewportHeight = $0 }
            // Sur le défilement et non sur tout l'écran : posée plus haut,
            // la barre du clavier décalait la vitre d'une trentaine de points.
            .modifier(KeyboardDoneToolbar())

            iosFooter
        }
        .frame(maxWidth: 560, maxHeight: .infinity)
        // La vitre en fond plutôt qu'en découpe : l'anneau qui grandit à la
        // fin déborde sur le fond d'écran.
        .background { Color.clear.glassPane(.dark) }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background { WallpaperView().ignoresSafeArea() }
        .foregroundStyle(Brand.labelOnDark)
        .tint(Brand.action)
        .environment(\.colorScheme, .dark)
        .sensoryFeedback(.selection, trigger: step)
        .sensoryFeedback(.success, trigger: isFinishing) { _, finishing in finishing }
        .onAppear(perform: applyDebugStep)
    }

    private static let stepInsets = (top: CGFloat(18), bottom: CGFloat(20))

    private var stepTransition: AnyTransition {
        reduceMotion ? .identity
            : .asymmetric(insertion: .opacity.combined(with: .offset(y: 14)), removal: .opacity)
    }

    // MARK: Progression

    /// Le petit anneau d'eau, rempli d'un tiers par étape, et « Step 1 of 3 ».
    private var progressRow: some View {
        let label = String(format: String(localized: "Step %lld of %lld", comment: "Onboarding progress for VoiceOver"),
                           step + 1, stepCount)
        return HStack(spacing: 10) {
            WaterRingView(state: WaterRingState(progress: Double(step + 1) / Double(stepCount),
                                                paceFraction: nil,
                                                tiltRadians: 0,
                                                wavePhase: 0.9,
                                                isGoalReached: false,
                                                bubbles: false),
                          percentText: "",
                          accessibilityLabel: label)
                .frame(width: 36, height: 36)
                .scaleEffect(isFinishing ? 4 : 1)
                .opacity(isFinishing ? 0 : 1)
            Text(verbatim: label)
                .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark2)
                .monospacedDigit()
                .contentTransition(.numericText())
                .opacity(isFinishing ? 0 : 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    // MARK: Étape 1 — objectif

    private var iosGoalStep: some View {
        stepLayout(title: String(localized: "Your daily goal", comment: "Onboarding step title"),
                   subtitle: goalSubtitle) {
            unitPicker
            goalField
            suggestionCard
        }
    }

    /// Le contrôle segmenté du site : un puits `fill`, le segment choisi en
    /// bleu action qui glisse d'une unité à l'autre.
    private var unitPicker: some View {
        let well = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let segments = HStack(spacing: 0) {
            ForEach(AppUnit.allCases, id: \.self) { unit in
                unitSegment(unit)
            }
        }
        .padding(5)

        // Aux tailles d'accessibilité, les cinq unités ne tiennent plus : les
        // segments défilent dans le puits.
        return ViewThatFits(in: .horizontal) {
            segments
                .background(well.fill(Brand.fill))
            ScrollView(.horizontal) { segments }
                .scrollIndicators(.hidden)
                .background(well.fill(Brand.fill))
                .clipShape(well)
        }
        .sensoryFeedback(.selection, trigger: manager.selectedUnit)
    }

    private func unitSegment(_ unit: AppUnit) -> some View {
        let isSelected = manager.selectedUnit == unit
        return Button {
            withAnimation(reduceMotion ? nil : Brand.uiCurve(0.25)) {
                manager.selectedUnit = unit
            }
        } label: {
            Text(verbatim: unit.pickerLabel)
                .font(BrandFonts.text(16, weight: .bold, relativeTo: .callout))
                .foregroundStyle(isSelected ? Color.white : Brand.labelOnDark2)
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Brand.action)
                            .shadow(color: .black.opacity(0.14), radius: 3, y: 2)
                            .matchedGeometryEffect(id: "selectedUnit", in: unitSelection)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// Le nombre géant, modifiable, suivi de son unité.
    private var goalField: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            ValidatedNumberField(
                value: manager.selectedUnit.fromMl(manager.defaultTargetMl),
                range: displayRange(HydrationLimits.goal),
                format: formatForInput,
                isBordered: false,
                onCommit: { manager.targetMl = manager.mlValue(from: $0) }
            )
            .font(BrandFonts.display(56, weight: .bold, relativeTo: .largeTitle))
            .monospacedDigit()
            .fixedSize()
            Text(verbatim: manager.selectedUnit.symbol)
                .font(BrandFonts.display(26, weight: .bold, relativeTo: .title))
                .foregroundStyle(Brand.labelOnDark2)
        }
    }

    /// Suggestion d'après le poids (F21), sur une plaque claire de la vitre.
    private var suggestionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Not sure? Get a suggestion from your weight.",
                 comment: "Onboarding: goal suggestion prompt")
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .callout))
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                TextField("", text: $weightText)
                    .keyboardType(.decimalPad)
                    .font(BrandFonts.text(17, weight: .semibold, relativeTo: .body))
                    .monospacedDigit()
                    .padding(.horizontal, 12)
                    .frame(width: weightFieldWidth)
                    .frame(minHeight: 44)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Brand.fill))
                    .accessibilityLabel(Text("Not sure? Get a suggestion from your weight.",
                                             comment: "Onboarding: goal suggestion prompt"))
                Text(verbatim: GoalSuggestion.prefersPounds() ? "lb" : "kg")
                    .font(BrandFonts.text(17, relativeTo: .body))
                    .foregroundStyle(Brand.labelOnDark2)
                Spacer(minLength: 0)
                if let suggestion = suggestedGoal {
                    useSuggestionKey(suggestion)
                }
            }
            Text("About 30 ml per kilogram. A starting point, not medical advice: activity, heat and diet change your needs. Your weight is not saved.",
                 comment: "Onboarding: goal suggestion disclaimer")
                .font(BrandFonts.text(13, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.06)))
    }

    private func useSuggestionKey(_ suggestion: Double) -> some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        return Button {
            manager.targetMl = suggestion
        } label: {
            Text(String(format: String(localized: "Use %@", comment: "Onboarding: apply the suggested goal; %@ is an amount"),
                        manager.displayValue(for: suggestion)))
                .font(BrandFonts.text(15, weight: .bold, relativeTo: .subheadline))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(shape.fill(Brand.waterTint))
                .overlay(shape.strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
                .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
    }

    // MARK: Étape 2 — presets

    private var iosPresetsStep: some View {
        stepLayout(title: String(localized: "Your usual glasses", comment: "Onboarding step title"),
                   subtitle: presetsSubtitle) {
            // Le plateau des presets du site : une plaque qui porte les touches.
            HStack(alignment: .top, spacing: 10) {
                ForEach(Array(manager.presetsMl.enumerated()), id: \.offset) { index, preset in
                    VStack(spacing: 10) {
                        presetKey(index: index, preset: preset)
                            // Toucher une touche (ou son champ) choisit le
                            // preset de l'aperçu.
                            .simultaneousGesture(TapGesture().onEnded { selectPreview(index) })
                        Text(String(format: String(localized: "Preset %lld", comment: "Preset label with index"), index + 1))
                            .font(BrandFonts.text(13, weight: .medium, relativeTo: .footnote))
                            .foregroundStyle(Brand.labelOnDark2)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.06)))

            presetPreview

            // Les touches sont trop étroites pour les bornes : elles
            // s'affichent une fois, en dessous.
            if !rejectedPresets.isEmpty {
                Text(ValidatedNumberField.boundsHint(range: displayRange(HydrationLimits.single), format: formatForInput))
                    .font(BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
                    .foregroundStyle(.orange)
            }
        }
    }

    /// Une touche du site (`waterTint`, filet blanc à 14 %) qui porte le
    /// champ du preset.
    private func presetKey(index: Int, preset: Double) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return VStack(spacing: 2) {
            ValidatedNumberField(
                value: manager.selectedUnit.fromMl(preset),
                range: displayRange(HydrationLimits.single),
                format: formatForInput,
                alignment: .center,
                isBordered: false,
                rejection: Binding(
                    get: { rejectedPresets.contains(index) },
                    set: { rejected in
                        if rejected { rejectedPresets.insert(index) } else { rejectedPresets.remove(index) }
                    }),
                onCommit: {
                    updatePreset(at: index, displayValue: $0)
                    selectPreview(index)
                }
            )
            .font(BrandFonts.display(30, weight: .bold, relativeTo: .title))
            .monospacedDigit()
            Text(verbatim: manager.selectedUnit.symbol)
                .font(BrandFonts.text(14, weight: .semibold, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity)
        .background(shape.fill(Brand.waterTint))
        .overlay {
            // Le preset de l'aperçu porte un liseré d'eau claire.
            if index == shownPreviewPreset {
                shape.strokeBorder(Brand.waterLight.opacity(0.85), lineWidth: 2)
            } else {
                shape.strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
            }
        }
        .contentShape(shape)
        .animation(reduceMotion ? nil : Brand.uiCurve(0.25), value: shownPreviewPreset)
    }

    /// L'index de l'aperçu, ramené dans les bornes si la liste raccourcit.
    private var shownPreviewPreset: Int {
        min(max(previewPreset, 0), max(manager.presetsMl.count - 1, 0))
    }

    private func selectPreview(_ index: Int) {
        withAnimation(reduceMotion ? nil : Brand.uiCurve(0.6)) { previewPreset = index }
    }

    /// Ce qu'un verre représente dans la journée : l'anneau d'eau rempli de
    /// preset / objectif, et « 25 cl / 200 cl » dessous. Décoratif.
    private var presetPreview: some View {
        let presets = manager.presetsMl
        let goal = manager.defaultTargetMl
        let amount = presets.indices.contains(shownPreviewPreset) ? presets[shownPreviewPreset] : 0
        let progress = goal > 0 ? min(amount / goal, 1) : 0
        return VStack(spacing: 12) {
            WaterRingView(state: WaterRingState(progress: progress,
                                                paceFraction: nil,
                                                tiltRadians: 0,
                                                wavePhase: 0.9,
                                                isGoalReached: false,
                                                bubbles: false),
                          // Même mise en forme que l'anneau d'Aujourd'hui.
                          percentText: "\(Int((progress * 100).rounded()))%",
                          accessibilityLabel: "")
                .aspectRatio(1, contentMode: .fit)
                .containerRelativeFrame(.horizontal) { width, _ in width * 0.52 }
                .animation(reduceMotion ? nil : Brand.uiCurve(0.6), value: progress)
            Text("\(manager.displayValue(for: amount)) / \(manager.displayValue(for: goal))")
                .font(BrandFonts.text(15, weight: .medium, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark2)
                .monospacedDigit()
                .contentTransition(.numericText(value: amount))
        }
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }

    // MARK: Étape 3 — rappels

    private var iosRemindersStep: some View {
        stepLayout(title: String(localized: "Reminders", comment: "Onboarding step title"),
                   subtitle: remindersSubtitle) {
            reminderPreview

            Toggle(isOn: Binding(
                get: { manager.notificationsEnabled },
                set: { newValue in
                    manager.setRemindersEnabled(newValue) { granted in
                        remindersDenied = newValue && !granted
                    }
                })) {
                Text(String(localized: "Enable reminders", comment: "Toggle label to enable reminders"))
                    .font(BrandFonts.text(17, weight: .semibold, relativeTo: .body))
            }
            .tint(Brand.action)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.06)))

            if remindersDenied {
                Button(remindersDeniedLabel) {
                    manager.openNotificationSettings()
                }
                .buttonStyle(.plain)
                .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.waterLight)
                .multilineTextAlignment(.leading)
            }
        }
    }

    /// Les rappels tels qu'ils arriveront, sur la plaque de notification du
    /// site : un rappel ordinaire et le dernier appel du soir, avec les
    /// textes que l'app envoie vraiment (ReminderContent), calculés pour une
    /// journée type d'après l'objectif et la plage active. Décoratif :
    /// VoiceOver lit déjà le sous-titre.
    private var reminderPreview: some View {
        let goal = manager.defaultTargetMl
        let rules = manager.todayRules
        let endHour = max(rules.endHour, rules.startHour + 2)
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let midday = today.addingTimeInterval(Double(rules.startHour + endHour) / 2 * 3_600)
        let lastCall = today.addingTimeInterval(Double(endHour) * 3_600 - ReminderContent.lastCallLead)
        let reminder = ReminderContent.message(
            at: midday, now: midday,
            day: ReminderContent.Day(currentMl: goal * 0.6, targetMl: goal,
                                     startHour: rules.startHour, endHour: endHour),
            calendar: calendar, format: manager.displayValue(for:))
        let lastCallBody = ReminderContent.lastCallBody(
            day: ReminderContent.Day(currentMl: goal * 0.8, targetMl: goal,
                                     startHour: rules.startHour, endHour: endHour),
            format: manager.displayValue(for:))
        return VStack(spacing: 10) {
            OnboardingReminderPlate(title: "HydroBar",
                                    time: midday.formatted(date: .omitted, time: .shortened),
                                    message: reminder.body)
            OnboardingReminderPlate(title: String(localized: "Last Call", comment: "Last call notification title"),
                                    time: lastCall.formatted(date: .omitted, time: .shortened),
                                    message: lastCallBody)
        }
        .accessibilityHidden(true)
    }

    // MARK: Pied de page

    private var iosFooter: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let isLast = step == stepCount - 1
        return HStack(spacing: 10) {
            if step > 0 {
                Button { go(to: step - 1) } label: {
                    Text(String(localized: "Back", comment: "Onboarding navigation"))
                        .font(BrandFonts.text(17, weight: .semibold, relativeTo: .headline))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 12)
                        .frame(minHeight: 56)
                        .background(shape.fill(Brand.glassControl))
                        .overlay(shape.strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
                        .contentShape(shape)
                }
                .buttonStyle(PressableStyle())
                .transition(.opacity)
            }
            Button { isLast ? finish() : go(to: step + 1) } label: {
                Text(isLast ? String(localized: "Done", comment: "Onboarding navigation")
                            : String(localized: "Next", comment: "Onboarding navigation"))
                    .font(BrandFonts.text(18, weight: .bold, relativeTo: .headline))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(shape.fill(Brand.action))
                    .overlay(shape.strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
                    .contentShape(shape)
            }
            .buttonStyle(PressableStyle())
        }
        .disabled(isFinishing)
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 16)
        .overlay(alignment: .top) {
            Rectangle().fill(Color.white.opacity(0.12)).frame(height: 1)
        }
    }

    // MARK: Utilitaires iPhone

    /// Mise en page commune aux trois étapes : le titre en haut, au même
    /// endroit d'une étape à l'autre, et le bloc interactif au milieu de la
    /// place qui reste. Quand le contenu dépasse (Dynamic Type, clavier), les
    /// marges tombent à leur minimum et l'étape défile.
    private func stepLayout<Content: View>(title: String, subtitle: String,
                                           @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            iosHeader(title: title, subtitle: subtitle)
            Spacer(minLength: 24)
            VStack(alignment: .leading, spacing: 22) {
                content()
            }
            Spacer(minLength: 24)
        }
        .frame(minHeight: max(stepViewportHeight - Self.stepInsets.top - Self.stepInsets.bottom, 0),
               alignment: .topLeading)
    }

    private func iosHeader(title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(BrandFonts.display(30, relativeTo: .largeTitle))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(BrandFonts.text(17, relativeTo: .body))
                .foregroundStyle(Brand.labelOnDark2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func go(to newStep: Int) {
        // La perte du focus valide le champ en cours avant qu'il ne parte.
        dismissKeyboard()
        withAnimation(reduceMotion ? nil : Brand.uiCurve(0.45)) {
            step = newStep
        }
    }

    /// « Done » : l'anneau grandit et s'efface, puis l'accueil se ferme. Un
    /// second appui pendant l'envol ne fait rien : `onFinish` n'est appelé
    /// qu'une fois.
    private func finish() {
        guard !isFinishing else { return }
        dismissKeyboard()
        if reduceMotion {
            isFinishing = true
            onFinish()
            return
        }
        withAnimation(Brand.uiCurve(0.6), completionCriteria: .logicallyComplete) {
            isFinishing = true
        } completion: {
            onFinish()
        }
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    /// Debug : `-HBOnboardingStep 1|2|3` ouvre l'accueil à une étape donnée,
    /// pour les captures au simulateur.
    private func applyDebugStep() {
        #if DEBUG
        let requested = UserDefaults.standard.integer(forKey: "HBOnboardingStep")
        if (1...stepCount).contains(requested) { step = requested - 1 }
        #endif
    }
}

/// Une notification sur la plaque du site (`glassPane(.plate)`), pour
/// l'aperçu de l'étape Rappels. Propre à l'accueil : la vraie plaque de
/// notification de l'app viendra ailleurs.
private struct OnboardingReminderPlate: View {
    let title: String
    let time: String
    let message: String
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 48

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "drop.fill")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: iconSize, height: iconSize)
                .background(RoundedRectangle(cornerRadius: iconSize * 0.24, style: .continuous).fill(Brand.action))
                .overlay(RoundedRectangle(cornerRadius: iconSize * 0.24, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(verbatim: title)
                        .font(BrandFonts.text(17, weight: .bold, relativeTo: .headline))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Text(verbatim: time)
                        .font(BrandFonts.text(13, weight: .medium, relativeTo: .footnote))
                        .foregroundStyle(Brand.labelOnDark2)
                        .monospacedDigit()
                }
                Text(verbatim: message)
                    .font(BrandFonts.text(17, relativeTo: .body))
                    .foregroundStyle(Brand.labelOnDark2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { Color.clear.glassPane(.plate, cornerRadius: 22) }
    }
}
#endif

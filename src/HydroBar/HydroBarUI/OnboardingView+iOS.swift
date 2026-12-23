//
//  OnboardingView+iOS.swift
//  HydroBar
//
//  L'accueil iPhone. OnboardingView garde l'état commun avec le Mac (étape,
//  poids, refus des notifications), les textes et les calculs, et les passe ici.
//

#if os(iOS)
import SwiftUI

/// L'accueil iPhone dans le monde du site (spec § 4.2) : le fond d'écran, une
/// vitre sombre, les titres en Bricolage, le nombre géant de l'objectif, le
/// contrôle segmenté et les touches du site. La logique des étapes, les
/// liaisons et les chaînes sont celles du Mac ; seul l'habillage change.
struct PhoneOnboardingView: View {
    @ObservedObject var manager: HydrationManager
    @Binding var step: Int
    @Binding var weightText: String
    @Binding var remindersDenied: Bool
    /// La raison de l'étape 1, partagée avec OnboardingView.
    @Binding var reason: UsageReason?
    /// La disposition d'Aujourd'hui, choisie à l'étape 4 et écrite à « Terminé ».
    @Binding var layout: TodayLayout
    let stepCount: Int
    let goalSubtitle: String
    let presetsSubtitle: String
    let remindersSubtitle: String
    let remindersDeniedLabel: String
    let suggestedGoal: Double?
    let displayRange: (ClosedRange<Double>) -> ClosedRange<Double>
    let formatForInput: (Double) -> String
    let updatePreset: (_ index: Int, _ displayValue: Double) -> Void
    let onFinish: () -> Void
    /// « Voir les défis » (page « Et aussi ») ; `nil` : pas de bouton.
    let onShowChallenges: (() -> Void)?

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
    /// Étape 4 : le dernier préréglage choisi. Une combinaison libre se montre
    /// dans sa miniature.
    @State var basePreset: TodayPreset

    /// Écrit à la main : avec des états `private`, l'implicite serait privé.
    init(manager: HydrationManager, step: Binding<Int>, weightText: Binding<String>, remindersDenied: Binding<Bool>,
         reason: Binding<UsageReason?>, layout: Binding<TodayLayout>,
         stepCount: Int, goalSubtitle: String, presetsSubtitle: String,
         remindersSubtitle: String, remindersDeniedLabel: String, suggestedGoal: Double?,
         displayRange: @escaping (ClosedRange<Double>) -> ClosedRange<Double>,
         formatForInput: @escaping (Double) -> String,
         updatePreset: @escaping (_ index: Int, _ displayValue: Double) -> Void,
         onFinish: @escaping () -> Void, onShowChallenges: (() -> Void)?) {
        self.manager = manager
        _step = step
        _weightText = weightText
        _remindersDenied = remindersDenied
        _reason = reason
        _layout = layout
        _basePreset = State(initialValue: layout.wrappedValue.closestPreset)
        self.stepCount = stepCount
        self.goalSubtitle = goalSubtitle
        self.presetsSubtitle = presetsSubtitle
        self.remindersSubtitle = remindersSubtitle
        self.remindersDeniedLabel = remindersDeniedLabel
        self.suggestedGoal = suggestedGoal
        self.displayRange = displayRange
        self.formatForInput = formatForInput
        self.updatePreset = updatePreset
        self.onFinish = onFinish
        self.onShowChallenges = onShowChallenges
    }

    var body: some View {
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
                        switch OnboardingStep.at(step) {
                        case .reason: iosReasonStep
                        case .goal: iosGoalStep
                        case .presets: iosPresetsStep
                        case .layout: iosLayoutStep
                        case .reminders: iosRemindersStep
                        case .also: iosAlsoStep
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
        .background { Color.clear.cardSurface(.card) }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background { WallpaperView(style: manager.effectiveWallpaper).ignoresSafeArea() }
        .foregroundStyle(Brand.labelOnDark)
        .tint(Brand.action)
        .environment(\.colorScheme, .dark)
        .gatedSensoryFeedback(.selection, trigger: step)
        .gatedSensoryFeedback(.success, trigger: isFinishing) { _, finishing in finishing }
    }
}

extension PhoneOnboardingView {
    private static let stepInsets = (top: CGFloat(18), bottom: CGFloat(20))

    private var stepTransition: AnyTransition {
        reduceMotion ? .identity
            : .asymmetric(insertion: .opacity.combined(with: .offset(y: 14)), removal: .opacity)
    }

    // MARK: Progression

    /// Le petit anneau d'eau, rempli d'une part égale par étape, et « Step 1 of 6 ».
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

    // MARK: Étape 1 — raison

    /// « Qu'est-ce qui vous amène ? » : cinq boutons pleine largeur, un seul
    /// choix. Le choix ne règle rien tout de suite (spec § 3) ; il prépare
    /// les étapes suivantes et n'est enregistré qu'à « Terminé ».
    private var iosReasonStep: some View {
        stepLayout(title: UsageReasonText.question, subtitle: UsageReasonText.onboardingSubtitle) {
            VStack(spacing: 10) {
                ForEach(UsageReason.allCases, id: \.self) { item in
                    reasonButton(item)
                }
            }
            .gatedSensoryFeedback(.selection, trigger: reason)
        }
    }

    /// Une touche du site : `inset` au repos, `waterTint` et liseré d'eau
    /// claire une fois choisie, avec une coche. VoiceOver l'annonce
    /// « sélectionné ».
    private func reasonButton(_ item: UsageReason) -> some View {
        let isSelected = reason == item
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Button {
            withAnimation(reduceMotion ? nil : Brand.uiCurve(0.25)) { reason = item }
        } label: {
            HStack(spacing: 12) {
                Text(verbatim: item.label)
                    .font(BrandFonts.text(17, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(Brand.labelOnDark)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(isSelected ? Brand.waterLight : Brand.labelOnDark2.opacity(0.6))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(shape.fill(isSelected ? Brand.waterTint : Brand.inset))
            .overlay {
                if isSelected {
                    shape.strokeBorder(Brand.waterLight.opacity(0.85), lineWidth: 2)
                } else {
                    shape.strokeBorder(Brand.keyRim, lineWidth: 1)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: Étape 2 — objectif

    private var iosGoalStep: some View {
        stepLayout(title: String(localized: "Your daily goal", comment: "Onboarding step title"),
                   subtitle: goalSubtitle) {
            unitPicker
            goalField
            if reason == .medical {
                doctorNoteCard
            } else {
                suggestionCard
            }
        }
    }

    /// Avis médical : la suggestion d'après le poids laisse place à la note
    /// sur le médecin. Aucun calcul, rien ne pousse à boire plus.
    private var doctorNoteCard: some View {
        Label {
            Text(verbatim: UsageReasonText.doctorNote)
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .callout))
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "stethoscope")
                .foregroundStyle(Brand.waterLight)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Brand.inset))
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
        .gatedSensoryFeedback(.selection, trigger: manager.selectedUnit)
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
                unit: manager.selectedUnit,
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
                TextField("", text: $weightText,
                          prompt: Text(verbatim: GoalSuggestion.prefersPounds() ? "154" : "70")
                              .foregroundStyle(Brand.labelOnDark2.opacity(0.75)))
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
            // Sport ou chaleur : la suggestion compte 500 ml de plus, et le dit.
            if reason == .active {
                Text(verbatim: UsageReasonText.activeExtraNote(
                    amount: manager.displayValue(for: UsageReason.active.goalSuggestionExtraMl)))
                    .font(BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
                    .foregroundStyle(Brand.waterLight)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("About 30 ml per kilogram. A starting point, not medical advice: activity, heat and diet change your needs. Your weight is not saved.",
                 comment: "Onboarding: goal suggestion disclaimer")
                .font(BrandFonts.text(13, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Brand.inset))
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
                .overlay(shape.strokeBorder(Brand.keyRim, lineWidth: 1))
                .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
    }

    // MARK: Étape 3 — presets

    private var iosPresetsStep: some View {
        stepLayout(title: String(localized: "Your usual glasses", comment: "Onboarding step title"),
                   subtitle: presetsSubtitle) {
            // Le plateau des presets du site : une plaque qui porte les touches.
            HStack(alignment: .top, spacing: 10) {
                ForEach(Array(manager.presetVolumesMl.enumerated()), id: \.offset) { index, preset in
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
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Brand.inset))

            presetPreview

            // Les touches sont trop étroites pour les bornes : elles
            // s'affichent une fois, en dessous.
            if !rejectedPresets.isEmpty {
                Text(ValidatedNumberField.boundsHint(range: displayRange(HydrationLimits.single), format: formatForInput))
                    .font(BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
                    .foregroundStyle(Theme.warning)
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
                unit: manager.selectedUnit,
                isBordered: false,
                rejection: Binding(
                    get: { rejectedPresets.contains(index) },
                    set: { rejected in
                        if rejected { rejectedPresets.insert(index) } else { rejectedPresets.remove(index) }
                    }),
                onCommit: {
                    updatePreset(index, $0)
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
                shape.strokeBorder(Brand.keyRim, lineWidth: 1)
            }
        }
        .contentShape(shape)
        .animation(reduceMotion ? nil : Brand.uiCurve(0.25), value: shownPreviewPreset)
    }

    /// L'index de l'aperçu, ramené dans les bornes si la liste raccourcit.
    private var shownPreviewPreset: Int {
        min(max(previewPreset, 0), max(manager.presetVolumesMl.count - 1, 0))
    }

    private func selectPreview(_ index: Int) {
        withAnimation(reduceMotion ? nil : Brand.uiCurve(0.6)) { previewPreset = index }
    }

    /// Ce qu'un verre représente dans la journée : l'anneau d'eau rempli de
    /// preset / objectif, et « 25 cl / 200 cl » dessous. Décoratif.
    private var presetPreview: some View {
        let presets = manager.presetVolumesMl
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
                          percentText: "\(ProgressPercent.whole(progress))%",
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

    // MARK: Étape 5 — rappels (l'étape 4 est dans OnboardingLayoutStep+iOS.swift)

    private var iosRemindersStep: some View {
        stepLayout(title: String(localized: "Reminders", comment: "Onboarding step title"),
                   subtitle: remindersSubtitle) {
            reminderPreview

            Toggle(isOn: Binding(
                get: { manager.remindersActive },
                set: { newValue in
                    manager.setRemindersEnabled(newValue) { granted in
                        remindersDenied = newValue && !granted
                    }
                })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "Enable reminders", comment: "Toggle label to enable reminders"))
                        .font(BrandFonts.text(17, weight: .semibold, relativeTo: .body))
                    // Une mention seulement : l'autorisation ne se demande qu'au geste.
                    if reason?.suggestsReminders == true {
                        Text(verbatim: UsageReasonText.recommended)
                            .font(BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
                            .foregroundStyle(Brand.waterLight)
                    }
                }
            }
            .tint(Brand.action)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Brand.inset))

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
            NotificationPlate(title: "HydroBar",
                              time: midday.formatted(date: .omitted, time: .shortened),
                              message: reminder.body,
                              size: .preview)
            NotificationPlate(title: String(localized: "Last Call", comment: "Last call notification title"),
                              time: lastCall.formatted(date: .omitted, time: .shortened),
                              message: lastCallBody,
                              size: .preview)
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
                        .overlay(shape.strokeBorder(Brand.glassControlRim, lineWidth: 1))
                        .contentShape(shape)
                }
                .buttonStyle(PressableStyle())
                .transition(.opacity)
            }
            Button { isLast ? finish() : go(to: step + 1) } label: {
                Text(isLast ? String(localized: "Done", comment: "Onboarding navigation")
                            : OnboardingView.nextTitle(step: step, reason: reason))
                    .font(BrandFonts.text(18, weight: .bold, relativeTo: .headline))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(shape.fill(Brand.action))
                    .overlay(shape.strokeBorder(Brand.keyRim, lineWidth: 1))
                    .contentShape(shape)
            }
            .buttonStyle(PressableStyle())
        }
        .disabled(isFinishing)
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 16)
        .overlay(alignment: .top) {
            Rectangle().fill(Brand.hairline).frame(height: 1)
        }
    }

    // MARK: Utilitaires iPhone

    /// Mise en page commune aux six étapes : le titre en haut, au même
    /// endroit d'une étape à l'autre, et le bloc interactif au milieu de la
    /// place qui reste. Quand le contenu dépasse (Dynamic Type, clavier), les
    /// marges tombent à leur minimum et l'étape défile.
    /// `isDense` : une étape haute, aux marges et au titre un peu plus serrés
    /// pour tenir sans défiler.
    func stepLayout<Content: View>(title: String, subtitle: String, isDense: Bool = false,
                                   @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            iosHeader(title: title, subtitle: subtitle, isDense: isDense)
            Spacer(minLength: isDense ? 12 : 24)
            VStack(alignment: .leading, spacing: 22) {
                content()
            }
            Spacer(minLength: isDense ? 0 : 24)
        }
        .frame(minHeight: max(stepViewportHeight - Self.stepInsets.top - Self.stepInsets.bottom, 0),
               alignment: .topLeading)
    }

    private func iosHeader(title: String, subtitle: String, isDense: Bool) -> some View {
        let wrapped = Text(title)
            .font(BrandFonts.display(30, relativeTo: .largeTitle))
            .fixedSize(horizontal: false, vertical: true)
        return VStack(alignment: .leading, spacing: 8) {
            Group {
                if isDense {
                    // Une ligne à 27 points plutôt que deux à 30.
                    ViewThatFits(in: .horizontal) {
                        Text(title).font(BrandFonts.display(30, relativeTo: .largeTitle)).lineLimit(1)
                        Text(title).font(BrandFonts.display(27, relativeTo: .largeTitle)).lineLimit(1)
                        wrapped
                    }
                } else {
                    wrapped
                }
            }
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

    /// « Done » ou « Voir les défis » : l'anneau grandit et s'efface, puis
    /// l'accueil se ferme. Un second appui pendant l'envol ne fait rien :
    /// `onFinish` (ou `onShowChallenges`) n'est appelé qu'une fois.
    func finish(showingChallenges: Bool = false) {
        guard !isFinishing else { return }
        dismissKeyboard()
        let close = showingChallenges ? (onShowChallenges ?? onFinish) : onFinish
        if reduceMotion {
            isFinishing = true
            close()
            return
        }
        withAnimation(Brand.uiCurve(0.6), completionCriteria: .logicallyComplete) {
            isFinishing = true
        } completion: {
            close()
        }
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
#endif

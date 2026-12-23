//
//  OnboardingView.swift
//  HydroBar
//
//  Premier lancement (roadmap F8). Avant, l'app apparaissait dans la barre de
//  menu avec un objectif de 2 000 ml et des presets arbitraires, sans
//  explication, et demandait d'emblée l'autorisation des notifications.
//
//  La raison (« Qu'est-ce qui vous amène ? »), l'objectif (avec la suggestion
//  de F21, ajustée par la raison), les presets, l'écran Aujourd'hui (iPhone
//  seulement, spec 2026-12-22 § 2.2), les rappels, et « Et aussi » (trois
//  choses à savoir, rien à régler, spec 2026-12-21) : cinq écrans sur Mac, six
//  sur iPhone (`OnboardingStep`). C'est à l'étape des rappels, et seulement si
//  l'utilisateur les active, que l'autorisation des notifications est demandée.
//

import SwiftUI

// MARK: - Vue

struct OnboardingView: View {
    @ObservedObject var manager: HydrationManager
    #if os(macOS)
    @ObservedObject private var launchAtLogin = LaunchAtLoginManager.shared
    #endif
    let onFinish: () -> Void
    /// iPhone : « Voir les défis » de la page « Et aussi ». Appelé juste avant
    /// `onFinish` ; l'hôte ouvre les défis une fois l'accueil fermé. Le Mac ne
    /// le passe pas.
    var onShowChallenges: (() -> Void)?

    @State private var step = 0
    @State private var weightText = ""
    @State private var remindersDenied = false
    /// La raison choisie à l'étape 1 ; `nil` tant que rien n'est choisi.
    /// Elle n'est enregistrée qu'à « Terminé » (`finishOnboarding`).
    @State private var reason: UsageReason?
    /// L'unité, l'objectif et les touches choisis, écrits à « Terminé » eux
    /// aussi. Le Mac le fournit : sa fenêtre l'écrit quand on la ferme.
    @StateObject private var drafting: OnboardingDraftHolder
    #if os(iOS)
    /// La disposition d'Aujourd'hui montrée à l'étape 4 : Essentiel à la
    /// première installation. Enregistrée elle aussi à « Terminé ».
    @State private var layout = TodayLayout.onboardingDraft(stored: UserDefaults.standard.string(forKey: TodayLayout.key))
    #endif

    private let stepCount = OnboardingStep.count

    init(manager: HydrationManager, drafting: @autoclosure @escaping () -> OnboardingDraftHolder = OnboardingDraftHolder(),
         onFinish: @escaping () -> Void, onShowChallenges: (() -> Void)? = nil) {
        self.manager = manager
        self.onFinish = onFinish
        self.onShowChallenges = onShowChallenges
        _drafting = StateObject(wrappedValue: drafting())
    }

    private var draft: OnboardingDraft { drafting.draft }

    var body: some View {
        #if os(macOS)
        VStack(alignment: .leading, spacing: 20) {
            // Les textes d'une étape (traductions longues, note « sport ou
            // chaleur ») peuvent dépasser la place laissée au-dessus du pied :
            // l'étape défile alors, le pied et la fenêtre restent fixes.
            ScrollView(.vertical) {
                Group {
                    switch OnboardingStep.at(step) {
                    case .reason: reasonStep
                    case .goal: goalStep
                    case .presets: presetsStep
                    // Absente de `OnboardingStep.mac` : jamais atteinte ici.
                    case .layout: EmptyView()
                    case .reminders: remindersStep
                    case .also: alsoStep
                    }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            .scrollIndicators(.automatic)
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            footer
        }
        .padding(24)
        .frame(width: 440, height: 400)
        .onAppear(perform: applyDebugStep)
        #else
        iosBody
        #endif
    }

    // MARK: Étape 1 — raison

    #if os(macOS)
    /// Une liste de choix : le groupe radio annonce la raison choisie à VoiceOver.
    private var reasonStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            header(title: UsageReasonText.question, subtitle: UsageReasonText.onboardingSubtitle)

            Picker(UsageReasonText.question, selection: $reason) {
                ForEach(UsageReason.allCases, id: \.self) { item in
                    Text(verbatim: item.label).tag(UsageReason?.some(item))
                }
            }
            .pickerStyle(.radioGroup)
            .labelsHidden()
        }
    }
    #endif

    // MARK: Étape 2 — objectif

    #if os(macOS)
    private var goalStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            header(title: String(localized: "Your daily goal", comment: "Onboarding step title"),
                   subtitle: goalSubtitle)

            Picker("", selection: Binding(get: { unit }, set: { drafting.draft.unit = $0 })) {
                ForEach(AppUnit.allCases, id: \.self) { unit in
                    Text(verbatim: unit.pickerLabel).tag(unit)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                ValidatedNumberField(
                    value: unit.fromMl(draft.goalMl(in: manager)),
                    range: displayRange(HydrationLimits.goal),
                    format: formatForInput,
                    unit: unit,
                    onCommit: { drafting.draft.goalMl = unit.toMl($0) }
                )
                .frame(width: 120)
                Text(verbatim: unit.symbol)
                    .foregroundColor(.secondary)
            }

            Divider()

            if reason == .medical {
                // Avis médical : aucun calcul, l'objectif vient du médecin.
                Label(UsageReasonText.doctorNote, systemImage: "stethoscope")
                    .font(Theme.Font.calloutMedium)
                    .fixedSize(horizontal: false, vertical: true)
            } else if manager.offersWeightSuggestion(for: reason) {
                weightSuggestion
            }
        }
    }

    /// Suggestion d'après le poids (F21), ajustée par la raison.
    private var weightSuggestion: some View {
        VStack(alignment: .leading, spacing: 14) {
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
                                  draft.displayValue(for: suggestion, in: manager))) {
                        drafting.draft.goalMl = suggestion
                    }
                }
            }
            // Sport ou chaleur : la suggestion compte 500 ml de plus, et le dit.
            if reason == .active {
                Text(verbatim: UsageReasonText.activeExtraNote(
                    amount: draft.displayValue(for: UsageReason.active.goalSuggestionExtraMl, in: manager)))
                    .font(Theme.Font.caption)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("About 30 ml per kilogram. A starting point, not medical advice: activity, heat and diet change your needs. Your weight is not saved.",
                 comment: "Onboarding: goal suggestion disclaimer")
                .font(Theme.Font.caption)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            GoalOriginButton()
                .buttonStyle(.link)
                .font(Theme.Font.caption)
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
        // La raison ajuste la suggestion : + 500 ml pour le sport ou la
        // chaleur, aucune pour un avis médical. Sans raison, la règle de F21.
        guard let reason else { return GoalSuggestion.goalMl(forWeightKg: kilograms) }
        return reason.goalSuggestion(forWeightKg: kilograms)
    }

    // MARK: Étape 3 — presets

    #if os(macOS)
    private var presetsStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            header(title: String(localized: "Your usual glasses", comment: "Onboarding step title"),
                   subtitle: presetsSubtitle)

            HStack(spacing: 12) {
                ForEach(Array(draft.presetVolumesMl(in: manager).enumerated()), id: \.offset) { index, preset in
                    VStack(spacing: 4) {
                        ValidatedNumberField(
                            value: unit.fromMl(preset),
                            range: displayRange(HydrationLimits.single),
                            format: formatForInput,
                            alignment: .center,
                            unit: unit,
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

    // MARK: Étape 4 — rappels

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

            HStack(spacing: 8) {
                Toggle(String(localized: "Enable reminders", comment: "Toggle label to enable reminders"),
                       isOn: Binding(
                        get: { manager.remindersActive },
                        set: { newValue in
                            manager.setRemindersEnabled(newValue) { granted in
                                remindersDenied = newValue && !granted
                            }
                        }))
                    .toggleStyle(.switch)
                // Une mention seulement : rien n'est activé à la place de la personne.
                if reason?.suggestsReminders == true {
                    Text(verbatim: UsageReasonText.recommended)
                        .font(Theme.Font.caption)
                        .foregroundColor(.secondary)
                }
            }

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

    // MARK: Étape 5 — et aussi

    #if os(macOS)
    private var alsoStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            header(title: AlsoPageText.title, subtitle: AlsoPageText.subtitle)
            MacAlsoCards(sync: AppSync.coordinator)
        }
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
                Button(Self.nextTitle(step: step, reason: reason)) { step += 1 }
                    .keyboardShortcut(.defaultAction)
            } else {
                Button(String(localized: "Done", comment: "Onboarding navigation")) { finishOnboarding() }
                    .keyboardShortcut(.defaultAction)
            }
        }
    }
    #endif

    // MARK: Utilitaires

    /// « Skip » à l'étape 1 tant que rien n'est choisi, « Next » sinon. Les
    /// deux avancent ; « Skip » n'enregistre aucune raison.
    static func nextTitle(step: Int, reason: UsageReason?) -> String {
        step == 0 && reason == nil
            ? UsageReasonText.skip
            : String(localized: "Next", comment: "Onboarding navigation")
    }

    /// « Done » (ou « Voir les défis ») : le brouillon et la raison sont
    /// enregistrés, `track` masque la série, l'iPhone garde la disposition
    /// d'Aujourd'hui, puis l'hôte ferme l'accueil (et écrit
    /// hasCompletedOnboarding). Les défis s'ouvrent après, chez l'hôte.
    private func finishOnboarding(showingChallenges: Bool = false) {
        drafting.save(to: manager)
        manager.completeOnboarding(with: reason)
        #if os(iOS)
        UserDefaults.standard.set(layout.encoded(), forKey: TodayLayout.key)
        #endif
        if showingChallenges { onShowChallenges?() }
        onFinish()
    }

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

    private var unit: AppUnit { draft.unit(in: manager) }

    private func displayRange(_ mlRange: ClosedRange<Double>) -> ClosedRange<Double> {
        unit.fromMl(mlRange.lowerBound)...unit.fromMl(mlRange.upperBound)
    }

    private func formatForInput(_ value: Double) -> String {
        NumberInput.fieldText(value, fractionDigits: unit.inputFractionDigits)
    }

    private func updatePreset(at index: Int, displayValue: Double) {
        drafting.draft.presetVolumesMl[index] = unit.toMl(displayValue)
    }

    /// Debug : `-HBOnboardingStep 1…6` (5 sur Mac) ouvre l'accueil à une étape donnée
    /// (iPhone et Mac), et `-HBUsageReason forget|habit|active|medical|track`
    /// y présélectionne une raison, pour les captures et la recette.
    private func applyDebugStep() {
        #if DEBUG
        if let index = OnboardingStep.debugIndex(requested: UserDefaults.standard.integer(forKey: "HBOnboardingStep")) {
            step = index
        }
        if let raw = UserDefaults.standard.string(forKey: "HBUsageReason"),
           let preset = UsageReason(rawValue: raw) {
            reason = preset
        }
        #endif
    }
}
#if os(iOS)

// MARK: - iPhone

extension OnboardingView {
    /// L'accueil iPhone (OnboardingView+iOS.swift) : il reçoit l'état, les
    /// textes et les calculs de cette vue, communs avec le Mac.
    var iosBody: some View {
        PhoneOnboardingView(manager: manager,
                            step: $step,
                            weightText: $weightText,
                            remindersDenied: $remindersDenied,
                            reason: $reason,
                            layout: $layout,
                            draft: $drafting.draft,
                            stepCount: stepCount,
                            goalSubtitle: goalSubtitle,
                            presetsSubtitle: presetsSubtitle,
                            remindersSubtitle: remindersSubtitle,
                            remindersDeniedLabel: remindersDeniedLabel,
                            suggestedGoal: suggestedGoal,
                            displayRange: displayRange,
                            formatForInput: formatForInput,
                            updatePreset: { updatePreset(at: $0, displayValue: $1) },
                            onFinish: { finishOnboarding() },
                            onShowChallenges: onShowChallenges == nil ? nil : { finishOnboarding(showingChallenges: true) })
            .onAppear(perform: applyDebugStep)
    }
}
#endif

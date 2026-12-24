//
//  AssistantSheet.swift
//  HydroBariOS
//
//  « Demander » : une question ou une boisson en quelques mots, la réponse
//  aussitôt. La phrase ne vit que dans cette feuille : ni gardée, ni envoyée,
//  ni journalisée. Rien n'entre dans le journal sans « Ajouter ».
//

import SwiftUI

struct AssistantSheet: View {
    @ObservedObject var manager: HydrationManager
    /// La prise ajoutée : la feuille se ferme, Aujourd'hui montre « Annuler ».
    let onAdded: (IntakeEvent) -> Void

    private static let topAnchor = "top"

    /// La question et sa réponse, comme dans le popover du Mac.
    @State private var asking: AssistantAsking
    /// Lues à l'ouverture : elles ne changent pas sous le doigt.
    @State private var suggestions: [AssistantSuggestion]
    @AppStorage("assistantNoticeSeen") private var noticeSeen = false
    @State private var showsNotice = false
    @FocusState private var isAsking: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(manager: HydrationManager, onAdded: @escaping (IntakeEvent) -> Void) {
        self.manager = manager
        self.onAdded = onAdded
        var asking = AssistantAsking()
        asking.open()
        _asking = State(initialValue: asking)
        _suggestions = State(initialValue: AssistantSuggestion.list(for: manager.assistantSituation(now: manager.displayedNow)))
    }

    var body: some View {
        NavigationStack {
            // Une seule vitre, comme le journal : tout y est écrit à même.
            VStack(spacing: 0) {
                ScrollViewReader { reader in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            field.id(Self.topAnchor)
                            if let answer = asking.answer {
                                AssistantAnswerView(manager: manager, answer: answer, onAdd: add)
                                    .id(asking.count)
                                    .transition(.opacity)
                            } else {
                                suggestionList
                            }
                            footnotes
                        }
                        .padding(16)
                    }
                    // Pas de barre « OK » au-dessus du pavé décimal : elle couvrirait la
                    // ligne d'urgence. Défiler le referme.
                    .scrollDismissesKeyboard(.immediately)
                    // La réponse se lit depuis son début.
                    .onChange(of: asking.count) {
                        reader.scrollTo(Self.topAnchor, anchor: .top)
                        if case .intake(_, nil, _, _) = asking.answer { showAmount(reader) }
                    }
                }
                emergencyBar
            }
            .modifier(PrivacyMask())
            .cardSurface(.card, tint: .deep)
            .padding(.horizontal, LogFormFit.sheetMargin)
            .padding(.top, 8)
            .padding(.bottom, 8)
            .navigationTitle(Text(verbatim: AssistantAnswerText.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
        }
        .presentationDetents([.large])
        .presentationBackground { ThemedWallpaper(style: manager.effectiveWallpaper) }
        .themedColorScheme()
        .onAppear(perform: open)
        // Le journal devient illisible, ou revient : la réponse suit, et VoiceOver le dit.
        .onChange(of: manager.isLogReadOnly) { _, isReadOnly in
            update { now in
                isReadOnly ? asking.journalBecameReadOnly() : asking.journalCameBack(at: now) { manager.assistantAnswer(to: $0, now: now) }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            update { now in asking.dayChanged(at: now) { manager.assistantAnswer(to: $0, now: now) } }
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            Text(verbatim: AssistantAnswerText.title)
                .font(BrandFonts.display(18, relativeTo: .headline))
                .foregroundStyle(Theme.label)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .accessibilityAddTraits(.isHeader)
        }
        ToolbarItem(placement: .confirmationAction) {
            Button(String(localized: "Done", comment: "Onboarding navigation")) { dismiss() }
                // Ouverte depuis les réglages, elle en prendrait la teinte.
                .tint(Brand.labelOnDark)
        }
    }

    // MARK: - La question

    private var field: some View {
        HStack(alignment: .bottom, spacing: 0) {
            TextField(text: $asking.question, axis: .vertical) {
                Text(verbatim: AssistantAnswerText.placeholder).foregroundStyle(Brand.labelOnDark2)
            }
            // Aux grandes tailles, l'invite tient sur deux lignes.
            .lineLimit((dynamicTypeSize.isAccessibilitySize ? 2 : 1)...3)
            .font(BrandFonts.text(17, weight: .medium, relativeTo: .body))
            .foregroundStyle(Brand.labelOnDark)
            .tint(Brand.waterLight)
            .submitLabel(.go)
            .onSubmit(ask)
            .focused($isAsking)
            .accessibilityLabel(Text(verbatim: AssistantAnswerText.placeholder))
            .onChange(of: asking.question) { before, _ in if asking.takeReturn(before: before) { ask() } }
            .padding(.leading, 16)
            .padding(.vertical, 11)
            fieldButton
        }
        .frame(minHeight: 48)
        .background(fieldShape.fill(Brand.glassControl))
        .overlay(fieldShape.strokeBorder(Brand.glassControlRim, lineWidth: 1))
    }

    private var fieldShape: RoundedRectangle { RoundedRectangle(cornerRadius: 24, style: .continuous) }

    /// La flèche pose la question ; une fois la réponse là, la croix vide le
    /// champ. Modifiée, la question retrouve sa flèche.
    @ViewBuilder private var fieldButton: some View {
        if !asking.question.isEmpty {
            let asks = asking.canSubmit || asking.answer == nil
            Button {
                if asks { ask() } else { clear() }
            } label: {
                Image(systemName: asks ? "arrow.up.circle.fill" : "xmark.circle.fill")
                    .font(.system(size: asks ? 30 : 22, weight: .semibold))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(asks ? Brand.labelOnAction : Brand.labelOnDark, asks ? Brand.action : Brand.glassControl)
                    .frame(width: 48, height: 48)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel(Text(verbatim: asks ? AssistantAnswerText.submit : AssistantAnswerText.clear))
        }
    }

    private var suggestionShape: RoundedRectangle { RoundedRectangle(cornerRadius: 18, style: .continuous) }

    private var suggestionList: some View {
        VStack(spacing: 8) {
            ForEach(suggestions, id: \.self) { suggestion in
                let text = AssistantAnswerText.suggestion(suggestion)
                Button { ask(text) } label: {
                    HStack(spacing: 12) {
                        Image(systemName: suggestion.symbolName)
                            .font(.system(.subheadline, weight: .semibold))
                            .foregroundStyle(Brand.waterLight)
                            .frame(minWidth: 22)
                            .accessibilityHidden(true)
                        Text(verbatim: text)
                            .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
                            .foregroundStyle(Brand.labelOnDark)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .frame(minHeight: 48)
                    .background(suggestionShape.fill(Brand.inset))
                    .overlay(suggestionShape.strokeBorder(Brand.keyRim, lineWidth: 1))
                    .contentShape(suggestionShape)
                }
                .buttonStyle(PressableStyle())
            }
        }
    }

    private var footnotes: some View {
        VStack(alignment: .leading, spacing: 6) {
            if showsNotice { Text(verbatim: AssistantAnswerText.firstNotice) }
            Text(verbatim: AssistantAnswerText.privacy)
        }
        .font(BrandFonts.text(13, relativeTo: .footnote))
        .foregroundStyle(Brand.labelOnDark2)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var emergencyBar: some View {
        if case .emergency(let kind, let number) = asking.answer {
            EmergencyBar(number: number, alert: kind)
        } else {
            EmergencyBar(number: HealthAlert.emergencyNumber(region: Locale.current.region?.identifier), alert: nil)
        }
    }

    // MARK: - Actions

    private func open() {
        HydrationManager.prepareAssistant()
        showsNotice = !noticeSeen
        noticeSeen = true
        #if DEBUG
        if let text = AssistantDebug.question, !text.isEmpty {
            Task {
                try? await Task.sleep(for: .seconds(0.3))
                // Le retour à la ligne : le chemin de la touche du clavier.
                asking.question = text + "\n"
                try? await Task.sleep(for: .seconds(1))
                if AssistantDebug.keepsKeyboard { isAsking = true }
                guard AssistantDebug.adds, case .intake(let drinkID, let ml?, let date, _) = asking.answer else { return }
                add(ml: ml, drinkID: drinkID, date: date)
            }
            return
        }
        #endif
        isAsking = true
    }

    private func ask(_ text: String) {
        asking.question = text
        ask()
    }

    /// La même question renvoyée ferme seulement le clavier : la carte garde ses corrections.
    private func ask() {
        if asking.canSubmit || asking.answer != nil { isAsking = false }
        guard asking.canSubmit else { return }
        update { now in
            asking.submit(at: now) { manager.assistantAnswer(to: $0, now: now) }
            return true
        }
    }

    /// Change la réponse, et l'annonce si elle a changé.
    private func update(_ change: (Date) -> Bool) {
        let hasChanged = withAnimation(reduceMotion ? nil : Brand.uiCurve(0.3)) { change(manager.displayedNow) }
        if hasChanged { announce() }
    }

    /// Petit écran : une fois le pavé ouvert, la quantité et « Ajouter » remontent au-dessus.
    private func showAmount(_ reader: ScrollViewProxy) {
        let count = asking.count
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            withAnimation(reduceMotion ? nil : Brand.uiCurve(0.3)) { reader.scrollTo(count, anchor: .bottom) }
        }
    }

    private func clear() {
        asking.question = ""
        isAsking = true
    }

    private func add(ml: Double, drinkID: String, date: Date) {
        guard asking.canAdd else { return }
        let proposal = DrinkPhraseParser.Proposal(ml: ml, drinkID: drinkID, date: date, isEstimated: false)
        guard let event = manager.addProposal(proposal, now: manager.displayedNow, askedAt: asking.askedAt) else {
            return update { _ in asking.journalBecameReadOnly() }
        }
        onAdded(event)
        dismiss()
    }

    /// Après la descente du clavier, que VoiceOver commente aussi.
    private func announce() {
        guard UIAccessibility.isVoiceOverRunning, let answer = asking.answer else { return }
        var text = AttributedString(AssistantAnswerText.announcement(answer, manager: manager))
        text.accessibilitySpeechAnnouncementPriority = .high
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { AccessibilityNotification.Announcement(text).post() }
    }
}

/// Une question peut être intime : le sélecteur d'apps, et l'image qu'iOS y
/// garde, ne montrent que la vitre vide. Rien n'est démonté : la saisie, le
/// clavier et la carte corrigée restent.
private struct PrivacyMask: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isHidden: Bool { scenePhase != .active }

    func body(content: Content) -> some View {
        content
            // Pas zéro : le champ, jugé caché, perdrait le clavier. À un millième, rien ne se voit.
            .mask { Rectangle().opacity(isHidden ? 0.001 : 1) }
            .overlay {
                Image(systemName: "text.bubble.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(Brand.labelOnDark2.opacity(isHidden ? 0.4 : 0))
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
            // Masqué d'un coup, avant l'image ; rendu en fondu.
            .animation(isHidden || reduceMotion ? nil : Brand.uiCurve(0.2), value: isHidden)
    }
}

/// Debug `-HBAsk <phrase>` : ouvre « Demander » et pose la question ; vide,
/// la feuille seule. `-HBAskKeyboard on` rouvre le clavier ; `-HBAskAdd on`
/// touche « Ajouter » une seconde après ; `-HBAskFrom knowledge` l'ouvre
/// depuis « Comprendre ». Rien en Release.
enum AssistantDebug {
    static var opensAtLaunch: Bool { question != nil && !opensFromKnowledge }

    static var opensFromKnowledge: Bool {
        #if DEBUG
        question != nil && UserDefaults.standard.string(forKey: "HBAskFrom") == "knowledge"
        #else
        false
        #endif
    }

    static var question: String? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "HBAsk")
        #else
        nil
        #endif
    }

    #if DEBUG
    static var keepsKeyboard: Bool { UserDefaults.standard.string(forKey: "HBAskKeyboard") == "on" }
    static var adds: Bool { UserDefaults.standard.string(forKey: "HBAskAdd") == "on" }
    #endif
}

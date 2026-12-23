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

    /// Comme le parseur : au-delà, ce n'est plus une question.
    private static let maxLength = 300
    private static let topAnchor = "top"

    @State private var question = ""
    /// La question à laquelle `answer` répond.
    @State private var asked = ""
    @State private var answer: AssistantAnswer?
    /// Une réponse de plus : ses fiches repartent de leur état de départ.
    @State private var answerCount = 0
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
                            if let answer {
                                AssistantAnswerView(manager: manager, answer: answer, onAdd: add)
                                    .id(answerCount)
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
                    .onChange(of: answerCount) {
                        reader.scrollTo(Self.topAnchor, anchor: .top)
                        if case .intake(_, nil, _, _) = answer { showAmount(reader) }
                    }
                }
                emergencyBar
            }
            .cardSurface(.card, tint: .deep)
            .padding(.horizontal, LogFormFit.sheetMargin)
            .padding(.top, 8)
            .padding(.bottom, 8)
            .navigationTitle(Text(verbatim: AssistantAnswerText.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
        }
        .presentationDetents([.large])
        .presentationBackground { WallpaperView(style: manager.effectiveWallpaper) }
        .preferredColorScheme(.dark)
        .onAppear(perform: open)
        // Le journal devient illisible pendant la vérification : on le dit.
        .onChange(of: manager.isLogReadOnly) { if manager.isLogReadOnly, case .intake = answer { answer = .readOnly } }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            Text(verbatim: AssistantAnswerText.title)
                .font(BrandFonts.display(18, relativeTo: .headline))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .accessibilityAddTraits(.isHeader)
        }
        ToolbarItem(placement: .confirmationAction) {
            Button(String(localized: "Done", comment: "Onboarding navigation")) { dismiss() }
        }
    }

    // MARK: - La question

    private var field: some View {
        HStack(alignment: .bottom, spacing: 0) {
            TextField(text: $question, axis: .vertical) {
                Text(verbatim: AssistantAnswerText.placeholder).foregroundStyle(Brand.labelOnDark2)
            }
            // Aux grandes tailles, l'invite tient sur deux lignes.
            .lineLimit((dynamicTypeSize.isAccessibilitySize ? 2 : 1)...3)
            .font(BrandFonts.text(17, weight: .medium, relativeTo: .body))
            .foregroundStyle(Brand.labelOnDark)
            .tint(Brand.waterLight)
            .submitLabel(.go)
            .onSubmit { if question != asked { ask() } }
            .focused($isAsking)
            .accessibilityLabel(Text(verbatim: AssistantAnswerText.placeholder))
            .onChange(of: question) { questionChanged() }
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
        if !question.isEmpty {
            let asks = question != asked
            Button {
                if asks { ask() } else { clear() }
            } label: {
                Image(systemName: asks ? "arrow.up.circle.fill" : "xmark.circle.fill")
                    .font(.system(size: asks ? 30 : 22, weight: .semibold))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(Color.white, asks ? Brand.action : Brand.glassControl)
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
                        Image(systemName: suggestion.symbol)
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
        if case .emergency(let kind, let number) = answer {
            EmergencyBar(number: number, alert: kind)
        } else {
            EmergencyBar(number: HealthAlert.emergencyNumber(region: Locale.current.region?.identifier), alert: nil)
        }
    }

    // MARK: - Actions

    private func open() {
        showsNotice = !noticeSeen
        noticeSeen = true
        #if DEBUG
        if let text = AssistantDebug.question, !text.isEmpty {
            Task {
                try? await Task.sleep(for: .seconds(0.3))
                // Le retour à la ligne : le chemin de la touche du clavier.
                question = text + "\n"
                try? await Task.sleep(for: .seconds(1))
                if AssistantDebug.keepsKeyboard { isAsking = true }
                guard AssistantDebug.adds, case .intake(let drinkID, let ml?, let date, _) = answer else { return }
                add(ml: ml, drinkID: drinkID, date: date)
            }
            return
        }
        #endif
        isAsking = true
    }

    /// Entrée pose la question : dans un champ de plusieurs lignes, elle arrive comme un retour à la ligne.
    private func questionChanged() {
        if question.contains(where: \.isNewline) {
            question = question.split(whereSeparator: \.isNewline).joined(separator: " ")
            ask()
        }
        if question.count > Self.maxLength { question = String(question.prefix(Self.maxLength)) }
        if question.isEmpty { (answer, asked) = (nil, "") }
    }

    private func ask(_ text: String) {
        question = text
        ask()
    }

    private func ask() {
        let text = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        let now = manager.displayedNow
        let reply = Assistant.reply(to: text, context: manager.assistantContext(now: now))
        var next = AssistantAnswer(reply, unit: manager.selectedUnit) { manager.assistantFigures(now: now) }
        // Journal illisible pour l'instant : un chiffre serait faux.
        if case .figure = reply, !manager.isJournalAvailable { next = .readOnly }
        withAnimation(reduceMotion ? nil : Brand.uiCurve(0.3)) { answer = next }
        asked = question
        answerCount += 1
        isAsking = false
        announce(next)
    }

    /// Petit écran : une fois le pavé ouvert, la quantité et « Ajouter » remontent au-dessus.
    private func showAmount(_ reader: ScrollViewProxy) {
        let count = answerCount
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            withAnimation(reduceMotion ? nil : Brand.uiCurve(0.3)) { reader.scrollTo(count, anchor: .bottom) }
        }
    }

    private func clear() {
        question = ""
        isAsking = true
    }

    private func add(ml: Double, drinkID: String, date: Date) {
        let proposal = DrinkPhraseParser.Proposal(ml: ml, drinkID: drinkID, date: date, isEstimated: false)
        guard let event = manager.addProposal(proposal, now: manager.displayedNow) else { return answer = .readOnly }
        onAdded(event)
        dismiss()
    }

    /// Après la descente du clavier, que VoiceOver commente aussi.
    private func announce(_ answer: AssistantAnswer) {
        guard UIAccessibility.isVoiceOverRunning else { return }
        var text = AttributedString(answer == .readOnly ? ReadOnlyNotice.message(isUnavailable: !manager.isJournalAvailable)
                                    : AssistantAnswerText.announcement(answer))
        text.accessibilitySpeechAnnouncementPriority = .high
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { AccessibilityNotification.Announcement(text).post() }
    }
}

private extension AssistantSuggestion {
    var symbol: String {
        switch self {
        case .drink: "drop.fill"
        case .figure: "chart.bar.fill"
        case .card: "book.fill"
        }
    }
}

/// Debug `-HBAsk <phrase>` : ouvre « Demander » et pose la question ; vide,
/// la feuille seule. `-HBAskKeyboard on` rouvre le clavier ; `-HBAskAdd on`
/// touche « Ajouter » une seconde après. Rien en Release.
enum AssistantDebug {
    static var opensAtLaunch: Bool { question != nil }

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

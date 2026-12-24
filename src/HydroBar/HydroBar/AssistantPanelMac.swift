//
//  AssistantPanelMac.swift
//  HydroBar
//
//  « Demander » dans le popover : sous l'anneau, à la place des touches, de la
//  plaque et du journal, dont il garde exactement la hauteur. Le popover ne
//  bouge pas. La question ne vit que dans `AssistantAsking` : ni gardée, ni
//  envoyée, ni journalisée.
//

import SwiftUI

struct AssistantPanelMac: View {
    @ObservedObject var manager: HydrationManager
    @Binding var asking: AssistantAsking
    /// Lues à l'ouverture : elles ne changent pas sous le pointeur.
    @State private var suggestions: [AssistantSuggestion] = []
    @AppStorage("assistantNoticeSeen") private var noticeSeen = false
    @State private var showsNotice = false
    @FocusState private var isTyping: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            field
            ScrollView {
                content
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .id(asking.count)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: .infinity)
            if asking.answer == nil { AssistantNoteMac(AssistantAnswerText.privacy) }
            // Sous toute réponse, urgence comprise : l'app ne reconnaît jamais toutes les urgences.
            AssistantEmergencyLineMac(number: HealthAlert.emergencyNumber(region: Locale.current.region?.identifier))
        }
        .onAppear(perform: open)
        // Le journal devient illisible, ou revient : la réponse suit, et VoiceOver le dit.
        .onChange(of: manager.isLogReadOnly) { _, isReadOnly in
            let hasChanged = isReadOnly ? asking.journalBecameReadOnly() : asking.journalCameBack(answer: reply)
            if hasChanged { announce() }
        }
    }

    @ViewBuilder private var content: some View {
        switch asking.answer {
        case .emergency(let kind, let number)?: AssistantEmergencyMac(kind: kind, number: number)
        case let answer?: AssistantAnswerMac(manager: manager, answer: answer, isTypingQuestion: isTyping, onAdd: add)
        case nil: suggestionList
        }
    }

    // MARK: - La question

    private var field: some View {
        HStack(spacing: 6) {
            TextField(text: $asking.question) { Text(verbatim: AssistantAnswerText.placeholder) }
                .textFieldStyle(.plain)
                .font(Theme.Font.body)
                .focused($isTyping)
                .onSubmit(ask)
                .accessibilityLabel(Text(verbatim: AssistantAnswerText.placeholder))
            if asking.canSubmit {
                iconButton("arrow.up.circle.fill", size: 18, title: AssistantAnswerText.submit, action: ask)
                    .foregroundStyle(Theme.water)
            }
            // Échap et la croix : la réponse d'abord, puis le champ. Le popover ensuite.
            iconButton("xmark.circle.fill", size: 14,
                       title: String(localized: "Close", comment: "Button: close the challenge summary, a celebration or a note"), action: escape)
                .foregroundStyle(.secondary)
                .keyboardShortcut(.cancelAction)
        }
        .padding(.leading, 10)
        .padding(.trailing, 4)
        .frame(height: 32)
        .background(Color.primary.opacity(0.06), in: shape)
        .overlay(shape.strokeBorder(isTyping ? Color.accentColor : Color.primary.opacity(0.15), lineWidth: 1))
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Theme.Radius.control) }

    private func iconButton(_ symbol: String, size: CGFloat, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size))
                .frame(width: 24, height: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(title)
        .accessibilityLabel(Text(verbatim: title))
    }

    private var suggestionList: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(suggestions, id: \.self) { suggestion in
                let text = AssistantAnswerText.suggestion(suggestion)
                Button {
                    asking.question = text
                    ask()
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: suggestion.symbolName)
                            .font(Theme.Font.caption)
                            .foregroundStyle(Theme.water)
                            .frame(width: 16)
                            .accessibilityHidden(true)
                        Text(verbatim: text)
                            .font(Theme.Font.callout)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.presetFill, in: shape)
                    .contentShape(shape)
                }
                .buttonStyle(.plain)
            }
            if showsNotice { AssistantNoteMac(AssistantAnswerText.firstNotice) }
        }
    }

    // MARK: - Actions

    private func open() {
        suggestions = AssistantSuggestion.list(for: manager.assistantSituation(now: manager.displayedNow))
        showsNotice = !noticeSeen
        noticeSeen = true
        isTyping = true
    }

    private func reply(to question: String) -> AssistantAnswer {
        manager.assistantAnswer(to: question, now: manager.displayedNow)
    }

    private func ask() {
        guard asking.canSubmit else { return }
        asking.submit(answer: reply)
        // Une boisson : le focus passe à la carte, où Entrée ajoute. Sinon, il
        // reste au champ, pour la question suivante.
        if asking.canAdd { isTyping = false }
        announce()
    }

    private func escape() {
        withAnimation(Theme.motion(Theme.Motion.quick, reduceMotion: reduceMotion)) { _ = asking.escape() }
        if asking.isOpen { isTyping = true } else { GestureTailMonitor.shared.begin() }
    }

    private func add(ml: Double, drinkID: String, date: Date) {
        guard asking.canAdd else { return }
        // Un double clic ou une touche tenue finirait sur ce que le panneau couvre.
        GestureTailMonitor.shared.begin()
        let proposal = DrinkPhraseParser.Proposal(ml: ml, drinkID: drinkID, date: date, isEstimated: false)
        guard let event = manager.addProposal(proposal, now: manager.displayedNow) else {
            if asking.journalBecameReadOnly() { announce() }
            return
        }
        withAnimation(Theme.motion(Theme.Motion.quick, reduceMotion: reduceMotion)) {
            asking.added(event, logCount: manager.log.events.count)
        }
        announce(AssistantAnswerText.added(AssistantAddedLine.text(event, manager: manager)))
    }

    private func announce() {
        guard let answer = asking.answer else { return }
        announce(answer == .readOnly ? ReadOnlyNotice.message(isUnavailable: !manager.isJournalAvailable)
                 : AssistantAnswerText.announcement(answer, manager: manager))
    }

    private func announce(_ text: String) {
        guard NSWorkspace.shared.isVoiceOverEnabled else { return }
        var text = AttributedString(text)
        text.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(text).post()
    }
}

/// « +20 cl · Café · Annuler », à la place de « Réinitialiser ma journée » :
/// une prise d'hier ne se voit nulle part ailleurs dans Aujourd'hui.
struct AssistantAddedLine: View {
    let manager: HydrationManager
    let event: IntakeEvent
    let onUndone: () -> Void

    /// Un autre jour qu'aujourd'hui se dit, à l'écran comme à VoiceOver.
    static func text(_ event: IntakeEvent, manager: HydrationManager) -> String {
        let added = manager.addedText(for: event)
        return Calendar.current.isDate(event.date, inSameDayAs: manager.displayedNow) ? added
            : added + " · " + AssistantAnswerText.moment(event.date)
    }

    var body: some View {
        HStack(spacing: 8) {
            Label(Self.text(event, manager: manager), systemImage: "checkmark.circle.fill")
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Button(String(localized: "Undo", comment: "Undo menu item")) {
                // Cette prise, pas la dernière action de la pile.
                manager.removeEvent(id: event.id)
                onUndone()
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.water)
            .fixedSize()
        }
        .font(Theme.Font.caption)
        .padding(.horizontal, 20)
    }
}

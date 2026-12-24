//
//  AssistantAsking.swift
//  HydroBar
//
//  « Demander », sur le Mac et l'iPhone : le champ, puis la réponse. La
//  question ne vit qu'ici : popover ou feuille fermés, elle est oubliée. Pur.
//

import Foundation

struct AssistantAsking: Equatable {
    /// Comme le parseur : au-delà, ce n'est plus une question.
    static let maxLength = 300
    /// « Annuler » vise cette prise, tant que le journal n'a pas bougé depuis.
    private struct Added: Equatable {
        let event: IntakeEvent
        let logCount: Int
    }

    private(set) var isOpen = false
    var question = "" {
        didSet {
            // Avec un retour à la ligne, `takeReturn` d'abord : Entrée serait coupée.
            if question.count > Self.maxLength, !question.contains(where: \.isNewline) { question = String(question.prefix(Self.maxLength)) }
            if question.isEmpty { (answer, asked) = (nil, "") }
        }
    }
    private(set) var answer: AssistantAnswer?
    /// Une réponse de plus : ses fiches repartent de leur état de départ.
    private(set) var count = 0
    /// La question à laquelle `answer` répond.
    private var asked = ""
    /// L'instant où elle a été posée : l'heure comprise quand aucune n'est dite.
    private(set) var askedAt: Date?
    private var lastAdded: Added?

    init() {}

    /// Une question nouvelle ou modifiée.
    var canSubmit: Bool { !Self.trimmed(question).isEmpty && Self.trimmed(question) != Self.trimmed(asked) }

    private static func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    mutating func open() {
        lastAdded = nil
        isOpen = true
    }

    /// Entrée dans le champ : elle pose la question, elle n'ajoute rien. La même
    /// question renvoyée ne change rien : une correction sur la carte se perdrait.
    mutating func submit(at now: Date = Date(), answer: (String) -> AssistantAnswer) {
        guard isOpen, canSubmit else { return }
        asked = question
        askAgain(at: now, answer: answer)
    }

    private mutating func askAgain(at now: Date, answer: (String) -> AssistantAnswer) {
        self.answer = answer(Self.trimmed(asked))
        askedAt = now
        count += 1
    }

    /// Dans un champ de plusieurs lignes, Entrée arrive comme un retour à la
    /// ligne, là où est le curseur : retiré, la question redevient ce qu'elle était.
    /// - Returns: vrai si c'était Entrée, ou un texte collé de plusieurs lignes.
    mutating func takeReturn(before: String) -> Bool {
        guard question.contains(where: \.isNewline) else { return false }
        question = question.filter { !$0.isNewline } == before ? before
            : question.split(whereSeparator: \.isNewline).joined(separator: " ")
        return true
    }

    /// Échap : la réponse d'abord, la question reste ; puis le champ.
    /// - Returns: faux s'il n'y avait rien à fermer : au popover de le faire.
    mutating func escape() -> Bool {
        guard isOpen else { return false }
        if answer != nil { (answer, asked) = (nil, "") } else { close() }
        return true
    }

    /// Popover fermé, ou statistiques ouvertes : tout est oublié.
    mutating func close() { self = Self() }

    // MARK: - Ajouter

    /// Une boisson est à l'écran. Ajoutée, le champ se referme : un second appel ne note rien.
    var canAdd: Bool {
        guard isOpen, case .intake = answer else { return false }
        return true
    }

    mutating func added(_ event: IntakeEvent, logCount: Int) {
        close()
        lastAdded = Added(event: event, logCount: logCount)
    }

    func undoable(logCount: Int) -> IntakeEvent? {
        lastAdded.flatMap { $0.logCount == logCount ? $0.event : nil }
    }

    mutating func undone() { lastAdded = nil }

    // MARK: - Lecture seule

    /// Le journal devient illisible, ou l'ajout est refusé.
    /// - Returns: vrai si la carte vient d'être remplacée.
    mutating func journalBecameReadOnly() -> Bool {
        guard canAdd else { return false }
        answer = .readOnly
        return true
    }

    /// Le journal est revenu : l'avis serait faux, la question se repose seule.
    /// - Returns: vrai si une nouvelle réponse est là.
    mutating func journalCameBack(at now: Date = Date(), answer: (String) -> AssistantAnswer) -> Bool {
        guard isOpen, self.answer == .readOnly else { return false }
        askAgain(at: now, answer: answer)
        return true
    }

    /// Minuit passé : « Aujourd'hui, votre journal compte… » se relit.
    /// - Returns: vrai si la phrase a changé.
    mutating func dayChanged(at now: Date = Date(), answer: (String) -> AssistantAnswer) -> Bool {
        guard isOpen, case .sentence = self.answer else { return false }
        let old = self.answer
        askAgain(at: now, answer: answer)
        return self.answer != old
    }
}

extension HydrationManager {
    /// La réponse, prête à afficher. Pas depuis un `body` : un chiffre relit 14 jours du journal.
    func assistantAnswer(to question: String, now: Date) -> AssistantAnswer {
        let reply = Assistant.reply(to: question, context: assistantContext(now: now))
        // Journal illisible pour l'instant : un chiffre serait faux.
        if case .figure = reply, !isJournalAvailable { return .readOnly }
        return AssistantAnswer(reply, unit: selectedUnit) { assistantFigures(now: now) }
    }
}

extension HydrationManager {
    /// « +50 cl · Jus · hier » : sans le jour, l'ajout semblerait raté, l'anneau n'ayant pas bougé.
    /// - Parameter namesDrink: faux quand la place manque ; le jour, lui, reste.
    func datedAddedText(for event: IntakeEvent, namesDrink: Bool = true) -> String {
        let text = namesDrink ? addedText(for: event) : "+" + displayValue(for: event.amountMl)
        return Calendar.current.isDate(event.date, inSameDayAs: displayedNow) ? text : text + " · " + AssistantAnswerText.day(event.date)
    }
}

extension AssistantSuggestion {
    var symbolName: String {
        switch self {
        case .drink: "drop.fill"
        case .figure: "chart.bar.fill"
        case .card: "book.fill"
        }
    }
}

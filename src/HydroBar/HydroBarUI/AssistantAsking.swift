//
//  AssistantAsking.swift
//  HydroBar
//
//  « Demander » dans le popover du Mac : replié, le champ, puis la réponse.
//  La question ne vit qu'ici : popover fermé, elle est oubliée. Pur.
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
            if question.count > Self.maxLength { question = String(question.prefix(Self.maxLength)) }
            if question.isEmpty { (answer, asked) = (nil, "") }
        }
    }
    private(set) var answer: AssistantAnswer?
    /// Une réponse de plus : ses fiches repartent de leur état de départ.
    private(set) var count = 0
    /// La question à laquelle `answer` répond.
    private var asked = ""
    private var lastAdded: Added?

    init() {}

    /// Une question nouvelle ou modifiée.
    var canSubmit: Bool { question != asked && !trimmed.isEmpty }

    private var trimmed: String { question.trimmingCharacters(in: .whitespacesAndNewlines) }

    mutating func open() {
        lastAdded = nil
        isOpen = true
    }

    /// Entrée dans le champ : elle pose la question, elle n'ajoute rien. La même
    /// question renvoyée ne change rien : une correction sur la carte se perdrait.
    mutating func submit(answer: (String) -> AssistantAnswer) {
        guard isOpen, canSubmit else { return }
        self.answer = answer(trimmed)
        asked = question
        count += 1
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
    mutating func journalCameBack(answer: (String) -> AssistantAnswer) -> Bool {
        guard isOpen, self.answer == .readOnly else { return false }
        self.answer = answer(asked.trimmingCharacters(in: .whitespacesAndNewlines))
        count += 1
        return true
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

extension AssistantSuggestion {
    var symbolName: String {
        switch self {
        case .drink: "drop.fill"
        case .figure: "chart.bar.fill"
        case .card: "book.fill"
        }
    }
}

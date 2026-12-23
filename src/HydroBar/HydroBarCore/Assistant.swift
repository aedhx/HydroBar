//
//  Assistant.swift
//  HydroBarCore
//
//  L'enchaînement d'une phrase : urgence, saisie, autres alertes, chiffre,
//  puis fiches. Le modèle de langue n'intervient qu'à la fin, pour formuler,
//  et sa réponse n'est montrée que contrôlée. Rien n'est gardé ni journalisé.
//

import Foundation

protocol AssistantModel: Sendable {
    var isAvailable: Bool { get async }
    func prewarm() async
    func answer(question: String, notes: AssistantNotes, language: String) async throws -> String
}

enum AssistantReply: Equatable {
    case emergency(number: String?)
    case intake(DrinkPhraseParser.Proposal)
    case needsAmount(drinkID: String, date: Date)
    case amountOutOfRange, journalReadOnly
    case askYourDoctor, medicalModeNeutral
    case figure(FigureQuestion)
    /// Phrase du modèle contrôlée, et ses sources.
    case written(String, cards: [KnowledgeCard.ID])
    case cards([KnowledgeCard.ID])
    case nothingFound
}

struct Assistant {
    struct Context {
        var language, region: String
        var figures: AssistantFigures
        var parser: DrinkPhraseParser
        /// `isMedical` : avis médical choisi sur cet appareil. `suggestionsOff` :
        /// propositions d'objectif coupées, ici ou par un autre appareil.
        var isMedical, suggestionsOff, isReadOnly: Bool
    }

    let model: (any AssistantModel)?
    /// La langue d'une réponse (NaturalLanguage, hors de Core) ; nil : inconnue, et la réponse est refusée.
    let detectLanguage: @Sendable (String) -> String?
    /// Passé ce délai, les fiches répondent.
    var timeLimit: Duration = .seconds(8)

    func reply(to raw: String, context: Context) async -> AssistantReply {
        let question = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = AssistantText(question, language: context.language)
        let alert = HealthAlert.find(in: text)
        if alert == .emergency { return .emergency(number: HealthAlert.emergencyNumber(region: context.region)) }
        // Avant les autres alertes : « un verre avec mon médicament » est une saisie.
        if let intake = intake(question, context: context) { return intake }
        if alert == .medical { return .askYourDoctor }

        let isFollowedUp = context.isMedical || context.suggestionsOff
        if alert == nil, let figure = FigureQuestion.find(in: text) { return .figure(figure) }
        // Suivi médical : ni fiche ni modèle. La raison n'est dite que sur l'appareil où elle a été choisie.
        if isFollowedUp { return context.isMedical ? .askYourDoctor : .medicalModeNeutral }
        if alert == .pregnancy { return .cards([.pregnancy]) }

        let cards = KnowledgeIndex.closest(to: text)
        guard !cards.isEmpty else { return .nothingFound }
        return await written(question, cards: cards, context: context) ?? .cards(cards)
    }

    private func intake(_ question: String, context: Context) -> AssistantReply? {
        let reply: AssistantReply
        switch context.parser.parse(question) {
        case .notAnIntake: return nil
        case .proposal(let proposal): reply = .intake(proposal)
        case .missingAmount(let drinkID, let date): reply = .needsAmount(drinkID: drinkID, date: date)
        case .outOfRange: reply = .amountOutOfRange
        }
        return context.isReadOnly ? .journalReadOnly : reply
    }

    // MARK: Modèle

    /// Nil : pas de modèle, trop lent, en erreur, ou réponse refusée.
    private func written(_ question: String, cards: [KnowledgeCard.ID], context: Context) async -> AssistantReply? {
        guard let model, !Task.isCancelled else { return nil }
        let language = context.language
        let notes = AssistantNotes(figures: context.figures, cards: cards, language: language)
        let answer = await AnswerDeadline.first(within: timeLimit) {
            guard await model.isAvailable, !Task.isCancelled else { return nil }
            return try await model.answer(question: question, notes: notes, language: language)
        }
        guard let answer, !Task.isCancelled,
              case .success(let checked) = AnswerCheck.check(answer, notes: notes, question: question, language: language, detected: detectLanguage(answer))
        else { return nil }
        return .written(checked, cards: Self.sources(of: checked, notes: notes, question: question))
    }

    /// Deux fiches au plus : d'abord celle d'où vient un nombre de la réponse,
    /// puis celles dont elle parle ; à défaut, la plus proche de la question.
    private static func sources(of answer: String, notes: AssistantNotes, question: String) -> [KnowledgeCard.ID] {
        let language = notes.language
        let personal = AssistantNotes(figures: notes.figures, cards: [], language: language).text + "\n" + question
        let known = AnswerNumber.all(in: personal, language: language)
        let borrowed = AnswerNumber.all(in: answer, language: language).filter { number in !known.contains(where: number.comes) }
        let cards = notes.cards.compactMap(KnowledgeCard.card)
        let quoted = cards.filter { card in
            !borrowed.isEmpty && AnswerNumber.all(in: card.answer, language: language).contains { source in borrowed.contains { $0.comes(from: source) } }
        }
        let mentioned = KnowledgeIndex.closest(to: AssistantText(answer, language: language), among: cards)
        let sources = quoted.map(\.id) + mentioned.filter { id in !quoted.contains { $0.id == id } }
        return Array((sources.isEmpty ? notes.cards : sources).prefix(sources.isEmpty ? 1 : 2))
    }
}

/// Une réponse avant l'heure, ou rien. Un groupe de tâches attendrait un
/// modèle qui n'écoute pas l'annulation ; ici, la réponse part sans lui.
final class AnswerDeadline: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<String?, Never>?
    private var tasks: [Task<Void, Never>] = []
    /// La première issue, seule retenue ; elle peut arriver avant `start`.
    private var outcome: String??

    static func first(within limit: Duration, _ work: @escaping @Sendable () async throws -> String?) async -> String? {
        let deadline = AnswerDeadline()
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                deadline.start(continuation, [
                    Task { deadline.finish(try? await work()) },
                    Task {
                        // Annulé : l'autre a déjà répondu.
                        guard (try? await Task.sleep(for: limit)) != nil else { return }
                        deadline.finish(nil)
                    },
                ])
            }
        } onCancel: {
            deadline.finish(nil)
        }
    }

    private func start(_ continuation: CheckedContinuation<String?, Never>, _ tasks: [Task<Void, Never>]) {
        lock.lock()
        let outcome = self.outcome
        if outcome == nil { (self.continuation, self.tasks) = (continuation, tasks) }
        lock.unlock()
        guard let outcome else { return }
        tasks.forEach { $0.cancel() }
        continuation.resume(returning: outcome)
    }

    private func finish(_ answer: String?) {
        lock.lock()
        let (continuation, tasks) = (self.continuation, self.tasks)
        (self.continuation, self.tasks) = (nil, [])
        if outcome == nil { outcome = .some(answer) }
        lock.unlock()
        tasks.forEach { $0.cancel() }
        continuation?.resume(returning: answer)
    }
}

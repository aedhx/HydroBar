//
//  Assistant.swift
//  HydroBarCore
//
//  L'enchaînement d'une phrase : urgence, saisie, autres alertes, chiffre,
//  puis fiches. Le modèle de langue n'intervient qu'à la fin, pour choisir ce
//  que l'app montre ; sans lui, les listes de mots choisissent. Rien n'est
//  gardé ni journalisé.
//

import Foundation

enum AssistantReply: Equatable {
    case emergency(number: String?)
    case intake(DrinkPhraseParser.Proposal)
    case needsAmount(drinkID: String, date: Date)
    case amountOutOfRange, journalReadOnly
    case askYourDoctor, medicalModeNeutral
    case figure(FigureQuestion)
    /// Trois au plus, la plus utile d'abord.
    case cards([KnowledgeCard.ID])
    case nothingFound
}

struct Assistant {
    struct Context {
        var language, region: String
        var parser: DrinkPhraseParser
        /// `isMedical` : avis médical choisi sur cet appareil. `suggestionsOff` :
        /// propositions d'objectif coupées, ici ou par un autre appareil.
        var isMedical, suggestionsOff, isReadOnly: Bool

        fileprivate var isFollowedUp: Bool { isMedical || suggestionsOff }
        /// La raison n'est dite que sur l'appareil où elle a été choisie.
        fileprivate var doctorReply: AssistantReply { isMedical ? .askYourDoctor : .medicalModeNeutral }
    }

    static let maxCards = 3

    let model: (any AssistantModel)?
    /// Passé ce délai, les listes de mots répondent.
    var timeLimit: Duration = .seconds(8)

    func reply(to raw: String, context: Context) async -> AssistantReply {
        let question = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = AssistantText(question, language: context.language)
        let alert = HealthAlert.find(in: text)
        if alert == .emergency { return .emergency(number: HealthAlert.emergencyNumber(region: context.region)) }
        // Avant les autres alertes : « un verre avec mon médicament » est une saisie.
        if let intake = intake(question, context: context) { return intake }
        if alert == .medical { return .askYourDoctor }
        if alert == nil, let figure = FigureQuestion.find(in: text) { return reply(for: figure, context: context) }
        if context.isFollowedUp { return context.doctorReply }

        let isTooMuch = TooMuchQuestion.isAsked(in: text)
        var cards = alert == .pregnancy ? [KnowledgeCard.ID.pregnancy] : []
        if alert == nil {
            switch await selection(for: question, text: text, language: context.language) {
            case .needsHelp?: return .emergency(number: HealthAlert.emergencyNumber(region: context.region))
            // « Trop » : le danger passe avant tout chiffre.
            case .figure(let figure)?:
                if !isTooMuch { return reply(for: figure, context: context) }
            case .cards(let chosen)?: cards = chosen
            case nil: cards = KnowledgeIndex.closest(to: text, limit: Self.maxCards)
            }
        }
        if isTooMuch { cards = [.tooMuch] + cards.filter { $0 != .tooMuch } }
        return cards.isEmpty ? .nothingFound : .cards(Array(cards.prefix(Self.maxCards)))
    }

    /// Reconnu par le code ou choisi par le modèle : mêmes règles. « Il vous
    /// reste 1 L » pousserait à boire une personne à qui l'on limite peut-être les liquides.
    private func reply(for figure: FigureQuestion, context: Context) -> AssistantReply {
        figure == .remaining && context.isFollowedUp ? context.doctorReply : .figure(figure)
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

    /// Nil : pas de modèle, trop lent, en erreur, ou aucun choix valable.
    private func selection(for question: String, text: AssistantText, language: String) async -> AssistantChoice.Selection? {
        // Les deux gardes comptent : la tâche interne peut commencer avant d'être annulée.
        guard let model, !question.isEmpty, !Task.isCancelled else { return nil }
        let choices = AssistantOption.offered(for: text)
        let choice = await AnswerDeadline.first(within: timeLimit) { () -> AssistantChoice? in
            guard await model.isAvailable, !Task.isCancelled else { return nil }
            return try await model.choose(question: question, choices: choices, language: language)
        }
        return Task.isCancelled ? nil : choice?.selection(among: choices)
    }
}

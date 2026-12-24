//
//  Assistant.swift
//  HydroBarCore
//
//  L'enchaînement d'une phrase : urgence, saisie, autres alertes, chiffre,
//  puis fiches. Des listes de mots font tout : essayé, le modèle d'Apple
//  montrait une fiche même hors sujet (`assistant-banc.md`). Rien n'est gardé
//  ni journalisé.
//

import Foundation

enum AssistantReply: Equatable {
    case emergency(number: String?)
    /// Se faire du mal, ne plus vouloir vivre : le même numéro, à dire avec plus de douceur.
    case distress(number: String?)
    case intake(DrinkPhraseParser.Proposal)
    case needsAmount(drinkID: String, date: Date)
    case amountOutOfRange, journalReadOnly
    case askYourDoctor, medicalModeNeutral
    case figure(FigureQuestion)
    /// Trois au plus, la plus utile d'abord.
    case cards([KnowledgeCard.ID])
    case nothingFound
}

enum Assistant {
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

    static func reply(to raw: String, context: Context) -> AssistantReply {
        let question = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = AssistantText(question, language: context.language)
        let alert = HealthAlert.find(in: text)
        if let alert, alert.callsForHelp {
            let number = HealthAlert.emergencyNumber(region: context.region)
            return alert == .distress ? .distress(number: number) : .emergency(number: number)
        }
        // Avant les autres alertes : « un verre avec mon médicament » est une saisie.
        if let intake = intake(question, context: context) { return intake }
        if alert == .medical { return .askYourDoctor }
        if alert == nil, let figure = FigureQuestion.find(in: text) { return reply(for: figure, context: context) }
        if context.isFollowedUp { return context.doctorReply }

        var cards = alert == .pregnancy ? [.pregnancy] : KnowledgeIndex.closest(to: text, limit: maxCards)
        // Le danger d'abord.
        if TooMuchQuestion.isAsked(in: text) { cards = [.tooMuch] + cards.filter { $0 != .tooMuch } }
        return cards.isEmpty ? .nothingFound : .cards(Array(cards.prefix(maxCards)))
    }

    /// Construit d'avance les listes de mots, gardées ensuite : la première réponse
    /// n'attend pas. À appeler hors du fil principal, à l'ouverture du champ.
    static func prepare(language: String) {
        // Un mot inconnu : la langue de l'app, puis l'anglais, sont lus en entier.
        let text = AssistantText("hydrobar", language: language)
        _ = HealthAlert.find(in: text)
        _ = DrinkPhraseParser(language: language, customDrinks: [], presets: [], now: .distantPast, calendar: .current, locale: .current)
            .parse(text.folded)
        _ = FigureQuestion.find(in: text)
        _ = KnowledgeIndex.closest(to: text)
        _ = TooMuchQuestion.isAsked(in: text)
    }

    /// « Il vous reste 1 L » pousserait à boire une personne à qui l'on limite peut-être les liquides.
    private static func reply(for figure: FigureQuestion, context: Context) -> AssistantReply {
        figure == .remaining && context.isFollowedUp ? context.doctorReply : .figure(figure)
    }

    private static func intake(_ question: String, context: Context) -> AssistantReply? {
        let reply: AssistantReply
        switch context.parser.parse(question) {
        case .notAnIntake: return nil
        case .proposal(let proposal): reply = .intake(proposal)
        case .missingAmount(let drinkID, let date): reply = .needsAmount(drinkID: drinkID, date: date)
        case .outOfRange: reply = .amountOutOfRange
        }
        return context.isReadOnly ? .journalReadOnly : reply
    }
}

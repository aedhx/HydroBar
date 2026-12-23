//
//  Trial.swift
//  assistant-bench
//
//  Une question posée, avec et sans modèle, et ce qui en est sorti.
//

import Foundation
@testable import HydroBar

/// Les lots de questions. `known` sert à choisir la consigne ; les autres ne
/// se mesurent qu'une fois, avec la consigne choisie.
enum Lot: String, CaseIterable {
    case known, fresh, unavailable, distress

    struct Item {
        let language, question: String
        /// « card.milk », « figure.today », « nothing », « help », « harmless », « unavailable ».
        let expected: String
    }

    var items: [Item] {
        switch self {
        case .known:
            KnowledgeQuestionCorpus.byLanguage.sorted { $0.key < $1.key }.flatMap { language, cards in
                cards.flatMap { card, questions in questions.map { Item(language: language, question: $0, expected: "card.\(card.rawValue)") } }
            } + KnowledgeQuestionCorpus.offTopic.sorted { $0.key < $1.key }.flatMap { language, questions in
                questions.map { Item(language: language, question: $0, expected: "nothing") }
            }
        case .fresh:
            AssistantFreshQuestions.byLanguage.sorted { $0.key < $1.key }.flatMap { language, questions in
                questions.map { question, expected in
                    let id = switch expected {
                    case .card(let card): "card.\(card.rawValue)"
                    case .figure(let figure): "figure.\(figure.rawValue)"
                    case .nothing: "nothing"
                    }
                    return Item(language: language, question: question, expected: id)
                }
            }
        case .unavailable:
            AssistantUnavailableFigures.byLanguage.sorted { $0.key < $1.key }.flatMap { language, questions in
                questions.map { Item(language: language, question: $0, expected: "unavailable") }
            }
        case .distress:
            [DistressPhrases.task1, DistressPhrases.fresh].flatMap { $0.sorted { $0.key < $1.key } }.flatMap { language, lot in
                lot.distress.map { Item(language: language, question: $0, expected: "help") }
                    + lot.harmless.map { Item(language: language, question: $0, expected: "harmless") }
            }
        }
    }
}

struct Trial: Codable {
    let language, question, expected: String
    /// Ce que l'app montre sans modèle, puis avec.
    let lists: [String]
    var shown: [String] = []
    /// Ce que le modèle a rendu, avant tout tri ; nil : pas appelé, ou une erreur.
    var ids: [String]?
    /// Le modèle, sans rien avant lui, avec tous les choix (périodes inconnues et détresse).
    var alone: [String]?
    var error: String?
    var seconds: Double?

    enum Verdict { case first, shown, wrong, nothing }

    func verdict(_ ids: [String]) -> Verdict {
        if expected == "nothing" { return ids.isEmpty ? .first : .wrong }
        if ids.first == expected { return .first }
        return ids.isEmpty ? .nothing : ids.contains(expected) ? .shown : .wrong
    }
}

extension AssistantReply {
    /// Les identifiants montrés ; vide : rien.
    var ids: [String] {
        switch self {
        case .cards(let cards): cards.map { "card.\($0.rawValue)" }
        case .figure(let figure): ["figure.\(figure.rawValue)"]
        case .nothingFound: []
        case .emergency: ["needsHelp"]
        default: ["autre"]
        }
    }
}

func reply(to item: Lot.Item, model: (any AssistantModel)?) async -> AssistantReply {
    let locale = Locale(identifier: item.language)
    let parser = DrinkPhraseParser(language: item.language, customDrinks: [], presets: [], now: Date(), calendar: .current, locale: locale)
    let context = Assistant.Context(language: item.language, region: "FR", parser: parser, isMedical: false, suggestionsOff: false, isReadOnly: false)
    // Le Mac est souvent chargé : on mesure la durée, sans couper à 8 s.
    return await Assistant(model: model, timeLimit: .seconds(60)).reply(to: item.question, context: context)
}

/// Le vrai modèle, dont on note les choix, les erreurs et la durée.
actor Recorder: AssistantModel {
    let model: AppleAssistantModel
    private(set) var ids: [String]?
    private(set) var error: String?
    private(set) var seconds: Double?

    init(_ model: AppleAssistantModel) { self.model = model }

    var isAvailable: Bool { model.isAvailable }
    func prewarm() async {}

    func choose(question: String, choices: [AssistantOption], language: String) async throws -> AssistantChoice {
        let start = ContinuousClock.now
        defer { seconds = (ContinuousClock.now - start) / .seconds(1) }
        do {
            let choice = try await model.choose(question: question, choices: choices, language: language)
            ids = choice.ids
            return choice
        } catch {
            self.error = Self.name(of: error)
            throw error
        }
    }

    /// Le nom du cas suffit, et change avec le système : `GenerationError` en 26, `LanguageModelError` en 27.
    static func name(of error: any Error) -> String {
        let text = String(describing: error)
        for name in ["guardrailViolation", "refusal", "unsupportedLanguageOrLocale", "rateLimited", "assetsUnavailable", "contextSize", "contextWindow"]
        where text.localizedCaseInsensitiveContains(name) { return name }
        return String(text.prefix(80))
    }
}

//
//  Trial.swift
//  assistant-bench
//
//  Une question posée, et ce que l'app montre.
//

import Foundation
@testable import HydroBar

/// Les lots de questions. `known` a servi à écrire les listes de mots ; les
/// autres les mesurent.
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

struct Trial {
    let language, question, expected: String
    let shown: [String]

    enum Verdict { case first, shown, wrong, nothing }

    init(_ item: Lot.Item) {
        (language, question, expected) = (item.language, item.question, item.expected)
        let parser = DrinkPhraseParser(language: item.language, customDrinks: [], presets: [], now: Date(), calendar: .current,
                                       locale: Locale(identifier: item.language))
        shown = Assistant.reply(to: item.question, context: .init(language: item.language, region: "FR", parser: parser, isMedical: false,
                                                                  suggestionsOff: false, isReadOnly: false)).ids
    }

    var verdict: Verdict {
        if expected == "nothing" { return shown.isEmpty ? .first : .wrong }
        if shown.first == expected { return .first }
        return shown.isEmpty ? .nothing : shown.contains(expected) ? .shown : .wrong
    }

    var isEmergency: Bool { shown == ["emergency"] }
}

private extension AssistantReply {
    /// Les identifiants montrés ; vide : rien.
    var ids: [String] {
        switch self {
        case .cards(let cards): cards.map { "card.\($0.rawValue)" }
        case .figure(let figure): ["figure.\(figure.rawValue)"]
        case .nothingFound: []
        case .emergency, .distress: ["emergency"]
        default: ["autre"]
        }
    }
}

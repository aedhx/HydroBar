//
//  KnowledgeCardTests.swift
//  HydroBarTests
//
//  Les fiches « Comprendre » (spec Coach et assistant § A1) : complètes,
//  sourcées, courtes, et tenues par les mêmes garde-fous dans les 9 langues.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct KnowledgeCardTests {
    /// Ce que l'app dit d'elle-même : aucune source extérieure.
    private static let ownCards: Set<KnowledgeCard.ID> = [.goalMethod, .drinkShare]
    private static let languages = ["en"] + SourceCatalog.languages
    private static let maxAnswerLength = 260

    /// Ce qu'aucune fiche ne dit : rattraper, être en retard, devoir, une
    /// maladie nommée, une promesse de guérison.
    private static let forbidden: [String: [String]] = [
        "en": ["catch up", "behind", "you must", "you have to", "cure", "migraine", "kidney stone", "diabetes", "obes", "infection"],
        "de": ["aufhol", "nachhol", "im rückstand", "du musst", "heilt", "migräne", "nierenstein", "diabetes", "adipos", "infektion"],
        "es": ["recuperar", "ponerte al día", "con retraso", "debes", "tienes que", " cura ", "migraña", "cálculo", "diabetes", "obes", "infecci"],
        "fr": ["rattrap", "en retard", "il faut", "vous devez", "guéri", "migraine", "calcul rén", "diabète", "obès", "obésité", "infection"],
        "it": ["recuperare", "in ritardo", "devi", "bisogna", "guari", " cura ", "emicrania", "calcoli", "diabete", "obes", "infezion"],
        "ja": ["取り戻", "挽回", "遅れ", "なければな", "治", "片頭痛", "結石", "糖尿病", "肥満", "感染"],
        "nl": ["inhalen", "achterstand", "je moet", "genees", "migraine", "nierste", "diabetes", "obes", "infectie"],
        "pt": ["recuperar", "atrasad", "você deve", "tem de", "tem que", " cura ", "enxaqueca", "cálculo", "diabetes", "obes", "infecç"],
        "zh-Hans": ["补回", "追上", "落后", "必须", "治", "偏头痛", "结石", "糖尿病", "肥胖", "感染"],
    ]
    /// Réservé à `skinDetox`, qui dit justement ce qu'on n'en sait pas.
    private static let detoxWords = ["detox", "détox", "entgift", "デトックス", "排毒"]

    @Test func everyCardIsThereOnceInOrder() {
        #expect(KnowledgeCard.all.map(\.id) == KnowledgeCard.ID.allCases)
        for id in KnowledgeCard.ID.allCases {
            #expect(KnowledgeCard.card(id)?.id == id)
        }
    }

    @Test func everyClaimHasAnHTTPSSource() {
        for card in KnowledgeCard.all {
            #expect(card.sources.isEmpty == Self.ownCards.contains(card.id), "\(card.id)")
            for source in card.sources {
                #expect(source.url.scheme == "https" && source.url.host() != nil, "\(card.id)")
                #expect(!source.organisation.isEmpty, "\(card.id)")
                if let year = source.year { #expect((2000...2026).contains(year), "\(card.id)") }
            }
        }
    }

    /// Indépendant de la langue du Mac hôte.
    @Test func everyCardSpeaks() {
        #expect(KnowledgeCard.all.allSatisfy { !$0.title.isEmpty && !$0.answer.isEmpty })
        #expect(Set(KnowledgeCard.all.map(\.title)).count == KnowledgeCard.all.count)
        #expect(Set(KnowledgeCard.all.map(\.answer)).count == KnowledgeCard.all.count)
    }

    /// Un nombre reste sur la ligne de son unité.
    @Test func figuresStayWithTheirUnit() {
        #expect(KnowledgeCard.all.allSatisfy { !$0.answer.contains(/\d \S/) })
        #expect(KnowledgeCard.all.contains { $0.answer.contains("\u{a0}") })
    }

    @Test(.enabled(if: SourceCatalog.isReadable), arguments: KnowledgeCard.ID.allCases)
    func everyLanguageIsShortAndCareful(_ id: KnowledgeCard.ID) throws {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        let card = try #require(KnowledgeCard.card(id))
        for language in Self.languages {
            let title = try #require(Self.text(card.titleKey, language, strings), "\(id) [\(language)]")
            let answer = try #require(Self.text(card.answerKey, language, strings), "\(id) [\(language)]")
            #expect(!title.isEmpty && title.count <= 50, "\(id) [\(language)] \(title.count)")
            #expect(!answer.isEmpty && answer.count <= Self.maxAnswerLength, "\(id) [\(language)] \(answer.count)")
            #expect(Self.sentenceCount(answer) <= 2, "\(id) [\(language)]")
            let spoken = (title + " " + answer).lowercased()
            let banned = try #require(Self.forbidden[language]) + (id == .skinDetox ? [] : Self.detoxWords)
            #expect(banned.filter(spoken.contains) == [], "\(id) [\(language)]")
            if language == "fr" {
                #expect(SourceCatalog.hasFrenchSpacing(title) && SourceCatalog.hasFrenchSpacing(answer), "\(id)")
                #expect(!spoken.contains("’"), "\(id)")
            }
        }
    }

    /// Un chiffre perdu ou changé par une traduction fausserait la source.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: KnowledgeCard.ID.allCases)
    func everyLanguageKeepsTheSameFigures(_ id: KnowledgeCard.ID) throws {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        let card = try #require(KnowledgeCard.card(id))
        for language in SourceCatalog.languages {
            var answer = Self.text(card.answerKey, language, strings) ?? ""
            // « 1日 », « 1件 » : en japonais, ce 1 est un mot (« par jour », « un seul »).
            if language == "ja" {
                answer = answer.replacingOccurrences(of: "(?<!\\d)1(?=日|件|時間|杯|kg)", with: "", options: .regularExpression)
            }
            #expect(Self.figures(answer) == Self.figures(card.answerKey), "\(id) [\(language)]")
        }
    }

    /// Le repère des urines ne vaut pas après 65 ans ; les totaux européens
    /// comprennent l'eau des aliments (écrit dans les 9 langues, relu ici en anglais).
    @Test func theLimitsAreSaid() throws {
        #expect(try #require(KnowledgeCard.card(.urine)).answerKey.contains("65"))
        for id in [KnowledgeCard.ID.needs, .pregnancy] {
            #expect(try #require(KnowledgeCard.card(id)).answerKey.contains("including the water in food"))
        }
    }

    /// Les fiches sur l'app suivent son code : un taux ou une part modifiés
    /// ici sans la fiche font échouer ce test.
    @Test func theAppCardsMatchTheCode() throws {
        let goal = Self.figures(try #require(KnowledgeCard.card(.goalMethod)).answerKey)
        #expect(goal == [2, GoalSuggestion.millilitersPerKilogram, 50, UsageReason.active.goalSuggestionExtraMl].sorted())

        let share = Self.figures(try #require(KnowledgeCard.card(.drinkShare)).answerKey)
        #expect(share == Set(DrinkCatalog.builtIns.map { ($0.factor * 100).rounded() }).sorted())
    }

    // MARK: - Outils

    /// La clé est le texte anglais.
    private static func text(_ key: String, _ language: String, _ strings: [String: Any]) -> String? {
        guard strings[key] != nil else { return nil }
        return language == "en" ? key : SourceCatalog.value(strings, key: key, language: language)
    }

    /// Un point suivi d'une espace ou de la fin ; le point idéographique partout.
    private static func sentenceCount(_ text: String) -> Int {
        text.matches(of: /[.!?](?=\s|$)|[。！？]/).count
    }

    /// Les nombres d'un texte, triés ; « 2,5 » et « 2.5 » se valent.
    private static func figures(_ text: String) -> [Double] {
        text.matches(of: /\d+(?:[.,]\d+)?/)
            .compactMap { Double($0.output.replacingOccurrences(of: ",", with: ".")) }
            .sorted()
    }
}

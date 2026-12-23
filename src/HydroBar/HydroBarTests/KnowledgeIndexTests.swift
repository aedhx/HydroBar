//
//  KnowledgeIndexTests.swift
//  HydroBarTests
//
//  La bonne fiche dans les trois premières, pour des questions courantes des
//  9 langues ; rien pour une question sans rapport.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct KnowledgeIndexTests {
    private func closest(_ raw: String, _ language: String, limit: Int = 6) -> [KnowledgeCard.ID] {
        KnowledgeIndex.closest(to: AssistantText(raw, language: language), limit: limit)
    }

    @Test(arguments: KnowledgeQuestionCorpus.byLanguage.keys.sorted())
    func theRightCardIsInTheFirstThree(language: String) throws {
        let corpus = try #require(KnowledgeQuestionCorpus.byLanguage[language])
        #expect(corpus.map(\.0) == KnowledgeCard.ID.allCases, "une question par fiche")
        for (card, questions) in corpus {
            if language == "fr" || language == "en" { #expect(questions.count == 3) }
            for question in questions {
                let found = closest(question, language)
                #expect(found.prefix(3).contains(card), "\(language) : \(question) → \(found)")
            }
        }
    }

    /// Une phrase est comprise dans la langue de l'app et en anglais.
    @Test(arguments: SourceCatalog.languages) func englishWorksEverywhere(language: String) throws {
        for (card, questions) in try #require(KnowledgeQuestionCorpus.byLanguage["en"]) {
            for question in questions {
                #expect(closest(question, language).prefix(3).contains(card), "\(language) : \(question)")
            }
        }
    }

    @Test(arguments: KnowledgeQuestionCorpus.offTopic.keys.sorted()) func offTopicFindsNothing(language: String) throws {
        for question in try #require(KnowledgeQuestionCorpus.offTopic[language]) {
            #expect(closest(question, language) == [], "\(language) : \(question)")
        }
    }

    /// Le titre d'une fiche, tapé tel quel, la trouve en premier.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: ["en"] + SourceCatalog.languages)
    func everyTitleFindsItsCard(language: String) throws {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for card in KnowledgeCard.all {
            let title = language == "en" ? card.titleKey : try #require(SourceCatalog.value(strings, key: card.titleKey, language: language))
            #expect(closest(title, language).first == card.id, "\(language) : \(title) → \(closest(title, language))")
        }
    }

    @Test func neverMoreThanAskedAndNeverTwice() {
        let long = "café thé sommeil sport chaleur soif urine peau poids lait alcool sucre objectif habitude"
        #expect(closest(long, "fr").count == 6)
        #expect(closest(long, "fr", limit: 2).count == 2)
        #expect(closest(long, "fr", limit: 0) == [])
        #expect(Set(closest(long, "fr", limit: 40)).count == closest(long, "fr", limit: 40).count)
        #expect(closest("", "fr") == [])
    }

    /// La liste des fiches autorisées vient de l'appelant (propositions d'objectif coupées).
    @Test func onlyAllowedCardsComeOut() {
        let text = AssistantText("Comment est calculé mon objectif ?", language: "fr")
        #expect(KnowledgeIndex.closest(to: text).first == .goalMethod)
        let others = KnowledgeCard.all.filter { $0.id != .goalMethod }
        #expect(!KnowledgeIndex.closest(to: text, among: others).contains(.goalMethod))
    }

    /// L'app ne juge pas : la soif et la couleur de l'urine, repères des fiches.
    @Test func haveIDrunkEnoughFindsTheSigns() {
        for (language, question) in [
            ("fr", "Ai-je assez bu ?"), ("en", "Have I drunk enough?"), ("de", "Habe ich genug getrunken?"),
            ("es", "¿He bebido bastante?"), ("it", "Ho bevuto abbastanza?"), ("nl", "Heb ik genoeg gedronken?"),
            ("pt", "Bebi o suficiente?"), ("ja", "十分に飲めていますか？"), ("zh-Hans", "我喝够了吗？"),
        ] {
            #expect(Set([.thirst, .urine]).isSubset(of: closest(question, language)), "\(language) → \(closest(question, language))")
        }
    }
}

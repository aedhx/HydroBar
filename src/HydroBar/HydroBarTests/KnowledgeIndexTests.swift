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
    private func closest(_ raw: String, _ language: String, limit: Int = Assistant.maxCards) -> [KnowledgeCard.ID] {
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
        #expect(closest(long, "fr").count == 3)
        #expect(closest(long, "fr", limit: 2).count == 2)
        #expect(closest(long, "fr", limit: 0) == [])
        #expect(Set(closest(long, "fr", limit: 40)).count == closest(long, "fr", limit: 40).count)
        #expect(closest("", "fr") == [])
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

    /// Un mot du sujet, dans une tout autre question.
    @Test func aWordInPassingIsNotTheSubject() {
        #expect(closest("Combien boire en courant ?", "fr").first == .sport)
        for question in ["How much should I drink on a run?", "Should I drink during my morning run?", "What should I drink after a 10k run?"] {
            #expect(closest(question, "en").first == .sport, "\(question)")
        }
        for (language, question, card) in [
            ("fr", "Boire au cours de la journée ?", KnowledgeCard.ID.sport), ("en", "Is drinking water good in the long run?", .sport),
            ("en", "Will my bottle run out by noon?", .sport), ("fr", "Boire de l'eau chaude le matin ?", .heat),
            ("en", "Is hot water better in the morning?", .heat),
            ("de", "Ist heißes Wasser am Morgen gut?", .heat), ("it", "Bere acqua calda al mattino?", .heat),
            ("nl", "Is warm water 's ochtends goed?", .heat), ("pt", "Beber água quente de manhã?", .heat), ("zh-Hans", "早上喝热水好吗？", .heat),
            ("fr", "Quel jour je bois le moins ?", .noCatchUp), ("en", "Which day do I drink less?", .noCatchUp),
            ("de", "An welchem Tag trinke ich wenig?", .noCatchUp), ("ja", "飲む量が一番少ない曜日は？", .noCatchUp),
        ] {
            #expect(!closest(question, language).contains(card), "\(language) : \(question) → \(closest(question, language))")
        }
        // Le sujet reste trouvé.
        for (language, question) in [
            ("fr", "Il fait très chaud, combien boire ?"), ("fr", "Quand il fait chaud, faut-il éviter les boissons chaudes ?"),
            ("en", "Should I avoid hot drinks when it's hot?"), ("de", "Heiße Getränke im Sommer, ist das gut?"), ("es", "¿Bebidas calientes con calor?"),
            ("it", "Quando fa caldo, vanno bene le bevande calde?"), ("nl", "Warme dranken als het warm is?"),
            ("pt", "Bebida quente quando está quente?"), ("zh-Hans", "天气热可以喝热水吗？"),
        ] {
            #expect(closest(question, language).contains(.heat), "\(language) : \(question) → \(closest(question, language))")
        }
        #expect(closest("J'ai bu moins aujourd'hui, que faire ?", "fr").contains(.noCatchUp))
    }

    /// 12 questions neuves par langue : le résultat des listes, sans modèle.
    /// Au premier essai, avant toute retouche, 55 sur 108 en premier et 62 dans les trois premières.
    @Test func freshQuestionsStayUnderstood() async {
        var understood = 0
        for (language, questions) in AssistantFreshQuestions.byLanguage {
            #expect(questions.count == 12)
            for (question, expected) in questions {
                let text = AssistantText(question, language: language)
                let figure = FigureQuestion.find(in: text)
                let isRight = switch expected {
                case .card(let card): figure == nil && closest(question, language).contains(card)
                case .figure(let wanted): figure == wanted
                case .nothing: figure == nil && closest(question, language).isEmpty
                }
                if isRight { understood += 1 }
            }
        }
        #expect(understood >= 62, "\(understood)")
    }
}

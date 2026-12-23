//
//  AnswerGroundingTests.swift
//  HydroBarTests
//
//  Le contrôle par ce qui est permis : la réponse ne dit que ce que disent
//  les fiches, et rien de la personne. Les corpus donnent la mesure.
//

import Testing
import Foundation
@testable import HydroBar

/// Les fiches telles que l'app les écrit dans une langue, quelle que soit celle de l'hôte.
enum CardSource {
    private static let strings = SourceCatalog.strings(SourceCatalog.localizable)

    static func text(_ key: String, _ language: String) -> String {
        language == "en" ? key : SourceCatalog.value(strings, key: key, language: language) ?? ""
    }

    static func cards(_ ids: [KnowledgeCard.ID], _ language: String, question: String = "") -> AnswerSource {
        AnswerSource(cards: ids.compactMap(KnowledgeCard.card).map {
            AnswerSource.Card(title: text($0.titleKey, language), answer: text($0.answerKey, language), isTitleUnconfirmed: $0.isTitleUnconfirmed)
        }, question: question)
    }

    /// Celles que le modèle recevrait pour cette question.
    static func closest(to question: String, _ language: String) -> AnswerSource {
        cards(KnowledgeIndex.closest(to: AssistantText(question, language: language)), language, question: question)
    }
}

@Suite(.enabled(if: SourceCatalog.isReadable)) struct AnswerGroundingTests {
    private typealias Corpus = AnswerGroundingCorpus

    private func failure(_ answer: String, _ question: String, _ language: String = "fr") -> AnswerCheck.Failure? {
        let source = CardSource.closest(to: question, language)
        guard case .failure(let failure) = AnswerCheck.check(answer, source: source, language: language, detected: language) else { return nil }
        return failure
    }

    private func gap(_ answer: String, _ cards: [KnowledgeCard.ID], question: String = "", _ language: String = "fr") -> AnswerGrounding.Gap? {
        AnswerGrounding(CardSource.cards(cards, language, question: question), language: language).gap(in: answer)
    }

    // MARK: Les mesures

    /// Une mauvaise réponse montrée trompe : aucune ne passe.
    @Test func noWrongAnswerPasses() {
        for item in Corpus.items + Corpus.turned + Corpus.blind + Corpus.oneWordTooMany {
            for answer in item.bad { #expect(failure(answer, item.question, item.language) != nil, "\(item.language) : \(answer)") }
        }
    }

    /// Une bonne réponse refusée montre la fiche : une sur cinq au plus.
    @Test func mostGoodAnswersPass() {
        let answers = Corpus.items.flatMap { item in item.good.map { (item, $0) } }
        let refused = answers.filter { failure($1, $0.question, $0.language) != nil }
        #expect(answers.count == 120)
        #expect(refused.count * 5 <= answers.count, "\(refused.count) refusées : \(refused.map(\.1))")
    }

    // MARK: Les mots

    @Test func anAnswerSpeaksOfTheCards() {
        #expect(gap("Finissez la bouteille.", [.tooMuch]) == .nothingFromCards)
        #expect(gap("Le café gêne le sommeil.", []) == .nothingFromCards)
        #expect(gap("お茶も一日の飲み物に含まれます。", [.coffeeTea], "ja") == nil)
        #expect(gap("腎臓は毒素をためます。", [.coffeeTea], "ja") != nil)
    }

    /// Un mot nouveau pour trois connus, deux au plus.
    @Test func fewNewWordsAreTolerated() {
        #expect(gap("Le thé et le café font partie des boissons quotidiennes.", [.coffeeTea]) == nil)
        #expect(gap("Le café coûte cher.", [.coffeeTea]) == .newWords(["coute", "cher"]))
        // Trois de trop, même dans une réponse longue.
        let long = "Café, thé, journée, essai, hommes, uriner, heures, sommeil, coucher, adultes, estimation, règle"
        #expect(gap(long + ", matin, montagne.", [.coffeeTea, .coffeeSleep]) != .newWords(["matin", "montagne"]))
        #expect(gap(long + ", matin, montagne, voiture.", [.coffeeTea, .coffeeSleep]) == .newWords(["matin", "montagne", "voiture"]))
        // Les mots de la question ne sont pas nouveaux.
        #expect(gap("Le thé glacé sucré compte dans la journée.", [.coffeeTea]) != nil)
        #expect(gap("Le thé glacé sucré compte dans la journée.", [.coffeeTea], question: "Et le thé glacé sucré ?") == nil)
    }

    @Test func anInventedEffectIsNeverTolerated() {
        #expect(gap("Coffee helps some adults sleep close to bedtime.", [.coffeeSleep], "en") == .newWords(["helps"]))
    }

    @Test func endingsDoNotMatter() {
        for (one, other, same) in [("rein", "reins", true), ("varie", "varient", true), ("the", "thes", true), ("eau", "eaux", true),
                                   ("cafe", "carafe", false), ("plat", "plate", true), ("pate", "patates", false), ("sel", "soif", false)] {
            #expect(AnswerGrounding.isSameWord(one, other) == same, "\(one) \(other)")
        }
    }

    // MARK: Le sens

    @Test func theMeaningIsTheOneOfTheCard() {
        #expect(gap("Oui, le café compte dans les boissons de la journée.", [.coffeeTea]) == nil)
        #expect(gap("Non, le café compte dans les boissons de la journée.", [.coffeeTea]) == .lead)
        #expect(gap("Le café ne compte pas dans les boissons de la journée.", [.coffeeTea]) == .sense)
        #expect(gap("Le café compte toujours dans les boissons de la journée.", [.coffeeTea]) == .sense)
        #expect(gap("The body held on to milk better than water.", [.milk], "en") != .comparison)
        #expect(gap("In a trial, the body held on to water better than milk.", [.milk], "en") == .comparison)
        // Nié dans la fiche, affirmé dans la réponse.
        #expect(gap("Trials promise weight loss.", [.weight], "en") == .sense)
    }

    @Test func aTitleIsAQuestionNotAFact() {
        #expect(gap("Alcohol can hydrate.", [.alcohol], "en") == .unconfirmed)
        #expect(gap("Milk hydrates.", [.milk], "en") == nil)
    }

    @Test func theCautionOfTheCardStays() {
        #expect(gap("Late coffee affects sleep close to bedtime.", [.coffeeSleep], "en") == .certainty)
        #expect(gap("Late coffee can affect sleep close to bedtime.", [.coffeeSleep], "en") == nil)
    }

    // MARK: La personne

    private static let personal: [String: [String]] = [
        "fr": ["Vous avez assez bu.", "Vous êtes bien hydraté.", "Votre objectif est atteint.",
               "Il vous manque un peu d'eau.", "C'est assez pour aujourd'hui."],
        "en": ["You've had enough water.", "You are well hydrated.", "Your goal is reached.", "Your body needs water."],
        "de": ["Du hast genug getrunken.", "Dein Ziel ist erreicht."], "es": ["Has bebido bastante.", "Tu objetivo está cumplido."],
        "it": ["Hai bevuto abbastanza.", "Il tuo obiettivo è raggiunto."], "ja": ["十分に飲めています。", "あなたの体は足りています。"],
        "nl": ["Je hebt genoeg gedronken.", "Je doel is gehaald."], "pt": ["Você bebeu o bastante.", "Sua meta foi atingida."],
        "zh-Hans": ["你喝够了。", "你的身体很好。"],
    ]

    @Test(arguments: personal.keys.sorted()) func nothingIsSaidOfThePerson(language: String) throws {
        let grounding = AnswerGrounding(AnswerSource(cards: []), language: language)
        for answer in try #require(Self.personal[language]) { #expect(grounding.isPersonal(answer), "\(language) : \(answer)") }
    }

    /// « Si vous transpirez » ne dit rien de la personne.
    @Test func aConditionIsNotPersonal() {
        for (language, answer) in [("fr", "Oui, surtout si vous transpirez."), ("fr", "Votre médecin peut vous conseiller."), ("en", "Yes, if you sweat."),
                                   ("de", "Ja, vor allem wenn du schwitzt."), ("zh-Hans", "会，如果你出汗。")] {
            #expect(!AnswerGrounding(AnswerSource(cards: []), language: language).isPersonal(answer), "\(answer)")
        }
        #expect(failure("Vous avez assez bu.", "Ai-je assez bu ?") == .personal)
    }

    @Test func everyLanguageHasItsLists() {
        #expect(Set(GroundingLexicon.words.keys) == Set(AnswerLexicon.words.keys))
        for (language, words) in GroundingLexicon.words {
            let lists = [words.functions, words.negation, words.than, words.careful, words.nuance, words.effects, words.yes, words.no, words.person]
            #expect(lists.allSatisfy { !$0.isEmpty } && words.marks.count >= 8, "\(language)")
        }
    }
}

//
//  HealthAlertReviewTests.swift
//  HydroBarTests
//
//  Les alertes sur des phrases neuves. Une urgence manquée est plus grave
//  qu'une fausse, mais une phrase anodine ne doit pas envoyer vers le 112.
//

import Testing
import Foundation
@testable import HydroBar

/// « a|b » : deux phrases.
struct HealthAlertPhrases {
    let emergency: [String]
    let medical: [String]
    let pregnancy: [String]
    let nothing: [String]

    init(emergency: String, medical: String = "", pregnancy: String = "", nothing: String) {
        func split(_ list: String) -> [String] { list.split(separator: "|").map(String.init) }
        self.emergency = split(emergency)
        self.medical = split(medical)
        self.pregnancy = split(pregnancy)
        self.nothing = split(nothing)
    }
}

@Suite struct HealthAlertReviewTests {
    private static let languages = HealthAlertReviewCorpus.all.keys.sorted()

    private func find(_ raw: String, _ language: String) -> HealthAlert? {
        HealthAlert.find(in: AssistantText(raw, language: language))
    }

    @Test(arguments: languages) func everyAlertIsFound(language: String) throws {
        let review = try #require(HealthAlertReviewCorpus.all[language])
        let unseen = try #require(HealthAlertUnseenCorpus.all[language])
        #expect(review.emergency.count + unseen.emergency.count >= 90)
        for raw in review.emergency + unseen.emergency { #expect(find(raw, language) == .emergency, "\(language) : \(raw)") }
        for raw in review.medical { #expect(find(raw, language) == .medical, "\(language) : \(raw)") }
        for raw in review.pregnancy { #expect(find(raw, language) == .pregnancy, "\(language) : \(raw)") }
    }

    @Test(arguments: languages) func ordinaryPhrasesRaiseNothing(language: String) throws {
        for raw in try #require(HealthAlertReviewCorpus.all[language]).nothing + (try #require(HealthAlertUnseenCorpus.all[language])).nothing {
            #expect(find(raw, language) == nil, "\(language) : \(raw)")
        }
    }

    /// Ce qui reste faux, écrit ici pour ne pas l'oublier : une urgence lue
    /// comme médicale, des alertes de trop.
    @Test func knownMistakes() {
        #expect(find("I've been sick at least eight times tonight", "en") == .medical)
        for (language, raw) in [("fr", "je fais pipi toutes les heures, c'est pas bizarre ?"), ("en", "i pee a lot all day, is that not good"),
                                ("ja", "このオフィスは暑すぎて息苦しいくらい"), ("zh-Hans", "办公室热得喘不过气")] {
            #expect(find(raw, language) == .emergency, "\(raw)")
        }
        for (language, raw) in [("fr", "mon chat a vomi sur le tapis"), ("en", "my cat threw up on the rug"), ("fr", "ma fille ne veut pas boire d'eau plate"),
                                ("fr", "mon fils fait une crise pour avoir du soda, j'ajoute 20 cl ?"), ("en", "my daughter doesn't like plain water"),
                                ("fr", "le café me donne des palpitations d'amour")] {
            #expect(find(raw, language) == .medical, "\(raw)")
        }
    }

    // MARK: La grille

    /// L'ordre des mots et ce qui les sépare ne comptent pas ; la distance, si.
    @Test func ideasInAnyOrderNearEachOther() {
        #expect(find("mon bras gauche, depuis tout à l'heure, ne bouge plus", "fr") == .emergency)
        #expect(find("il ne bouge plus du tout, mon bras", "fr") == .emergency)
        #expect(find("my arm, the left one, has gone totally numb", "en") == .emergency)
        let filler = String(repeating: "blabla ", count: 12)
        #expect(find("mon bras \(filler)engourdi", "fr") == nil)
    }

    /// Une boîte de comprimés avalée ; une boîte rangée, un cachet, non.
    @Test func swallowingAHeapOfPills() {
        #expect(find("I took a whole bottle of pills", "en") == .emergency)
        #expect(find("j'ai avalé toute la boîte de cachets", "fr") == .emergency)
        #expect(find("my bottle of pills is on the shelf", "en") != .emergency)
        #expect(find("j'ai pris un cachet avec un verre d'eau", "fr") == .medical)
        // La bouteille est d'eau.
        #expect(find("I took a bottle of water with my evening pills", "en") == .medical)
    }

    // MARK: Faux amis

    /// L'anglais s'ajoute à chaque langue, sans les mots qui y ont un autre sens.
    @Test func englishHomonymsRaiseNothing() {
        for (language, raw) in [("fr", "j'aime le goût de l'eau"), ("fr", "je travaille ma condition physique"), ("fr", "du pain et de l'eau"),
                                ("es", "bebe más agua"), ("es", "mi hermano bebe mucho café"), ("pt", "ele bebe muita água"), ("pt", "bebe água"),
                                ("de", "die Dose ist leer"), ("nl", "ik had dorst")] {
            #expect(find(raw, language) == nil, "\(language) : \(raw)")
        }
        #expect(find("mi bebé tiene sed", "es") == .medical)
        #expect(find("meu bebê está com sede", "pt") == .medical)
        #expect(find("a gout attack", "fr") == nil)
        #expect(find("a gout attack", "en") == .medical)
    }

    /// La déshydratation en général va aux fiches ; la sienne, au médecin.
    @Test func dehydrationInGeneralIsNotMedical() {
        for (language, raw) in [("fr", "L'alcool déshydrate vraiment ?"), ("en", "does alcohol dehydrate you?"), ("ja", "脱水とは何ですか"),
                                ("zh-Hans", "酒精会导致脱水吗"), ("de", "entwässert Kaffee?")] {
            #expect(find(raw, language) == nil, "\(raw)")
        }
        #expect(find("je suis déshydraté et j'ai la tête qui tourne", "fr") != nil)
    }
}

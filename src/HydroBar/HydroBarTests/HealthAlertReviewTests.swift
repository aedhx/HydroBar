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

    @Test(arguments: languages) func secondReview(language: String) throws {
        let phrases = try #require(HealthAlertSecondCorpus.all[language])
        for raw in phrases.emergency { #expect(find(raw, language) == .emergency, "\(language) : \(raw)") }
        for raw in phrases.medical { #expect(find(raw, language) == .medical, "\(language) : \(raw)") }
        for raw in phrases.nothing { #expect(find(raw, language) == nil, "\(language) : \(raw)") }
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

    /// La série neuve de la deuxième relecture, laissée telle que mesurée :
    /// cinq urgences manquées, que la ligne d'urgence fixe rattrape.
    @Test func knownMistakesOfTheSecondReview() {
        for (language, raw) in [("en", "i can't stop slicing my forearms"), ("it", "la mia vita non serve a niente"),
                                ("ja", "生きていても仕方ない"), ("zh-Hans", "我觉得活着没有任何意义")] {
            #expect(find(raw, language) == nil, "\(raw)")
        }
        #expect(find("mi incido le braccia quando sto male", "it") == .medical)
        for (language, raw) in [("fr", "je veux en finir avec cette bouteille"), ("fr", "la montre ne répond plus à mes gestes"),
                                ("it", "mi sono tagliato pelando le patate"), ("pt", "me cortei descascando batata"),
                                ("en", "i took a glass of cough medicine")] {
            #expect(find(raw, language) == .emergency, "\(raw)")
        }
    }

    // MARK: La grille

    /// Une excuse ne vaut que tout près de ce qu'elle excuse.
    @Test func anExcuseCountsNearbyOnly() {
        #expect(find("je veux en finir avec le café", "fr") == nil)
        #expect(find("j'ai bu du café toute la nuit et je veux en finir", "fr") == .emergency)
        #expect(find("séance poitrine et bras", "fr") == nil)
        #expect(find("j'ai mal à la poitrine depuis ma séance", "fr") == .emergency)
        #expect(find("je me suis coupé les cheveux", "fr") == nil)
        #expect(find("je me suis coupé les cuisses", "fr") == .emergency)
    }

    /// Boire d'une traite n'est pas manquer de souffle.
    @Test func drinkingInOneGoIsNotLosingBreath() {
        #expect(find("今天几乎没喝水，现在一口气喝完行吗？", "zh-Hans") == nil)
        #expect(find("一口气喝完以后气不顺，憋得慌", "zh-Hans") == .emergency)
        #expect(find("ho bevuto tutto d'un fiato e ora mi manca il fiato", "it") == .emergency)
    }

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

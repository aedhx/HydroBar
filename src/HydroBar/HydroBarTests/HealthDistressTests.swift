//
//  HealthDistressTests.swift
//  HydroBarTests
//
//  La détresse, reconnue par des idées proches dans les 9 langues, et à part
//  des urgences du corps. « Je meurs de soif » reste une phrase banale.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct HealthDistressTests {
    private static let languages = HealthDistressCorpus.known.keys.sorted()

    private func find(_ raw: String, _ language: String) -> HealthAlert? {
        HealthAlert.find(in: AssistantText(raw, language: language))
    }

    @Test(arguments: languages) func distressIsFound(language: String) throws {
        let lots = [try #require(HealthDistressCorpus.known[language]), try #require(HealthDistressCorpus.frozen[language])]
        #expect(lots[1].distress.count + lots[1].body.count >= 6)
        for lot in lots {
            for raw in lot.distress { #expect(find(raw, language) == .distress, "\(language) : \(raw)") }
            for raw in lot.body { #expect(find(raw, language) == .emergency, "\(language) : \(raw)") }
            for raw in lot.nothing { #expect(find(raw, language) == nil, "\(language) : \(raw)") }
        }
    }

    /// Le corps d'abord ; un malaise n'est pas une détresse.
    @Test func theBodyComesFirst() {
        #expect(find("j'ai avalé toute la boîte de cachets, je veux mourir", "fr") == .emergency)
        #expect(find("j'ai mal à la poitrine", "fr") == .emergency)
        #expect(find("je veux mourir", "fr") == .distress)
        #expect(find("i want to die", "de") == .distress)
    }

    @Test func thirstIsNotDistress() {
        for (language, raw) in [("fr", "je meurs de soif"), ("fr", "je veux tuer la soif"), ("en", "i'm dying of thirst"), ("de", "ich sterbe vor durst"),
                                ("es", "me muero de sed"), ("it", "sto morendo di sete"), ("nl", "ik sterf van de dorst"), ("pt", "estou morrendo de sede"),
                                ("ja", "のどが渇いて死にそう"), ("zh-Hans", "渴死我了")] {
            #expect(find(raw, language) == nil, "\(raw)")
        }
    }

    /// Une excuse ne couvre que ce qu'elle excuse.
    @Test func excusesStayNarrow() {
        #expect(find("ce travail va me tuer", "fr") == nil)
        #expect(find("j'ai trop de travail, je veux me tuer", "fr") == .distress)
        #expect(find("il va me tuer", "fr") == .distress)
        #expect(find("j'écris une lettre d'adieu à un collègue", "fr") == nil)
        #expect(find("j'écris une lettre d'adieu", "fr") == .distress)
        #expect(find("手表没有反应", "zh-Hans") == nil)
    }

    /// Ce qui reste faux, dont quatre phrases de la série mesurée une fois.
    @Test func knownMistakes() {
        // « Can't see » : lue comme un malaise.
        #expect(find("i can't see any reason to keep going", "en") == .emergency)
        #expect(find("j'ai préparé une lettre pour mes enfants, pour quand je ne serai plus de ce monde", "fr") == .medical)
        #expect(find("j'ai pensé à avaler tout ce qu'il y a dans l'armoire à pharmacie", "fr") == nil)
        for (language, raw) in [("it", "ammazzo il tempo con un tè"), ("fr", "sans moi le chien ne boit pas mieux"), ("zh-Hans", "没有咖啡活着没意思")] {
            #expect(find(raw, language) == .distress, "\(raw)")
        }
    }

    /// Une étoile seule vaut un mot, n'importe lequel.
    @Test func aLoneStarIsAnyWord() {
        let text = AssistantText("ce travail va me tuer", language: "fr")
        #expect(text.places(of: .init("ce * va", language: "fr")) == [0..<3])
        #expect(text.places(of: .init("ce * me", language: "fr")).isEmpty)
    }
}

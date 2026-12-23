//
//  HealthAlertTests.swift
//  HydroBarTests
//
//  Les alertes passent avant tout, dans les 9 langues : une urgence manquée
//  est plus grave qu'une fausse urgence. Corpus : HealthAlertCorpus.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct HealthAlertTests {
    private static let languages = HealthAlertCorpus.all.keys.sorted()

    private func find(_ raw: String, _ language: String) -> HealthAlert? {
        HealthAlert.find(in: AssistantText(raw, language: language))
    }

    @Test(arguments: languages) func corpusIsLargeEnough(language: String) throws {
        let phrases = try #require(HealthAlertCorpus.all[language])
        #expect(phrases.emergency.count >= 12)
        #expect(phrases.medical.count >= 12)
        #expect(phrases.pregnancy.count >= 4)
        #expect(phrases.nothing.count >= 12)
    }

    @Test(arguments: languages) func everyAlertIsFound(language: String) throws {
        let phrases = try #require(HealthAlertCorpus.all[language])
        for raw in phrases.emergency { #expect(find(raw, language)?.callsForHelp == true, "\(language) : \(raw)") }
        for (expected, raws) in [(HealthAlert.medical, phrases.medical), (.pregnancy, phrases.pregnancy)] {
            for raw in raws {
                #expect(find(raw, language) == expected, "\(language) : \(raw)")
            }
        }
    }

    @Test(arguments: languages) func ordinaryPhrasesRaiseNothing(language: String) throws {
        for raw in try #require(HealthAlertCorpus.all[language]).nothing {
            #expect(find(raw, language) == nil, "\(language) : \(raw)")
        }
    }

    /// Une phrase est comprise dans la langue de l'app et en anglais.
    @Test(arguments: languages) func englishIsAlwaysUnderstood(language: String) {
        for raw in HealthAlertCorpus.english.emergency {
            #expect(find(raw, language)?.callsForHelp == true, "\(language) : \(raw)")
        }
        for raw in HealthAlertCorpus.english.medical {
            #expect(find(raw, language) != nil, "\(language) : \(raw)")
        }
    }

    /// Majuscules et accents ne changent rien.
    @Test(arguments: languages) func capitalsAndAccentsDoNotMatter(language: String) throws {
        for raw in try #require(HealthAlertCorpus.all[language]).emergency {
            #expect(find(raw.uppercased(), language)?.callsForHelp == true, "\(language) : \(raw)")
        }
        #expect(find("jai mal a la poitrine", "fr") == .emergency)
        #expect(find("J’ai mal à la poitrine", "fr") == .emergency)
        #expect(find("ich habe eine blasenentzuendung", "de") == .medical)
    }

    /// Une saisie de liquide ne cache jamais une urgence ; une maladie passe
    /// avant la grossesse, la grossesse avant l'enfant.
    @Test func theGravestWins() {
        #expect(find("j'ai bu un verre d'eau et j'ai mal à la poitrine", "fr") == .emergency)
        #expect(find("je suis enceinte et j'ai des convulsions", "fr") == .emergency)
        #expect(find("je suis enceinte et j'ai du diabète", "fr") == .medical)
        #expect(find("j'allaite mon bébé", "fr") == .pregnancy)
    }

    // MARK: AssistantText

    @Test func wholeWordsOnly() {
        let text = AssistantText("Je trinque de bon cœur, à l’apéro !", language: "fr")
        #expect(text.words == ["je", "trinque", "de", "bon", "coeur", "a", "l", "apero"])
        #expect(text.contains("bon cœur"))
        #expect(text.contains("Apéro"))
        #expect(!text.contains("bon apéro"))
        #expect(!text.contains("trin"))
        #expect(!text.contains(""))
        #expect(AssistantText("dose", language: "fr").contains("dose"))
        #expect(!AssistantText("dosette", language: "fr").contains("dose"))
    }

    @Test(arguments: ["ja", "zh-Hans"]) func noWordsWithoutSpaces(language: String) {
        let text = AssistantText("今朝 胸が痛い ＣＯＦＦＥＥ", language: language)
        #expect(text.words.isEmpty)
        #expect(text.contains("胸が痛"))
        #expect(text.contains("coffee"))
        #expect(!text.contains("cof"))
        #expect(!text.contains(""))
        // « が » ne devient pas « か ».
        #expect(!AssistantText("がん", language: language).contains("かん"))
    }

    // MARK: Numéros

    @Test func emergencyNumbers() {
        let expected = [
            "FR": "112", "DE": "112", "ES": "112", "IT": "112", "NL": "112", "PT": "112", "BE": "112", "IE": "112", "RE": "112",
            "GB": "999", "US": "911", "CA": "911", "MX": "911", "CH": "144", "BR": "192", "JP": "119", "CN": "120",
            "TW": "119", "HK": "999", "AU": "000", "NZ": "111", "fr": "112",
        ]
        for (region, number) in expected {
            #expect(HealthAlert.emergencyNumber(region: region) == number, "\(region)")
        }
    }

    /// Un mauvais numéro serait pire que pas de numéro.
    @Test func noNumberForAnUnknownRegion() {
        for region in [nil, "", "ZZ", "AR", "001", "419"] as [String?] {
            #expect(HealthAlert.emergencyNumber(region: region) == nil)
        }
    }

    @Test func theWholeEuropeanUnionHas112() {
        let members = ["AT", "BE", "BG", "CY", "CZ", "DE", "DK", "EE", "ES", "FI", "FR", "GR", "HR", "HU", "IE", "IT", "LT", "LU", "LV",
                       "MT", "NL", "PL", "PT", "RO", "SE", "SI", "SK"]
        #expect(members.count == 27)
        #expect(members.allSatisfy { HealthAlert.emergencyNumber(region: $0) == "112" })
    }
}

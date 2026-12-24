//
//  HealthAlertTextTests.swift
//  HydroBarTests
//
//  Les textes de la recherche, de l'urgence et de la phrase, dans les 9
//  langues ; et rien de ce qui se tape n'est gardé.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct HealthAlertTextTests {
    @Test func theEmergencyNumberOpensThePhone() {
        #expect(HealthAlertText.phoneURL(number: "112")?.absoluteString == "tel:112")
        #expect(HealthAlertText.phoneURL(number: nil) == nil)
        #expect(HealthAlertText.line(number: "112").contains("112"))
        #expect(!HealthAlertText.line(number: nil).contains("%"))
        #expect(HealthAlertText.message(.distress) != HealthAlertText.message(.emergency))
        // Aucun numéro d'écoute écrit dans le texte : seul celui de l'app, vérifié.
        #expect(!HealthAlertText.message(.distress).contains { $0.isNumber })
    }

    /// Malaise : le numéro d'abord. Détresse : les mots d'abord.
    @Test func voiceOverSaysWhatMattersFirst() {
        #expect(HealthAlertText.announcement(.emergency, number: "112").hasPrefix(HealthAlertText.call(number: "112")))
        #expect(HealthAlertText.announcement(.distress, number: "112").hasPrefix(HealthAlertText.message(.distress)))
        #expect(HealthAlertText.announcement(.medical, number: "112") == HealthAlertText.message(.medical))
    }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func everyTextIsTranslated() throws {
        let source = SourceCatalog.source("HydroBarUI/HealthAlertText.swift") + SourceCatalog.source("HydroBarUI/DrinkPhraseEntry.swift")
        let keys = source.matches(of: /String\(localized: "([^"]+)"/).map { String($0.1) } + ["Coffee, sleep, exercise…", "No Matching Card", "Clear"]
        #expect(keys.count >= 17)
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for key in keys {
            for language in SourceCatalog.languages {
                let text = try #require(SourceCatalog.value(strings, key: key, language: language), "\(key) [\(language)]")
                #expect(text.matches(of: /%(1\$|2\$)?@/).count == key.matches(of: /%(1\$|2\$)?@/).count, "\(text)")
                if language == "fr" { #expect(SourceCatalog.hasFrenchSpacing(text) && !text.contains("’"), "\(text)") }
                for banned in ["intelligence", "Intelligenz", "inteligencia", "人工知能", "人工智能", "AI ", "rattrap", "il faut"] {
                    #expect(!text.contains(banned), "\(text)")
                }
            }
        }
    }

    /// Ce qui se tape n'est gardé nulle part : ni réglage, ni journal technique, ni état de scène.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func nothingIsKept() {
        for file in ["HydroBarCore/KnowledgeSearch.swift", "HydroBarCore/DrinkPhraseFilling.swift", "HydroBarUI/KnowledgeSearchView.swift",
                     "HydroBarUI/DrinkPhraseEntry.swift", "HydroBarUI/PastDrinkForm.swift", "HydroBarUI/PastDrinkForm+Timing.swift", "HydroBarCore/CutText.swift",
                     "HydroBariOS/KnowledgeSettingsForm.swift",
                     "HydroBar/KnowledgeSettingsCard.swift", "HydroBarShared/HydrationManager+DrinkPhrase.swift"] {
            let source = SourceCatalog.source(file)
            #expect(!source.isEmpty, "\(file)")
            for word in ["SceneStorage", "AppStorage", "Logger(", "os_log", "print(", "URLSession", ".set("] {
                #expect(!source.contains(word), "\(file) : \(word)")
            }
        }
    }

    /// Aucune adresse `tel:` sur le Mac : rien ne s'ouvre, le numéro se copie.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func nothingOpensThePhoneOnTheMac() {
        let source = SourceCatalog.source("HydroBar/HealthAlertView+Mac.swift")
        #expect(source.contains("struct HealthAlertView"))
        for word in ["phoneURL", "tel:", "openURL", "NSWorkspace.shared.open"] { #expect(!source.contains(word), "\(word)") }
    }
}

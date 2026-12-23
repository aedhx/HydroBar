//
//  TodayLayoutTextTests.swift
//  HydroBarTests
//
//  Les textes d'Essentiel et de Complet, dans les neuf langues.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct TodayLayoutTextTests {
    static let keys = [
        "Your Today screen", "Start simple. Change it all later with “%@”.",
        "Essential", "Complete", "Your ring, your streak and your keys.", "Your ring and your keys.",
        "With today's drinks, the challenge, the goal bonuses and the log preview.", "Layout",
    ]

    @Test(.enabled(if: SourceCatalog.isReadable))
    func stringsAreTranslated() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for key in Self.keys {
            for language in SourceCatalog.languages {
                let value = SourceCatalog.value(strings, key: key, language: language) ?? ""
                #expect(!value.isEmpty, "\(key) [\(language)]")
                #expect(value.contains("%@") == key.contains("%@"), "\(key) [\(language)]")
            }
            #expect(SourceCatalog.hasFrenchSpacing(SourceCatalog.value(strings, key: key, language: "fr") ?? ""), "\(key)")
        }
        #expect(strings["Restore Default Layout"] == nil)
        #expect(strings["With the challenge, the tips and the log."] == nil)
        #expect(strings["Start simple. You can add everything later."] == nil)
        #expect(strings["Change your mind anytime with “%@”, at the bottom of the screen."] == nil)
        // Accordé avec « Disposição ».
        #expect(SourceCatalog.value(strings, key: "Complete", language: "pt") == "Completa")
    }

    /// L'interrupteur et le résumé disent le même mot, qui peut se couper
    /// (trait d'union conditionnel) dans la colonne étroite du résumé.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func theGermanLogPreviewIsOneWord() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        let block = SourceCatalog.value(strings, key: "Log Preview", language: "de")
        #expect(block == "Protokoll\u{AD}vorschau")
        let summary = SourceCatalog.value(
            strings, key: "With today's drinks, the challenge, the goal bonuses and the log preview.", language: "de")
        #expect(summary?.hasSuffix(" und Protokoll\u{AD}vorschau.") == true)
    }

    @Test func aHiddenStreakIsNotMentioned() {
        #expect(TodayLayoutText.summary(.essential, showsStreak: true) != TodayLayoutText.summary(.essential, showsStreak: false))
        #expect(TodayLayoutText.summary(.complete, showsStreak: true) == TodayLayoutText.summary(.complete, showsStreak: false))
    }

    @Test func theSubtitleQuotesTheRealButton() {
        #expect(TodayLayoutText.subtitle.contains(
            String(localized: "Edit Today", comment: "The button at the bottom of Today that opens edit mode")))
    }
}

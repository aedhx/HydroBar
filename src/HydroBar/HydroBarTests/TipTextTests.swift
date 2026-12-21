//
//  TipTextTests.swift
//  HydroBarTests
//
//  Les textes des astuces (spec 2026-12-21 § 3.1) : traduits, typographie
//  française, et noms tirés du catalogue plutôt que recopiés.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct TipTextTests {
    static let keys = [
        "Your Progress on the Home Screen", "Touch and hold the wallpaper, then tap Edit.",
        "Fancy a Small Challenge?", "For example “%1$@” or “%2$@”. One week, at your own pace.",
        "Without Opening the App", "Add a glass from Control Center, or say to Siri: “%@”.",
    ]

    @Test func messagesCiteTheCatalog() {
        #expect(TipText.challengesMessage.contains(ChallengeText.name(.noSoda)))
        #expect(TipText.challengesMessage.contains(ChallengeText.name(.wakeGlass)))
        #expect(TipText.quickAddMessage.contains(AlsoPageText.siriAddWater))
    }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func tipStringsAreTranslated() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for key in Self.keys {
            for language in SourceCatalog.languages {
                #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(key) [\(language)]")
            }
            #expect(SourceCatalog.hasFrenchSpacing(SourceCatalog.value(strings, key: key, language: "fr") ?? ""), "\(key)")
        }
    }
}

//
//  AlsoPageTests.swift
//  HydroBarTests
//
//  La page « Et aussi » de l'accueil (spec 2026-12-21 § 2) : étapes, lien
//  App Store, texte de « L'autre appareil » selon la synchro, chaînes et
//  phrase Siri traduites. Aucun texte attendu dans la langue de l'hôte.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct AlsoPageTests {
    static let keys = [
        "And Also", "Three things to know, nothing to set.",
        "One-week challenges, at your own pace. For example: “%@”.", "In Settings, Hydration page.",
        "See Challenges", "Everywhere", "Add a glass from the widget, Control Center or Siri: “%@”.",
        "Add a glass with a keyboard shortcut, the desktop widget, the Shortcuts app or Siri.",
        "Add water in HydroBar", "The Other Device", "HydroBar is also on Mac, in the menu bar.",
        "HydroBar is also on iPhone.", "Everything syncs through iCloud, no HydroBar account needed.",
        "Sign in to iCloud in Settings to sync.", "Sign in to iCloud in System Settings to sync.",
        "Send the Link", "Open in the App Store", "Scan with your iPhone", "Free, no subscription.",
    ]
    static let shortcutPhrases = [
        "Log a drink in ${applicationName}", "Add water in ${applicationName}",
        "How much have I drunk in ${applicationName}", "${applicationName} status",
        "Undo last drink in ${applicationName}",
    ]

    @Test func onboardingHasFiveStepsEndingWithAlso() {
        #expect(OnboardingStep.count == 5)
        #expect(OnboardingStep.allCases.last == .also)
        #expect(OnboardingStep.reminders.rawValue == 3)
        #expect(!OnboardingStep.reminders.isLast)
        #expect(OnboardingStep.also.isLast)
    }

    @Test func debugStepAcceptsOneToFive() {
        #expect(OnboardingStep.debugIndex(requested: 1) == 0)
        #expect(OnboardingStep.debugIndex(requested: 5) == 4)
        #expect(OnboardingStep.debugIndex(requested: 0) == nil)
        #expect(OnboardingStep.debugIndex(requested: 6) == nil)
    }

    @Test func appStoreLinkIsTheUniversalListing() {
        #expect(AppLinks.appStore.absoluteString == "https://apps.apple.com/app/id6822246305")
    }

    @Test func syncNoteFollowsTheSyncState() {
        #expect(AlsoPage.syncNote(for: .disabled) == .hidden)
        #expect(AlsoPage.syncNote(for: .noAccount) == .signIn)
        for state in [SyncState.syncing, .upToDate(lastSync: nil), .quotaFull, .error, .accountChanged] {
            #expect(AlsoPage.syncNote(for: state) == .synced)
        }
        #expect(AlsoPage.featuredChallenge == .noSoda)
    }

    @Test func otherDeviceBodyAddsOrDropsTheSyncSentences() {
        let text = AlsoPageText.self
        #expect(text.otherDeviceBody(platform: .iPhone, note: .synced) == text.joined([text.alsoOnMac, text.syncs]))
        #expect(text.otherDeviceBody(platform: .iPhone, note: .signIn)
                == text.joined([text.alsoOnMac, text.syncs, text.signInPhone]))
        #expect(text.otherDeviceBody(platform: .iPhone, note: .hidden) == text.alsoOnMac)
        #expect(text.otherDeviceBody(platform: .mac, note: .signIn)
                == text.joined([text.alsoOnIPhone, text.syncs, text.signInMac]))
        #expect(text.otherDeviceBody(platform: .mac, note: .hidden) == text.alsoOnIPhone)
    }

    @Test func sentencesJoinWithoutASpaceAfterAnIdeographicFullStop() {
        #expect(AlsoPageText.joined(["One.", "Two."]) == "One. Two.")
        #expect(AlsoPageText.joined(["一。", "二。"]) == "一。二。")
        #expect(AlsoPageText.joined(["Alone."]) == "Alone.")
    }

    @Test func cardsCiteTheCatalogNotACopy() {
        #expect(AlsoPageText.challengesBody.contains(ChallengeText.name(.noSoda)))
        #expect(AlsoPageText.everywherePhone.contains(AlsoPageText.siriAddWater))
    }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func alsoStringsAreTranslated() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for key in Self.keys {
            for language in SourceCatalog.languages {
                #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(key) [\(language)]")
            }
            #expect(SourceCatalog.hasFrenchSpacing(SourceCatalog.value(strings, key: key, language: "fr") ?? ""), "\(key)")
        }
    }

    /// La phrase citée est celle que Siri connaît, dans chaque langue (écart 4).
    @Test(.enabled(if: SourceCatalog.isReadable))
    func quotedSiriPhraseIsTheDeclaredAppShortcut() {
        let shortcuts = SourceCatalog.strings(SourceCatalog.appShortcuts)
        let localizable = SourceCatalog.strings(SourceCatalog.localizable)
        let intents = SourceCatalog.source("HydroBarIntents/HydroBarIntents.swift")
        for phrase in Self.shortcutPhrases {
            let declared = phrase.replacingOccurrences(of: "${applicationName}", with: "\\(.applicationName)")
            #expect(intents.contains("\"\(declared)\""), "\(phrase)")
            for language in SourceCatalog.languages {
                let value = SourceCatalog.value(shortcuts, key: phrase, language: language) ?? ""
                #expect(value.contains("${applicationName}"), "\(phrase) [\(language)]")
            }
        }
        for language in SourceCatalog.languages {
            let declared = SourceCatalog.value(shortcuts, key: "Add water in ${applicationName}", language: language)
            let quoted = SourceCatalog.value(localizable, key: "Add water in HydroBar", language: language)
            #expect(declared?.replacingOccurrences(of: "${applicationName}", with: "HydroBar") == quoted, "\(language)")
        }
    }
}

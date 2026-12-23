//
//  AlsoPageText.swift
//  HydroBar
//
//  Les textes de la page « Et aussi » (spec 2026-12-21 § 2.2), communs à
//  l'iPhone et au Mac. Le défi cité vient du catalogue des défis, la phrase
//  Siri est celle déclarée dans AppShortcuts.xcstrings (un test les garde
//  identiques, langue par langue).
//

import Foundation

enum AlsoPageText {
    static var title: String {
        String(localized: "And Also", comment: "Onboarding: title of the last step (things to know, nothing to set)")
    }

    static var subtitle: String {
        String(localized: "Three things to know, nothing to set.", comment: "Onboarding: subtitle of the last step")
    }

    // MARK: Défis

    static var challengesTitle: String {
        String(localized: "Challenges", comment: "Settings section: calm challenges")
    }

    static var challengesBody: String {
        String(format: String(localized: "One-week challenges, at your own pace. For example: “%@”.",
                              comment: "Onboarding last step, Challenges card; %@ is a challenge name"),
               ChallengeText.name(AlsoPage.featuredChallenge))
    }

    static var challengesMacHint: String {
        String(localized: "In Settings, Hydration page.", comment: "Onboarding last step on Mac: where to find challenges")
    }

    static var seeChallenges: String {
        String(localized: "See Challenges", comment: "Button: closes the onboarding and opens the challenge list")
    }

    // MARK: Partout

    static var everywhereTitle: String {
        String(localized: "Everywhere", comment: "Onboarding last step: title of the quick add card")
    }

    static var everywherePhone: String {
        String(format: String(localized: "Add a glass from the widget, Control Center or Siri: “%@”.",
                              comment: "Onboarding last step on iPhone, quick add card; %@ is the Siri phrase"),
               siriAddWater)
    }

    static var everywhereMac: String {
        String(localized: "Add a glass with a keyboard shortcut, the desktop widget, the Shortcuts app or Siri.",
               comment: "Onboarding last step on Mac, quick add card")
    }

    /// La phrase « Add water in ${applicationName} » d'AppShortcuts.xcstrings, avec le nom de l'app.
    static var siriAddWater: String {
        String(localized: "Add water in HydroBar",
               comment: "Siri phrase quoted in the app; must match “Add water in ${applicationName}” in AppShortcuts.xcstrings")
    }

    // MARK: L'autre appareil

    static var otherDeviceTitle: String {
        String(localized: "The Other Device", comment: "Onboarding last step: title of the card about the other device")
    }

    static var alsoOnMac: String {
        String(localized: "HydroBar is also on Mac, in the menu bar.", comment: "Onboarding last step on iPhone: the Mac app")
    }

    static var alsoOnIPhone: String {
        String(localized: "HydroBar is also on iPhone.", comment: "Onboarding last step on Mac: the iPhone app")
    }

    static var syncs: String {
        String(localized: "Your drinks and shared settings sync through iCloud, no HydroBar account needed.",
               comment: "Onboarding last step: iCloud sync, no HydroBar account")
    }

    static var signInPhone: String {
        String(localized: "Sign in to iCloud in Settings to sync.",
               comment: "Onboarding last step on iPhone, when no iCloud account")
    }

    static var signInMac: String {
        String(localized: "Sign in to iCloud in System Settings to sync.",
               comment: "Onboarding last step on Mac, when no iCloud account")
    }

    static var sendLink: String {
        String(localized: "Send the Link", comment: "Button: shares the App Store link")
    }

    static var openInAppStore: String {
        String(localized: "Open in the App Store", comment: "Button: opens the App Store page of HydroBar")
    }

    static var scanWithIPhone: String {
        String(localized: "Scan with your iPhone", comment: "Caption under the QR code of the App Store page (Mac)")
    }

    static var free: String {
        String(localized: "Free, no subscription.", comment: "Onboarding last step: footnote")
    }

    // MARK: Composition

    /// Des phrases à la suite : une espace entre elles, sauf après le point
    /// idéographique (japonais, chinois).
    static func joined(_ parts: [String]) -> String {
        parts.reduce("") { text, part in
            guard !text.isEmpty else { return part }
            return text.hasSuffix("。") ? text + part : text + " " + part
        }
    }

    static func otherDeviceBody(platform: AlsoPage.Platform, note: AlsoPage.SyncNote) -> String {
        var parts = [platform == .iPhone ? alsoOnMac : alsoOnIPhone]
        if note != .hidden { parts.append(syncs) }
        if note == .signIn { parts.append(platform == .iPhone ? signInPhone : signInMac) }
        return joined(parts)
    }
}

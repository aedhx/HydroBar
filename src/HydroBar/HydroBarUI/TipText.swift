//
//  TipText.swift
//  HydroBar
//
//  Les textes des trois astuces d'Aujourd'hui (spec 2026-12-21 § 3.1). Hors
//  de TipKit pour être testés depuis l'app Mac.
//

import Foundation

enum TipText {
    static var widgetTitle: String {
        String(localized: "Your Progress on the Home Screen", comment: "Tip title: suggests adding the HydroBar widget")
    }

    static var widgetMessage: String {
        String(localized: "Touch and hold the wallpaper, then tap Edit.", comment: "Tip message: how to add a widget on iPhone")
    }

    static var challengesTitle: String {
        String(localized: "Fancy a Small Challenge?", comment: "Tip title: suggests trying a challenge")
    }

    static var challengesMessage: String {
        String(format: String(localized: "For example “%1$@” or “%2$@”. One week, at your own pace.",
                              comment: "Tip message: two challenge names given as examples"),
               ChallengeText.name(.noSoda), ChallengeText.name(.wakeGlass))
    }

    static var quickAddTitle: String {
        String(localized: "Without Opening the App", comment: "Tip title: quick ways to add a glass")
    }

    static var quickAddMessage: String {
        String(format: String(localized: "Add a glass from Control Center, or say to Siri: “%@”.",
                              comment: "Tip message: %@ is the Siri phrase"),
               AlsoPageText.siriAddWater)
    }
}

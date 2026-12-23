//
//  TodayLayoutText.swift
//  HydroBar
//
//  Les textes des deux dispositions d'Aujourd'hui, partagés par l'accueil et
//  le mode Modifier (spec Cartes en feutrine § 2.2 et 2.4).
//

import Foundation

enum TodayLayoutText {
    static var title: String {
        String(localized: "Your Today screen", comment: "Onboarding step title: choose what the Today screen shows")
    }

    static var subtitle: String {
        String(localized: "Start simple. You can add everything later.", comment: "Onboarding step subtitle, Today screen")
    }

    /// Le bouton cité garde son nom traduit.
    static var reminder: String {
        String(format: String(localized: "Change your mind anytime with “%@”, at the bottom of the screen.",
                              comment: "Onboarding, Today screen step; %@ is the Edit Today button"),
               String(localized: "Edit Today", comment: "The button at the bottom of Today that opens edit mode"))
    }

    static func name(_ preset: TodayPreset) -> String {
        switch preset {
        case .essential: String(localized: "Essential", comment: "Today layout: only the ring, the streak and the keys")
        case .complete: String(localized: "Complete", comment: "Today layout: every block is shown")
        }
    }

    /// Ce que la disposition montre, sans parler d'une série masquée.
    static func summary(_ preset: TodayPreset, showsStreak: Bool) -> String {
        switch preset {
        case .essential where showsStreak:
            String(localized: "Your ring, your streak and your keys.", comment: "What the Essential layout shows")
        case .essential:
            String(localized: "Your ring and your keys.", comment: "What the Essential layout shows when the streak is hidden")
        case .complete:
            String(localized: "With today's drinks, the challenge, the goal bonuses and the log preview.", comment: "What the Complete layout adds, named like the blocks of edit mode")
        }
    }
}

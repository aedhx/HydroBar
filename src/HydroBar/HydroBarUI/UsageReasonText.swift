//
//  UsageReasonText.swift
//  HydroBar
//
//  Les textes de « Qu'est-ce qui vous amène ? » : libellés des raisons,
//  phrases de rappel, titre et boutons. Core n'en porte aucun.
//

import Foundation

extension UsageReason {
    /// Le choix, dans l'accueil, la carte d'Aujourd'hui et les Réglages.
    var label: String {
        switch self {
        case .forget:
            String(localized: "I forget to drink", comment: "Usage reason: the user forgets to drink")
        case .habit:
            String(localized: "I want to build a habit", comment: "Usage reason: the user wants a drinking habit")
        case .active:
            String(localized: "I exercise or it's hot", comment: "Usage reason: sport or hot weather")
        case .medical:
            String(localized: "I follow medical advice", comment: "Usage reason: the user follows a doctor's goal")
        case .track:
            String(localized: "I just want to see what I drink", comment: "Usage reason: tracking only")
        }
    }

    /// Phrase de rappel (feuille Série, médaillon) ; aucune pour « juste voir ».
    var recall: String? {
        switch self {
        case .forget:
            String(localized: "You wanted to stop forgetting to drink.",
                   comment: "Usage reason reminder line (Streak sheet, milestone)")
        case .habit:
            String(localized: "You wanted to make it a habit.",
                   comment: "Usage reason reminder line (Streak sheet, milestone)")
        case .active:
            String(localized: "You wanted to drink well on sports or hot days.",
                   comment: "Usage reason reminder line (Streak sheet, milestone)")
        case .medical:
            String(localized: "You're following your doctor's goal.",
                   comment: "Usage reason reminder line (Streak sheet, milestone)")
        case .track:
            nil
        }
    }
}

enum UsageReasonText {
    static var question: String {
        String(localized: "What brings you here?",
               comment: "Usage reason question: onboarding step title and Today card title")
    }

    static var onboardingSubtitle: String {
        String(localized: "Your answer sets up the next steps. You can change it in Settings.",
               comment: "Onboarding: subtitle of the usage reason step")
    }

    /// Sous la question, sur la plaque d'Aujourd'hui (spec Accueil « Et aussi » § 7 a).
    static var plateMessage: String {
        String(localized: "One tap is enough. You can change it later in Settings.",
               comment: "Today plate: under “What brings you here?”, above the five reasons")
    }

    static var skip: String {
        String(localized: "Skip", comment: "Onboarding navigation: skip the usage reason question")
    }

    static var recommended: String {
        String(localized: "Recommended for you",
               comment: "Onboarding: shown next to the reminders toggle when the usage reason suggests reminders")
    }

    static var doctorNote: String {
        String(localized: "Use the goal your doctor gave you.",
               comment: "Onboarding: replaces the weight-based goal suggestion when the usage reason is medical advice")
    }

    /// Sous la suggestion de l'étape Objectif, pour `active` seulement.
    /// `amount` est le supplément déjà formaté dans l'unité de la personne.
    static func activeExtraNote(amount: String) -> String {
        String(format: String(localized: "Includes %@ more for exercise or heat.",
                              comment: "Onboarding: shown under the goal suggestion when the usage reason is sport or heat; %@ is an amount"),
               amount)
    }

    static var settingsLabel: String {
        String(localized: "Why HydroBar", comment: "Settings picker: the usage reason")
    }

    static var notSpecified: String {
        String(localized: "Not specified", comment: "Settings picker: no usage reason")
    }

    /// Sous le sélecteur, quand un autre appareil a coupé les propositions.
    /// Sans dire pourquoi.
    static var suggestionsOffNote: String {
        String(localized: "Suggestions for a higher goal are off. Choosing another answer turns them back on.",
               comment: "Settings, under the “Why HydroBar” picker, when goal suggestions were turned off from another device; never say why")
    }

    /// Clé existante (« Plus tard »), même sens.
    static var later: String {
        String(localized: "Later", comment: "Apply the new language at next launch")
    }
}

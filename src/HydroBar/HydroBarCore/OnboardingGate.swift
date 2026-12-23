//
//  OnboardingGate.swift
//  HydroBarCore
//
//  Quand montrer l'accueil, sur Mac comme sur iPhone.
//

import Foundation

enum OnboardingGate {
    /// Clé des préférences, partagée avec la 2.0 : ne pas la renommer.
    static let completedKey = "hasCompletedOnboarding"
    /// L'accueil s'est ouvert sur cet appareil et n'est pas fini. iPhone seul :
    /// le Mac laisse fermer sa fenêtre et s'utilise sans elle. Jamais synchronisé.
    static let startedKey = "onboardingStarted"

    /// Au premier lancement seulement. Un utilisateur qui a déjà des prises,
    /// un objectif ou des presets enregistrés a réglé son app : on ne lui
    /// impose pas l'accueil. `interrupted` : l'accueil s'est ouvert ici sans
    /// finir ; un objectif enregistré depuis (Siri, une version qui l'écrivait
    /// à son étape) ne le remplace pas, seules les prises disent que l'app sert.
    static func isNeeded(completed: Bool, interrupted: Bool = false, hasEvents: Bool,
                         hasStoredGoal: Bool, hasStoredPresets: Bool) -> Bool {
        !completed && !hasEvents && (interrupted || (!hasStoredGoal && !hasStoredPresets))
    }

    /// La même règle, lue dans les préférences.
    static func isNeeded(in defaults: UserDefaults, hasEvents: Bool) -> Bool {
        isNeeded(completed: defaults.bool(forKey: completedKey),
                 interrupted: defaults.bool(forKey: startedKey),
                 hasEvents: hasEvents,
                 hasStoredGoal: defaults.object(forKey: "targetMl") != nil,
                 hasStoredPresets: QuickPresetStorage.hasStored(in: defaults))
    }

    /// L'accueil s'ouvre : fermé avant « Terminé », il reviendra.
    static func noteStarted(in defaults: UserDefaults) {
        defaults.set(true, forKey: startedKey)
    }

    static func noteFinished(in defaults: UserDefaults) {
        defaults.set(true, forKey: completedKey)
        forgetStart(in: defaults)
    }

    /// L'app est réglée autrement (une prise, des réglages reçus d'iCloud) :
    /// l'accueil commencé ne reviendra pas, même si le journal se vide.
    static func forgetStart(in defaults: UserDefaults) {
        defaults.removeObject(forKey: startedKey)
    }
}

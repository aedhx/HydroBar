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

    /// Au premier lancement seulement. Un utilisateur qui a déjà des prises,
    /// un objectif ou des presets enregistrés a réglé son app : on ne lui
    /// impose pas l'accueil.
    static func isNeeded(completed: Bool, hasEvents: Bool, hasStoredGoal: Bool, hasStoredPresets: Bool) -> Bool {
        !completed && !hasEvents && !hasStoredGoal && !hasStoredPresets
    }
}

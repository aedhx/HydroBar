//
//  UsageReason.swift
//  HydroBar
//
//  « Qu'est-ce qui vous amène ? » (spec onboarding-pourquoi). La raison
//  préremplit l'accueil (suggestion d'objectif, mention des rappels, série
//  masquée pour « juste voir »), puis sert de phrase de rappel. Les textes
//  vivent dans HydroBarUI (UsageReasonText.swift). Pur.
//
//  Le supplément de 500 ml (`active`) est une valeur de départ, à faire
//  valider par un clinicien avec les seuils d'IntakeSafety.
//

import Foundation

enum UsageReason: String, CaseIterable, Codable {
    // Valeurs brutes stockées dans les préférences : ne pas les renommer.
    case forget, habit, active, medical, track

    /// L'étape Rappels affiche « Recommandé pour vous ». Rien n'est activé
    /// à la place de la personne.
    var suggestsReminders: Bool {
        self == .forget || self == .habit
    }

    /// La série est masquée à la fin de l'accueil, jamais au simple choix.
    var hidesStreak: Bool {
        self == .track
    }

    /// Avis médical : aucun calcul, l'objectif vient du médecin.
    var offersWeightSuggestion: Bool {
        self != .medical
    }

    /// Ajouté à la suggestion d'après le poids, avant l'arrondi.
    var goalSuggestionExtraMl: Double {
        self == .active ? 500 : 0
    }

    /// La suggestion de l'étape Objectif : poids × 30 ml, plus le
    /// supplément, arrondie et bornée comme `GoalSuggestion.goalMl`. `nil`
    /// pour `medical` ou pour un poids invraisemblable.
    func goalSuggestion(forWeightKg weight: Double) -> Double? {
        guard offersWeightSuggestion else { return nil }
        return GoalSuggestion.goalMl(forWeightKg: weight, extraMl: goalSuggestionExtraMl)
    }
}

/// La carte d'Aujourd'hui (iPhone) : une seule fois, pour qui a passé
/// l'accueil sans répondre. « Passer » et « Plus tard » comptent comme posée.
enum UsageReasonCard {
    static func isNeeded(onboardingCompleted: Bool, reason: UsageReason?, asked: Bool) -> Bool {
        onboardingCompleted && reason == nil && !asked
    }
}

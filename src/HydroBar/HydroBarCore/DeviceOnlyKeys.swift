//
//  DeviceOnlyKeys.swift
//  HydroBar
//
//  Les clés UserDefaults qui restent sur l'appareil : le sous-projet Santé,
//  l'avis médical, et les rappels coupés ici seulement.
//  Rien de ce qui vient de Santé ou de la météo ne part dans iCloud (règle
//  App Store 5.1.3) : un test vérifie qu'aucune n'est synchronisée.
//

import Foundation

enum DeviceOnlyKeys {
    /// « Écrire l'eau dans Santé ».
    static let healthWriteEnabled = "healthWriteEnabled"
    /// Seules les prises datées après l'activation sont écrites.
    static let healthActivatedAt = "healthActivatedAt"
    /// Registre UUID → version des échantillons écrits.
    static let healthWritten = "healthWritten"
    /// Ancre de la requête des entraînements.
    static let workoutAnchor = "healthWorkoutAnchor"
    /// Séances déjà notifiées (« Après le sport »).
    static let workoutSeenIDs = "workoutSeenIDs"
    static let adaptiveSport = "adaptiveSport"
    static let adaptiveHeat = "adaptiveHeat"
    static let heatCache = HeatCache.key
    static let goalBonusDecisions = GoalBonusDecisions.key
    /// « Après le sport » : iPhone seulement.
    static let programWorkout = "programWorkout"
    /// « Afficher une suggestion de défi sur Aujourd'hui ».
    static let challengeSuggestion = "challengeSuggestionShown"
    /// Les rappels sonnent sur cet appareil. Absente : oui.
    static let remindersOnThisDevice = "remindersOnThisDevice"

    /// « Je suis un avis médical », choisi ici (`UsageReasonStore`).
    static let usageReasonMedical = "usageReasonMedical"

    static let all: Set<String> = [
        healthWriteEnabled, healthActivatedAt, healthWritten, workoutAnchor, workoutSeenIDs,
        adaptiveSport, adaptiveHeat, heatCache, goalBonusDecisions, programWorkout, challengeSuggestion,
        remindersOnThisDevice, usageReasonMedical,
    ]
}

//
//  UsageReasonGate.swift
//  HydroBar
//
//  Raison d'utilisation « médical » (`UsageReason.medical`), et ce qu'en sait
//  l'autre appareil : plus d'objectif plus haut, sans raison. Lu de façon
//  défensive : une clé peut manquer ou avoir un autre type.
//

import Foundation

enum UsageReasonGate {
    static let key = UsageReasonStore.reasonKey
    static let medical = UsageReason.medical.rawValue

    /// Choisi sur cet appareil, et toujours valable : la réponse tient tant que
    /// le drapeau synchronisé reste vrai. Une raison reçue seule ne l'efface
    /// pas ; une réponse plus récente de la personne, ailleurs, le remet à faux.
    static func isMedical(defaults: UserDefaults) -> Bool {
        // Sous la clé partagée : une version antérieure (`HealthAnswers`).
        (defaults.object(forKey: key) as? String) == medical
            || (defaults.bool(forKey: DeviceOnlyKeys.usageReasonMedical) && defaults.bool(forKey: UsageReasonStore.suggestionsOffKey))
    }

    /// L'étape Objectif de l'accueil. Sans réponse ici, celle d'un autre
    /// appareil, reçue entre-temps, tient.
    static func offersWeightSuggestion(for reason: UsageReason?, defaults: UserDefaults) -> Bool {
        reason?.offersWeightSuggestion ?? !suggestionsAreOff(defaults: defaults)
    }

    /// Aucun objectif plus haut à proposer, ici ou d'après un autre appareil.
    static func suggestionsAreOff(defaults: UserDefaults) -> Bool {
        isMedical(defaults: defaults) || defaults.bool(forKey: UsageReasonStore.suggestionsOffKey)
    }
}

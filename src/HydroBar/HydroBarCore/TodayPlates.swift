//
//  TodayPlates.swift
//  HydroBarCore
//
//  Une seule plaque ponctuelle à la fois sur Aujourd'hui (spec Boissons
//  sous l'anneau § 4). Les autres attendent leur tour sans se perdre :
//  chacune reste candidate tant que sa source la propose. La plaque
//  « Annuler » n'en fait pas partie : elle a son propre emplacement
//  au-dessus des touches et ne dure que quelques secondes. Pur.
//
//  Notes de fusion : le rappel du « pourquoi » (`UsageReasonPrompt`, branche
//  ios-onboarding-why) entre ici entre `goalBonus` et `presetSuggestion` ;
//  une demande d'autorisation des notifications, si elle apparaît, juste
//  après `goalBonus`.
//

import Foundation

/// Les plaques ponctuelles de la vitre, de la plus prioritaire à la moins
/// prioritaire : l'ordre des cas est la priorité.
enum TodayPlate: String, CaseIterable {
    /// Chaleur ou sport, « Ajouter » : liée à l'heure (elle s'éteint deux
    /// heures avant la fin des heures actives), elle passe d'abord.
    case goalBonus
    /// « Vous ajoutez souvent 33 cl : en faire un preset ? » : sans échéance.
    case presetSuggestion
}

enum TodayPlates {
    /// La plaque à montrer parmi les candidates. Celle déjà à l'écran
    /// (`current`) garde sa place tant qu'elle est candidate : rien ne saute
    /// sous le doigt. Sinon, la plus prioritaire ; `nil` s'il n'y en a pas.
    /// L'écran passe `current: nil` à chaque retour (premier plan, feuille
    /// refermée) : la priorité reprend, un bonus ne reste jamais bloqué
    /// derrière une suggestion ignorée.
    static func shown(current: TodayPlate?, candidates: Set<TodayPlate>) -> TodayPlate? {
        if let current, candidates.contains(current) { return current }
        return TodayPlate.allCases.first { candidates.contains($0) }
    }
}

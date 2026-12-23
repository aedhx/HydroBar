//
//  TodayPlates.swift
//  HydroBarCore
//
//  Une seule plaque ponctuelle à la fois sur Aujourd'hui (spec Boissons
//  sous l'anneau § 4). Les autres attendent leur tour sans se perdre :
//  chacune reste candidate tant que sa source la propose. La plaque
//  « Annuler » n'en fait pas partie : elle a son propre emplacement
//  au-dessus des touches et ne dure que quelques secondes. La note de
//  sécurité non plus, mais tant qu'elle est à l'écran, plaques et astuces
//  attendent (spec Cartes en feutrine § 2.5). Pur.
//
//  Après la fusion : le rappel du « pourquoi » (`UsageReasonPrompt`) passe
//  entre `goalBonus` et `presetSuggestion`, la mention Soutien
//  (`SupportNudgeCard`) en dernier. Une demande d'autorisation des
//  notifications, si elle apparaît, irait juste après `goalBonus`.
//  `keepBottomVisible` réagit à `addUndo.event`, et s'abstient tant que la
//  note de sécurité est en haut du défilement (`showsNoteInScroll`). Chaque
//  cas ajouté met à jour le test d'ordre.
//

import Foundation

/// Les plaques ponctuelles de la vitre, de la plus prioritaire à la moins
/// prioritaire : l'ordre des cas est la priorité.
enum TodayPlate: String, CaseIterable {
    /// Chaleur ou sport, « Ajouter » : liée à l'heure (elle s'éteint deux
    /// heures avant la fin des heures actives), elle passe d'abord.
    case goalBonus
    /// Le conseil du coach, ou « En faire une habitude ? » (`CoachPlateState`) :
    /// lié à l'heure lui aussi.
    case coach
    /// La carte « Qu'est-ce qui vous amène ? » (raison d'usage) : une seule
    /// fois, sans échéance.
    case usageReason
    /// « Vous ajoutez souvent 33 cl : en faire un preset ? » : sans échéance.
    case presetSuggestion
    /// La mention unique du pack Soutien : la moins pressée, en dernier.
    case supportNudge
}

enum TodayPlates {
    /// La plaque à montrer parmi les candidates. Celle déjà à l'écran
    /// (`current`) garde sa place tant qu'elle est candidate : rien ne saute
    /// sous le doigt. Sinon, la plus prioritaire ; `nil` s'il n'y en a pas.
    /// L'écran passe `current: nil` à chaque retour (premier plan, feuille
    /// refermée) : la priorité reprend, un bonus ne reste jamais bloqué
    /// derrière une suggestion ignorée. `awaitingFresh` : la fenêtre qui suit
    /// un retour est ouverte (la proposition de bonus arrive de HealthKit ou
    /// de la météo après coup) ; la priorité s'applique à chaque changement,
    /// jusqu'à la première interaction ou quelques secondes. `safetyNoteShown` :
    /// « Doucement » ou « Objectif largement dépassé » est à l'écran, rien d'autre
    /// ne se montre ; la priorité reprend quand la note est fermée.
    static func shown(current: TodayPlate?, candidates: Set<TodayPlate>, awaitingFresh: Bool = false,
                      safetyNoteShown: Bool = false) -> TodayPlate? {
        guard !safetyNoteShown else { return nil }
        if !awaitingFresh, let current, candidates.contains(current) { return current }
        return TodayPlate.allCases.first { candidates.contains($0) }
    }

    /// Une plaque ou la note de sécurité est à l'écran : les astuces attendent.
    static func holdsTips(shown: TodayPlate?, safetyNoteShown: Bool) -> Bool {
        shown != nil || safetyNoteShown
    }
}

/// La fenêtre qui suit un retour sur Aujourd'hui : elle reste ouverte jusqu'à
/// la fin de l'actualisation du bonus lancée par ce retour (HealthKit, séances
/// et météo peuvent prendre plus que quelques secondes), plus un court délai.
/// Une actualisation déjà en cours à l'ouverture ne compte pas : on attend
/// qu'une nouvelle démarre. Un plafond et la première interaction la ferment
/// aussi (côté écran).
struct TodayPlateWindow: Equatable {
    /// Plafond de sécurité : la fenêtre ne reste jamais ouverte au-delà.
    static let cap: TimeInterval = 10
    /// Délai après la fin de l'actualisation, le temps que la plaque arrive.
    static let grace: TimeInterval = 0.5

    private(set) var sawRefreshStart = false

    /// Note l'état de l'actualisation ; vrai si la fenêtre doit se fermer
    /// (après le délai) : l'actualisation de ce retour vient de finir.
    mutating func refreshChanged(isRefreshing: Bool) -> Bool {
        if isRefreshing {
            sawRefreshStart = true
            return false
        }
        return sawRefreshStart
    }
}

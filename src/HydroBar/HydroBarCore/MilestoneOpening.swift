//
//  MilestoneOpening.swift
//  HydroBarCore
//
//  Quand ouvrir la carte d'un jalon sur Aujourd'hui (spec Cartes en feutrine
//  § 1.6) : jamais derrière ce qui cache l'écran, jamais à la place d'une
//  carte déjà là, jamais série masquée. Pur.
//

import Foundation

/// Ce qui cache l'écran Aujourd'hui. Toute feuille qu'il ouvre a son cas ici.
enum TodayCover: CaseIterable {
    /// L'accueil, le choix des défis qui le suit, ou l'autre page du pager.
    case outside
    case settings, log, streak, glass, keyEditor
    /// Le détail du défi, ou le choix des défis (pastille et astuce).
    case challenge
    /// L'éditeur du déclic (« En faire une habitude ? »).
    case habitCue
    /// « Demander ».
    case assistant
}

/// Tout ce dont dépend l'ouverture. La valeur entière identifie la tâche de
/// `MilestonePresenter` : un seul changement, dont la fermeture de la carte
/// précédente, suffit à reposer la question.
struct MilestoneOpening: Equatable {
    enum Step: Equatable {
        case wait, open(Milestone)
        /// Plus rien à célébrer (fêté sur un autre appareil) ou série éteinte :
        /// la carte s'en va.
        case clear
    }

    /// Le jalon en attente (`MilestoneTracker.pending`).
    let pending: Milestone?
    /// La carte déjà à l'écran.
    let presented: Milestone?
    let covers: Set<TodayCover>
    let showStreak: Bool

    var step: Step {
        if presented != nil { return pending == nil || !showStreak ? .clear : .wait }
        guard let pending, covers.isEmpty, showStreak else { return .wait }
        return .open(pending)
    }
}

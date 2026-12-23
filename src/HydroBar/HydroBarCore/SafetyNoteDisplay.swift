//
//  SafetyNoteDisplay.swift
//  HydroBarCore
//
//  Quand la note de sécurité se montre sur Aujourd'hui, fait remonter la
//  vitre et se fait lire par VoiceOver (spec Cartes en feutrine § 2.5).
//  Pendant « Maintenir pour ajouter », l'objectif peut être dépassé en plein
//  appui : une note nouvelle attend le relâchement, rien ne bouge sous le
//  doigt. Sous une feuille, elle prend sa place mais attend la fin du retour
//  pour être lue. Pur : l'écran décrit la scène et applique la réponse.
//

import Foundation

struct SafetyNoteDisplay: Equatable {
    /// Ce dont dépend l'affichage.
    struct Scene: Equatable {
        /// La note du moment (`HydrationManager.safetyNote`).
        var note: SafetyNote?
        /// Taille d'accessibilité : la note est en haut de la partie qui défile.
        var isInScroll = false
        /// « Maintenir pour ajouter » est en cours.
        var isHolding = false
        /// Une feuille ou une autre page couvre l'écran.
        var isHidden = false
        /// Elle vient de partir : elle descend encore, et VoiceOver parlerait
        /// par-dessus son propre retour à l'écran.
        var isReturning = false
        /// Un ajout vient d'être fait ici (la plaque « Annuler » est là).
        var addedHere = false
    }

    /// Ce que l'écran doit faire, une seule fois.
    struct Effects: Equatable {
        var scrollsToTop = false
        var announces: SafetyNote?
    }

    /// La note à l'écran.
    private(set) var shown: SafetyNote?
    private var isUnread = false
    /// Le dernier emplacement appliqué ; `nil` avant le premier calcul.
    private var wasInScroll: Bool?

    /// `note` : celle du lancement, là dès le premier rendu et jamais annoncée.
    init(note: SafetyNote?) {
        shown = note
    }

    mutating func update(_ scene: Scene) -> Effects {
        guard let note = scene.note else {
            shown = nil
            isUnread = false
            return Effects()
        }
        // La note déjà montrée reste telle quelle ; tout le reste attend.
        guard !scene.isHolding else { return Effects() }

        let isNew = note != shown
        let movedIntoScroll = scene.isInScroll && wasInScroll == false
        shown = note
        wasInScroll = scene.isInScroll
        if isNew { isUnread = true }

        var effects = Effects()
        // Une note nouvelle ne fait remonter la vitre qu'après un ajout fait
        // ici, jamais pour une prise venue du Mac ou l'heure qui passe. Une
        // taille de texte qui la déplace en haut la remontre aussi.
        effects.scrollsToTop = isNew ? scene.isInScroll && scene.addedHere : movedIntoScroll
        if isUnread, !scene.isHidden, !scene.isReturning {
            isUnread = false
            effects.announces = note
        }
        return effects
    }
}

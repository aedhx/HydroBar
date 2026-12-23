//
//  TodayView+SafetyNote.swift
//  HydroBariOS
//
//  La note de sécurité sur Aujourd'hui : son emplacement, et l'application de
//  la règle qui décide quand la montrer, remonter la vitre et l'annoncer
//  (`SafetyNoteDisplay`, Core).
//

import SwiftUI

extension TodayView {
    /// Au-dessus des touches. Elle fait attendre plaques ponctuelles et
    /// astuces ; la plaque « Annuler » garde sa place, au plus près du pouce.
    /// Aux tailles d'accessibilité, elle passe en haut de la partie qui
    /// défile (`showsNoteInScroll`).
    @ViewBuilder
    var safetyNotePlate: some View {
        if let note = safetyDisplay.shown {
            SafetyPlate(note: note) { manager.dismissSafetyNote() }
                .transition(.opacity)
        }
    }

    /// Aux tailles d'accessibilité, la note prendrait presque tout l'écran
    /// au-dessus des touches : elle défile avec le reste, avant l'anneau.
    var showsNoteInScroll: Bool {
        dynamicTypeSize.isAccessibilitySize && safetyDisplay.shown != nil
    }

    var safetyScene: SafetyNoteDisplay.Scene {
        SafetyNoteDisplay.Scene(note: manager.safetyNote, isInScroll: dynamicTypeSize.isAccessibilitySize,
                                isHolding: isHolding, isHidden: isHidden, isReturning: awaitsSafetyReturn,
                                addedHere: addUndo.event != nil)
    }

    /// L'écran se couvre ou se découvre. Au retour, l'annonce attend que la
    /// feuille soit partie ; la fin de l'attente change `safetyScene`, et la
    /// règle repasse : une note partie ou déjà lue entre-temps se tait.
    func safetyCoverChanged() {
        safetyReturnTask?.cancel()
        // Posé dès que l'écran se couvre : au retour, la règle passe avant ceci.
        awaitsSafetyReturn = true
        guard !isHidden else { return }
        safetyReturnTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            awaitsSafetyReturn = false
        }
    }

    /// Applique la règle : la note se montre ou s'en va avec les plaques, la
    /// vitre remonte, VoiceOver lit la note après « Ajouté ».
    func updateSafetyNote() {
        var display = safetyDisplay
        let effects = display.update(safetyScene)
        let changed = display.shown != safetyDisplay.shown
        withAnimation(reduceMotion || !changed ? nil : Self.plateCurve) { safetyDisplay = display }
        if changed { updateShownPlate() }
        if effects.scrollsToTop {
            withAnimation(reduceMotion ? nil : Self.plateCurve) { paneScroll.scrollTo(edge: .top) }
        }
        if let note = effects.announces {
            var announcement = AttributedString("\(note.title). \(note.message)")
            // Basse : elle attend la fin de « Ajouté » au lieu de le couper.
            announcement.accessibilitySpeechAnnouncementPriority = .low
            AccessibilityNotification.Announcement(announcement).post()
        }
    }
}

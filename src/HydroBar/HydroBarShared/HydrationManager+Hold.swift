//
//  HydrationManager+Hold.swift
//  HydroBar
//
//  Appui long « Hold to Add » : pendant l'appui seul l'affichage suit, et le
//  geste entier devient une seule prise à la fin. L'état de l'appui (propriétés
//  stockées) reste dans la classe.
//

import Foundation

extension HydrationManager {
    /// `drink` : la boisson du geste ; l'anneau suit sa part comptée pendant
    /// l'appui. L'eau par défaut (Mac). Une session restée ouverte est notée
    /// d'abord.
    /// - Returns: `false` si le journal refuse les écritures : rien ne doit
    ///   alors sembler couler.
    @discardableResult
    func beginHoldSession(drink: DrinkKind = DrinkCatalog.water) -> Bool {
        if holdSessionTotal != nil { endHoldSession() }
        guard (try? requireWritableJournal()) != nil else { return false }
        holdDrink = drink
        holdSessionTotal = 0
        holdTotalMl = 0
        return true
    }

    /// Pendant l'appui, rien n'est écrit dans le journal : seul l'affichage
    /// suit. Le geste entier devient une seule prise à la fin.
    func addHeldWater(_ ml: Double) {
        guard let total = holdSessionTotal else { return }
        let poured = HoldToAdd.poured(from: total, adding: ml)
        guard poured > total else { return }
        holdSessionTotal = poured
        holdTotalMl = poured
        // Seul l'anneau suit ; `endHoldSession` recalcule tout.
        currentMl += (poured - total) * holdDrink.factor
    }

    /// Clôt l'appui : une seule prise dans le journal, une seule entrée
    /// d'annulation, une seule reprogrammation des notifications.
    /// - Returns: la prise ajoutée, `nil` si l'appui n'a rien ajouté.
    @discardableResult
    func endHoldSession() -> IntakeEvent? {
        guard let total = holdSessionTotal else { return nil }
        holdSessionTotal = nil
        holdTotalMl = 0
        let event = total > 0 ? addDrink(amount: total, drink: holdDrink) : nil
        // Rien de noté : l'anneau revient au total du journal.
        if event == nil { refreshDerivedState() }
        holdDrink = DrinkCatalog.water
        flushPendingWrites()
        return event
    }
}

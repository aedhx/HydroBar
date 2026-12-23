//
//  HydrationManager+Actions.swift
//  HydroBar
//
//  Ce qui modifie le journal : ajouter, retirer, importer, annuler, remettre la
//  journée à zéro ; et la date de la dernière prise.
//

import Combine
import Foundation

extension HydrationManager {
    // MARK: - Public Methods
    
    /// Ajoute de l'eau, en ml. `bottle` : numéro de la gourde du jour, en mode gourde.
    @discardableResult
    func addWater(amount: Double, bottle: Int? = nil) -> IntakeEvent? {
        addDrink(amount: amount, drink: DrinkCatalog.water, bottle: bottle)
    }

    /// Ajoute une prise de `drink`, en ml de volume bu.
    /// - Returns: la prise ajoutée (l'écran Aujourd'hui propose de l'annuler).
    @discardableResult
    func addDrink(amount: Double, drink: DrinkKind, bottle: Int? = nil) -> IntakeEvent? {
        // Un verre bu après minuit appartient à la nouvelle journée.
        rollOverIfNewDay()
        // Total du journal, sans l'appui « Hold to Add » en cours que
        // `currentMl` inclut (AUDIT § R3-15).
        let previousTotal = journal.todayTotal
        guard let event = journal.add(amountMl: amount, bottle: bottle, drink: drink, goalMl: targetMl) else { return nil }
        publishJournal()

        updateLastWaterAddedDate()
        showReminderBadge = false
        clearDeliveredReminders()
        // Replanifier les rappels à partir de cette prise.
        scheduleNotifications()
        celebrateIfGoalJustReached(previousTotal: previousTotal)
        syncToAppGroup()
        intakeAdded.send(amount)
        return event
    }

    /// Ajoute une prise oubliée, à une date passée (« j'ai oublié de noter
    /// hier »). Annulable. Une journée passée n'était jusqu'ici plus modifiable.
    /// - Returns: la prise ajoutée, comme `addDrink`.
    @discardableResult
    func addPastDrink(amount: Double, at date: Date, drink: DrinkKind = DrinkCatalog.water) -> IntakeEvent? {
        rollOverIfNewDay()
        guard let event = journal.addPast(amountMl: amount, at: date, drink: drink,
                                          goalMl: clampedGoal(plannedGoal(on: date))) else { return nil }
        publishJournal()
        if let last = getLastWaterAddedDate(), date > last {
            lastWaterAddedDateString = DateFormat.iso8601.string(from: date)
        }
        scheduleNotifications()
        syncToAppGroup()
        return event
    }

    /// Supprime une prise du jour (journal du jour, F17). Annulable.
    func removeEvent(id: UUID) {
        rollOverIfNewDay()
        guard journal.remove(id: id) != nil else { return }
        publishJournal()
        scheduleNotifications()
        syncToAppGroup()
    }
    
    /// Fusionne une sauvegarde importée (F4). Seules les prises absentes sont
    /// ajoutées : importer deux fois la même sauvegarde ne change rien.
    /// - Returns: le nombre de prises ajoutées.
    @discardableResult
    func importBackup(_ backup: IntakeLog) -> Int {
        let added = journal.importBackup(backup)
        publishJournal()
        // Les rappels portent les chiffres du journal, le bilan en dépend.
        scheduleNotifications()
        syncToAppGroup()
        return added
    }

    /// Met à jour la date de dernière consommation d'eau
    func updateLastWaterAddedDate() {
        lastWaterAddedDateString = DateFormat.iso8601.string(from: Date())
    }
    
    /// Récupère la date de dernière consommation d'eau
    func getLastWaterAddedDate() -> Date? {
        guard !lastWaterAddedDateString.isEmpty,
              let date = DateFormat.iso8601.date(from: lastWaterAddedDateString) else {
            return nil
        }
        return date
    }
    
    /// Annule la dernière action : un ajout, une suppression ou un reset.
    /// - Returns: true si une action a été annulée, false si la pile est vide
    @discardableResult
    func undo() -> Bool {
        // Pas d'annulation par-dessus minuit : la bascule vide la pile.
        rollOverIfNewDay()
        guard journal.undo() else { return false }
        publishJournal()
        scheduleNotifications()
        syncToAppGroup()
        return true
    }

    /// Vérifie si une action peut être annulée
    var canUndo: Bool {
        journal.canUndo
    }

    /// Remet la journée à zéro en retirant ses prises. Annulable : l'annulation
    /// les remet toutes.
    func resetDay() {
        rollOverIfNewDay()
        journal.resetToday()
        publishJournal()
        scheduleNotifications()
        syncToAppGroup()
    }
}

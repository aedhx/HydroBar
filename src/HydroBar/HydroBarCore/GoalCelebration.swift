//
//  GoalCelebration.swift
//  HydroBarCore
//
//  Quand célébrer l'objectif atteint.
//

import Foundation

enum GoalCelebration {
    /// Vrai si la prise qui vient d'être enregistrée fait passer la barre.
    /// Les deux totaux sont ceux du journal, avant et après la prise : jamais
    /// le total affiché, qui inclut un appui « Hold to Add » en cours et
    /// rendait la célébration impossible pour un ajout par appui (AUDIT § R3-15).
    static func justReached(previousTotalMl: Double, newTotalMl: Double, goalMl: Double) -> Bool {
        goalMl > 0 && !GoalReach.isReached(amountMl: previousTotalMl, goalMl: goalMl)
            && GoalReach.isReached(amountMl: newTotalMl, goalMl: goalMl)
    }
}

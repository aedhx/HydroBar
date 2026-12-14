//
//  SanteRefresh.swift
//  HydroBariOS
//
//  Un seul point d'entrée pour Santé (la météo, le bonus et les
//  entraînements) : au lancement, au retour au premier plan et
//  à l'actualisation en arrière-plan. Deux appels rapprochés n'en font qu'un.
//

import Foundation

@MainActor
enum SanteRefresh {
    private static var isRunning = false

    static func run() async {
        guard !isRunning else { return }
        isRunning = true
        defer { isRunning = false }
        HealthWriter.shared.startObserving()
        await HealthWriter.shared.reconcile()
        WorkoutObserver.shared.updateObservation()
        await GoalBonusCenter.shared.refresh()
    }
}

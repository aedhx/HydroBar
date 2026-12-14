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
        // Une semaine finie entre dans l'historique au lancement, au retour
        // au premier plan et en arrière-plan (jamais pendant un rendu).
        HydrationManager.shared.recordFinishedChallenge()
        HealthWriter.shared.startObserving()
        await HealthWriter.shared.reconcile()
        WorkoutObserver.shared.updateObservation()
        await GoalBonusCenter.shared.refresh()
    }
}

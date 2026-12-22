//
//  HydrationManager+Debug.swift
//  HydroBar
//
//  Outils du mode debug : fausses données d'historique (jamais compilées dans
//  une version publiée) et notification de test.
//

import Foundation
import os
import UserNotifications

extension HydrationManager {
    // MARK: - Debug Functions

    #if DEBUG
    /// Génère de fausses données d'historique pour les tests. Remplace tout
    /// l'historique passé : jamais compilé dans une version publiée.
    func generateFakeHistoryData() {
        guard isJournalAvailable else { return }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var fake = IntakeLog(events: log.events(on: today, calendar: calendar))

        for offset in 1...29 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            fake.setGoal(targetMl, on: day, calendar: calendar, setAt: DayGoal.unknownDate)
            // Un jour sur dix vide ; sinon 3 à 8 prises, de 50 à 150 % de l'objectif.
            guard Int.random(in: 1...10) != 1 else { continue }
            let count = Int.random(in: 3...8)
            let dayTotal = targetMl * Double.random(in: 0.5...1.5)
            for index in 0..<count {
                let hour = 8 + index * 14 / count
                guard let date = calendar.date(byAdding: .hour, value: hour, to: day) else { continue }
                fake.add(IntakeEvent(date: date, amountMl: (dayTotal / Double(count)).rounded()))
            }
        }
        journal.replaceLog(fake, persist: true)
        publishJournal()
        syncToAppGroup()
    }
    #endif

    /// Teste l'envoi d'une notification immédiatement
    func testNotification() {
        let center = UNUserNotificationCenter.current()
        
        // Créer le contenu de la notification de test
        let content = UNMutableNotificationContent()
        content.title = "HydroBar"
        content.body = String(localized: "Test notification - Time to hydrate!", comment: "Test notification body")
        content.sound = .default
        content.categoryIdentifier = "HYDRATION_REMINDER"
        content.userInfo = ["presetIndex": 0, "isTest": true]
        
        // Créer une requête pour une notification immédiate (dans 1 seconde)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: "TEST_NOTIFICATION_\(UUID().uuidString)", content: content, trigger: trigger)
        
        // Envoyer la notification
        center.add(request) { error in
            if let error = error {
                Self.logger.error("Échec de la notification de test: \(error.localizedDescription, privacy: .public)")
            } else {
                Self.logger.debug("Notification de test envoyée")
            }
        }
    }
}

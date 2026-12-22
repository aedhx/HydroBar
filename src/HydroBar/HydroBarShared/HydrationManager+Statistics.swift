//
//  HydrationManager+Statistics.swift
//  HydroBar
//
//  Chiffres dérivés du journal, en lecture seule : totaux, moyennes, allure de
//  la journée et séries de jours pour les graphiques. Et les conversions entre
//  ml et unité affichée.
//

import Foundation

extension HydrationManager {
    // MARK: - Computed Properties for Statistics
    
    var todayForStats: HydrationStats.Today {
        HydrationStats.Today(date: Date(), amountMl: currentMl, targetMl: targetMl)
    }

    /// Somme des 7 derniers jours, aujourd'hui inclus.
    var weeklyTotal: Double {
        HydrationStats.total(lastDays: 7, history: historyEntries, today: todayForStats)
    }

    /// Moyenne quotidienne sur 7 jours : un jour sans consommation compte pour zéro.
    var dailyAverage: Double {
        weeklyTotal / 7.0
    }

    /// Les 12 derniers mois, pour la vue sur l'année et le bilan du mois.
    var monthlySummaries: [HydrationStats.MonthSummary] {
        HydrationStats.monthlySummaries(history: historyEntries, today: todayForStats)
    }

    /// Jours réguliers d'affilée : la série calme (cf. `StreakEngine`).
    var currentStreak: Int {
        streakStatus.current
    }

    // MARK: - Allure

    /// Fraction de l'objectif attendue à cet instant, au prorata de la plage active.
    /// `nil` avant le début de la plage : rien n'est encore attendu.
    var expectedProgress: Double? {
        let rules = todayRules
        return HydrationPace.expectedFraction(at: displayedNow, startHour: rules.startHour, endHour: rules.endHour)
    }

    /// Phrase complète pour VoiceOver : progression, quantités et allure. Partagée
    /// par l'anneau du popover et l'icône de la barre de menu.
    var progressAccessibilitySummary: String {
        let percentage = targetMl > 0 ? ProgressPercent.whole(currentMl / targetMl) : 0
        let base = String(
            format: String(localized: "Hydration: %lld percent, %@ of %@",
                           comment: "VoiceOver description of the progress ring"),
            percentage, displayValue(for: currentMl), displayValue(for: targetMl)
        )
        guard expectedProgress != nil else { return base }
        if let deficit = paceDeficitMl {
            let behind = String(format: String(localized: "%@ behind",
                                               comment: "Pace caption when the user is behind schedule"),
                                displayValue(for: deficit))
            return "\(base). \(behind)"
        }
        return "\(base). " + String(localized: "On track", comment: "Pace caption when the user is on schedule")
    }

    /// Quantité manquante, en ml, pour être dans les temps. `nil` si à jour ou hors plage.
    var paceDeficitMl: Double? {
        HydrationPace.deficitMl(currentMl: currentMl,
                                targetMl: targetMl,
                                expectedFraction: expectedProgress)
    }

    /// Retourne un tableau complet de 30 jours avec HistoryEntry
    /// Génère des entrées avec amountMl: 0 pour les jours sans données
    func getLast30DaysData() -> [HistoryEntry] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var result: [HistoryEntry] = []
        
        // Générer les 30 derniers jours (du plus ancien au plus récent)
        for i in stride(from: 29, through: 0, by: -1) {
            guard let date = calendar.date(byAdding: .day, value: -i, to: today) else { continue }
            
            // Pour aujourd'hui, utiliser les données actuelles
            if calendar.isDate(date, inSameDayAs: today) {
                let todayEntry = HistoryEntry(date: date, amountMl: currentMl, targetMl: targetMl)
                result.append(todayEntry)
            } else if let entry = historyEntries.first(where: { calendar.isDate($0.date, inSameDayAs: date) }) {
                // Chercher l'entrée correspondante dans l'historique
                result.append(entry)
            } else {
                // Pas de données pour ce jour, créer une entrée avec amountMl: 0
                // Utiliser le targetMl actuel comme valeur par défaut
                let emptyEntry = HistoryEntry(date: date, amountMl: 0, targetMl: targetMl)
                result.append(emptyEntry)
            }
        }
        
        return result
    }
    
    /// Retourne les 7 derniers jours avec HistoryEntry (pour le graphique hebdomadaire)
    func getLast7DaysHistoryData() -> [HistoryEntry] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var result: [HistoryEntry] = []
        
        // Générer les 7 derniers jours (du plus ancien au plus récent)
        for i in stride(from: 6, through: 0, by: -1) {
            guard let date = calendar.date(byAdding: .day, value: -i, to: today) else { continue }
            
            // Pour aujourd'hui, utiliser les données actuelles
            if calendar.isDate(date, inSameDayAs: today) {
                let todayEntry = HistoryEntry(date: date, amountMl: currentMl, targetMl: targetMl)
                result.append(todayEntry)
            } else if let entry = historyEntries.first(where: { calendar.isDate($0.date, inSameDayAs: date) }) {
                // Chercher l'entrée correspondante dans l'historique
                result.append(entry)
            } else {
                // Pas de données pour ce jour, créer une entrée avec amountMl: 0
                // Utiliser le targetMl actuel comme valeur par défaut
                let emptyEntry = HistoryEntry(date: date, amountMl: 0, targetMl: targetMl)
                result.append(emptyEntry)
            }
        }
        
        return result
    }

    // MARK: - UI Helper Methods
    
    /// Quantité formatée dans l'unité choisie, selon la locale.
    /// Délègue au formateur partagé avec le widget — voir `AppUnit.format(ml:)`.
    func displayValue(for ml: Double) -> String {
        selectedUnit.format(ml: ml)
    }

    /// Convertit une valeur d'affichage (dans l'unité choisie) vers ml
    /// - Parameter display: Valeur dans l'unité actuellement sélectionnée
    /// - Returns: Valeur équivalente en millilitres
    func mlValue(from display: Double) -> Double {
        return selectedUnit.toMl(display)
    }
}

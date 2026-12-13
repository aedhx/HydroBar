//
//  HistoryEntry.swift
//  HydroBar
//
//  Une journée résumée (total et objectif), dérivée du journal pour les
//  statistiques. Sortie de HydrationManager.swift pour être partagée avec
//  l'app iPhone.
//

import Foundation

// MARK: - Formatage de dates

/// Formateur ISO 8601 partagé. `ISO8601DateFormatter()` est coûteux à instancier
/// et il était recréé à chaque appel — y compris dans le chemin chaud d'`addWater`,
/// donc 20 fois par seconde pendant « Hold to Add »
/// (cf. docs/AUDIT_TECHNIQUE.md § P2-5).
enum DateFormat {
    static let iso8601 = ISO8601DateFormatter()
}

// MARK: - HistoryEntry

struct HistoryEntry: Codable, Identifiable, Equatable {
    let id: String
    let date: Date
    let amountMl: Double
    let targetMl: Double

    init(date: Date, amountMl: Double, targetMl: Double) {
        self.id = DateFormat.iso8601.string(from: date)
        self.date = date
        self.amountMl = amountMl
        self.targetMl = targetMl
    }
}

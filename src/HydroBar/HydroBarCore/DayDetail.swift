//
//  DayDetail.swift
//  HydroBar
//
//  Le détail d'un jour du tableau de bord (sous-projet 3, spec § 3.4) : ses
//  prises, triées par heure, avec leur boisson ; ses totaux ; l'objectif de
//  l'époque. Corriger un jour passé réutilise HydrationStore (addPast,
//  remove, undo) : aucun nouveau type d'enregistrement. Pur.
//

import Foundation

struct DayDetail: Equatable {
    struct Entry: Equatable, Identifiable {
        let event: IntakeEvent
        /// Boisson résolue pour l'historique : « Boisson inconnue » plutôt
        /// que de l'eau pour un identifiant que cette version ignore.
        let drink: DrinkKind

        var id: UUID { event.id }
    }

    /// Début du jour.
    let day: Date
    /// Prises non supprimées du jour, de la plus ancienne à la plus récente.
    let entries: [Entry]
    let hydratedMl: Double
    let volumeMl: Double
    /// Objectif noté pour ce jour, sinon l'objectif par défaut.
    let goalMl: Double
    let hasRecordedGoal: Bool

    var reachedGoal: Bool { goalMl > 0 && hydratedMl >= goalMl }
    var progress: Double { goalMl > 0 ? hydratedMl / goalMl : 0 }

    static func make(log: IntakeLog, day: Date, calendar: Calendar, defaultGoalMl: Double) -> DayDetail {
        let start = calendar.startOfDay(for: day)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start
        let events = log.events
        var index = Dashboard.firstIndex(in: events, notBefore: start)
        var dayEvents: [IntakeEvent] = []
        while index < events.count, events[index].date < end {
            dayEvents.append(events[index])
            index += 1
        }
        let recorded = log.goal(on: start, calendar: calendar)
        return DayDetail(
            day: start,
            entries: dayEvents.map { event in
                Entry(event: event,
                      drink: DrinkCatalog.resolveShowingUnknown(event.drinkID, custom: log.customDrinks))
            },
            hydratedMl: dayEvents.totalHydratedMl,
            volumeMl: dayEvents.totalVolumeMl,
            goalMl: recorded ?? defaultGoalMl,
            hasRecordedGoal: recorded != nil)
    }

    // MARK: Formulaire d'ajout

    /// Heures permises pour une prise ajoutée à ce jour : de minuit à la
    /// dernière seconde du jour, sans dépasser maintenant. `nil` pour un jour
    /// à venir.
    static func allowedDates(for day: Date, now: Date, calendar: Calendar) -> ClosedRange<Date>? {
        let start = calendar.startOfDay(for: day)
        guard start <= now, let next = calendar.date(byAdding: .day, value: 1, to: start) else { return nil }
        return start...min(next.addingTimeInterval(-1), now)
    }

    /// Heure proposée : midi pour un jour passé ; pour aujourd'hui, une heure
    /// plus tôt (comme le formulaire du journal), pas avant minuit.
    static func defaultEntryDate(for day: Date, now: Date, calendar: Calendar) -> Date {
        guard let range = allowedDates(for: day, now: now, calendar: calendar) else { return now }
        if calendar.isDate(range.lowerBound, inSameDayAs: now) {
            return max(range.lowerBound, now.addingTimeInterval(-3600))
        }
        // `bySettingHour` et non « + 12 h » : un jour de changement d'heure.
        let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: range.lowerBound) ?? range.lowerBound
        return min(max(noon, range.lowerBound), range.upperBound)
    }
}

// MARK: - Boisson inconnue

extension DrinkCatalog {
    static let unknownSymbol = "questionmark.circle.fill"

    /// Une boisson qu'aucun catalogue ne connaît (créée par une version plus
    /// récente, ou une perso jamais reçue). Archivée : elle n'entre dans
    /// aucun sélecteur. Son nom est déjà traduit : `displayName` le rend tel quel.
    static func unknown(id: String) -> DrinkKind {
        DrinkKind(id: id,
                  name: String(localized: "Unknown Drink",
                               comment: "Name shown for a drink this version of HydroBar does not know"),
                  symbol: unknownSymbol, tint: DrinkPalette.waterLight, factor: 1,
                  archived: true, modifiedAt: Date(timeIntervalSince1970: 0))
    }

    /// Comme `resolve`, mais pour l'historique : un identifiant inconnu donne
    /// « Boisson inconnue » et non de l'eau.
    static func resolveShowingUnknown(_ drinkID: String?, custom: [DrinkKind]) -> DrinkKind {
        guard let drinkID else { return water }
        return builtIn(drinkID) ?? custom.first { $0.id == drinkID } ?? unknown(id: drinkID)
    }

    static func isUnknown(_ drink: DrinkKind, custom: [DrinkKind]) -> Bool {
        builtIn(drink.id) == nil && !custom.contains { $0.id == drink.id }
    }
}

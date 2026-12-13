//
//  GoalPlanning.swift
//  HydroBar
//
//  Objectif par jour de la semaine, et preset suggéré à partir des habitudes.
//  Pur : ni Date(), ni UserDefaults.
//

import Foundation

// MARK: - Objectif par jour de la semaine

/// Un objectif plus haut les jours de sport, plus bas le week-end. Les jours
/// sans surcharge prennent l'objectif par défaut.
struct WeekdayGoals: Codable, Equatable {
    /// Clé : composant `.weekday` du calendrier (1 = dimanche … 7 = samedi).
    var overrides: [Int: Double] = [:]

    func goal(on date: Date, calendar: Calendar, default fallback: Double) -> Double {
        overrides[calendar.component(.weekday, from: date)] ?? fallback
    }

    static func decode(_ raw: String) -> WeekdayGoals {
        guard let data = raw.data(using: .utf8),
              let goals = try? JSONDecoder().decode(WeekdayGoals.self, from: data)
        else { return WeekdayGoals() }
        return goals
    }

    func encoded() -> String {
        guard let data = try? JSONEncoder().encode(self) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }
}

// MARK: - Preset suggéré

enum PresetSuggestion {
    /// Une quantité doit revenir au moins autant de fois sur 30 jours.
    static let minimumOccurrences = 5

    /// Jeton d'une suggestion refusée : « drinkID:ml ».
    static func token(drinkID: String, ml: Double) -> String {
        "\(drinkID):\(Int(ml.rounded()))"
    }

    /// Lit la liste des refus (séparés par des virgules). Un nombre seul,
    /// écrit avant les boissons, est un volume d'eau.
    static func dismissedTokens(_ raw: String) -> Set<String> {
        Set(raw.split(separator: ",").compactMap { part -> String? in
            let text = part.trimmingCharacters(in: .whitespaces)
            if text.contains(":") { return text }
            return Double(text).map { token(drinkID: DrinkCatalog.waterID, ml: $0) }
        })
    }

    /// Boisson et volume saisis souvent (volume arrondi à 10 ml) qui ne
    /// correspondent à aucune touche, et la touche la moins utilisée qu'ils
    /// pourraient remplacer. Une touche ne couvre que sa propre boisson.
    ///
    /// `allowedDrinkIDs` : les boissons qu'une touche peut porter. Une boisson
    /// archivée ou masquée n'est jamais proposée : la touche reviendrait à l'eau
    /// et la suggestion reviendrait en boucle.
    ///
    /// Les totaux repris de la v1 sont ignorés : ce ne sont pas des prises.
    static func suggest(events: [IntakeEvent],
                        presets: [QuickPreset],
                        now: Date,
                        dismissed: Set<String> = [],
                        allowedDrinkIDs: Set<String>? = nil,
                        calendar: Calendar = .current) -> (preset: QuickPreset, replacingIndex: Int)? {
        guard !presets.isEmpty,
              let windowStart = calendar.date(byAdding: .day, value: -30, to: now)
        else { return nil }

        let recent = events.filter { !$0.isAggregate && $0.date >= windowStart && $0.date <= now }
        func drinkID(of event: IntakeEvent) -> String { event.drinkID ?? DrinkCatalog.waterID }
        func covers(_ preset: QuickPreset, drinkID: String, amount: Double) -> Bool {
            preset.drinkID == drinkID && abs(preset.ml - amount) <= max(preset.ml * 0.05, 5)
        }

        var counts: [QuickPreset: Int] = [:]
        for event in recent {
            counts[QuickPreset(ml: (event.amountMl / 10).rounded() * 10, drinkID: drinkID(of: event)), default: 0] += 1
        }

        guard let best = counts
            .filter({ candidate in
                (allowedDrinkIDs?.contains(candidate.key.drinkID) ?? true)
                    && !presets.contains { covers($0, drinkID: candidate.key.drinkID, amount: candidate.key.ml) }
                    && !dismissed.contains(token(drinkID: candidate.key.drinkID, ml: candidate.key.ml))
            })
            .max(by: { ($0.value, $0.key.ml, $0.key.drinkID) < ($1.value, $1.key.ml, $1.key.drinkID) }),
              best.value >= minimumOccurrences
        else { return nil }

        // La touche la moins utilisée ; à égalité, la dernière.
        let usage = presets.map { preset in
            recent.filter { covers(preset, drinkID: drinkID(of: $0), amount: $0.amountMl) }.count
        }
        guard let fewest = usage.min(),
              let replacing = usage.lastIndex(of: fewest),
              fewest < best.value
        else { return nil }
        return (best.key, replacing)
    }
}

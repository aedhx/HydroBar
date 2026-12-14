//
//  GoalBonusState.swift
//  HydroBar
//
//  Le bonus accepté du jour et sa fermeture « Retirer » (réglage synchronisé
//  `goalBonus`, spec Santé § 4.3), et les choix du jour sur les propositions
//  (local à l'appareil). Une valeur d'un autre jour est ignorée : le bonus
//  et la fermeture s'éteignent d'eux-mêmes.
//

import Foundation

/// `{"day":"yyyy-MM-dd","ml":Double}`, plus `"closed":true` après « Retirer »
/// (plus aucune proposition ce jour-là, sur tous les appareils). Seul
/// l'objectif accepté d'un geste part dans iCloud : ni séance, ni durée, ni
/// température. Une valeur sans `closed` (version précédente) se lit ouverte.
struct GoalBonusState: Codable, Equatable {
    static let key = "goalBonus"

    var day: String
    var ml: Double
    var closed: Bool

    init(day: String, ml: Double, closed: Bool = false) {
        self.day = day
        self.ml = ml
        self.closed = closed
    }

    private enum CodingKeys: String, CodingKey { case day, ml, closed }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        day = try container.decode(String.self, forKey: .day)
        ml = try container.decode(Double.self, forKey: .ml)
        closed = (try? container.decodeIfPresent(Bool.self, forKey: .closed)) ?? false
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(day, forKey: .day)
        try container.encode(ml, forKey: .ml)
        if closed { try container.encode(true, forKey: .closed) }
    }

    static func decode(_ raw: String) -> GoalBonusState? {
        guard let data = raw.data(using: .utf8),
              let state = try? JSONDecoder().decode(GoalBonusState.self, from: data),
              state.ml.isFinite, state.ml >= 0
        else { return nil }
        return state
    }

    func encoded() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(self)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    /// Bonus accepté pour le jour de `date`, 0 si la valeur est d'un autre jour.
    static func ml(in raw: String, on date: Date, calendar: Calendar) -> Double {
        guard let state = decode(raw), state.day == IntakeLog.dayKey(for: date, calendar: calendar) else { return 0 }
        return min(state.ml, GoalBonus.capMl)
    }

    /// « Retirer » a fermé les propositions du jour de `date`.
    static func isClosed(in raw: String, on date: Date, calendar: Calendar) -> Bool {
        guard let state = decode(raw), state.day == IntakeLog.dayKey(for: date, calendar: calendar) else { return false }
        return state.closed
    }

    /// La valeur à écrire par « Retirer » : bonus à 0, jour fermé.
    static func closedValue(on date: Date, calendar: Calendar) -> String {
        GoalBonusState(day: IntakeLog.dayKey(for: date, calendar: calendar), ml: 0, closed: true).encoded()
    }

    /// La valeur à écrire après avoir accepté `amountMl`, dans la limite du plafond.
    static func adding(_ amountMl: Double, to raw: String, on date: Date, calendar: Calendar) -> String {
        let total = min(ml(in: raw, on: date, calendar: calendar) + max(amountMl, 0), GoalBonus.capMl)
        return GoalBonusState(day: IntakeLog.dayKey(for: date, calendar: calendar), ml: total).encoded()
    }

    /// Objectif prévu d'une journée, bonus accepté compris.
    static func adjustedGoal(_ plannedMl: Double, raw: String, on date: Date, calendar: Calendar) -> Double {
        plannedMl + ml(in: raw, on: date, calendar: calendar)
    }
}

/// Items acceptés ou écartés aujourd'hui (clé de source). Local à l'appareil ;
/// la fermeture par « Retirer » voyage avec `GoalBonusState`.
struct GoalBonusDecisions: Codable, Equatable {
    static let key = "goalBonusDecisions"

    var day: String
    var keys: [String]

    /// Les choix du jour de `date` ; vides pour un nouveau jour.
    static func load(_ raw: String?, on date: Date, calendar: Calendar) -> GoalBonusDecisions {
        let today = IntakeLog.dayKey(for: date, calendar: calendar)
        guard let data = raw?.data(using: .utf8),
              let decisions = try? JSONDecoder().decode(GoalBonusDecisions.self, from: data),
              decisions.day == today
        else { return GoalBonusDecisions(day: today, keys: []) }
        return decisions
    }

    mutating func insert(_ key: String) {
        if !keys.contains(key) { keys.append(key) }
    }

    func encoded() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(self)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }
}

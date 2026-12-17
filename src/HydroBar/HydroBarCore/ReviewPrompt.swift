//
//  ReviewPrompt.swift
//  HydroBar
//
//  Quand l'app a le droit de proposer une note App Store (spec 2026-12-17
//  § 2) : assez de jours d'objectif, une semaine d'usage, une fois par
//  version, et 120 jours entre deux demandes. Apple décide ensuite seul
//  d'afficher sa fenêtre ; ici, on ne choisit que le moment.
//
//  La dernière demande reste sur l'appareil : sa clé n'entre pas dans
//  `SyncedSettings.registry`.
//

import Foundation

enum ReviewPrompt {
    static let minimumGoalDays = 5
    static let minimumDaysOfUse = 7
    static let minimumDaysBetweenAsks = 120
    static let storageKey = "reviewPromptLast"

    /// La dernière demande faite sur cet appareil.
    struct Record: Codable, Equatable {
        let date: Date
        let version: String
    }

    enum Decision: Equatable {
        case ask
        case tooFewGoalDays(Int)
        case tooNew
        case alreadyAskedThisVersion
        case tooSoon
    }

    static func decision(log: IntakeLog, now: Date, version: String, last: Record?,
                         calendar: Calendar) -> Decision {
        let goalDays = goalDays(in: log, calendar: calendar)
        guard goalDays >= minimumGoalDays else { return .tooFewGoalDays(goalDays) }
        guard let first = log.events.map(\.date).min(),
              days(from: first, to: now, calendar: calendar) >= minimumDaysOfUse else { return .tooNew }
        guard let last else { return .ask }
        guard last.version != version else { return .alreadyAskedThisVersion }
        guard days(from: last.date, to: now, calendar: calendar) >= minimumDaysBetweenAsks else { return .tooSoon }
        return .ask
    }

    /// Journées dont l'objectif est noté, positif et atteint en part comptée.
    /// Une journée sans objectif enregistré ne compte pas.
    static func goalDays(in log: IntakeLog, calendar: Calendar) -> Int {
        let totals = Dictionary(grouping: log.events) { IntakeLog.dayKey(for: $0.date, calendar: calendar) }
            .mapValues(\.totalHydratedMl)
        return totals.filter { key, total in
            guard let goal = log.dayGoal(forKey: key)?.ml, goal > 0 else { return false }
            return total >= goal
        }.count
    }

    static func lastRecord(in defaults: UserDefaults) -> Record? {
        defaults.data(forKey: storageKey).flatMap { try? JSONDecoder().decode(Record.self, from: $0) }
    }

    static func save(_ record: Record, in defaults: UserDefaults) {
        guard let data = try? JSONEncoder().encode(record) else { return }
        defaults.set(data, forKey: storageKey)
    }

    private static func days(from start: Date, to end: Date, calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: end)).day ?? 0
    }
}

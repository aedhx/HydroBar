//
//  WeeklySummary.swift
//  HydroBar
//
//  Le bilan de la semaine : quand il se tait, ce qu'il peut affirmer, et la
//  trace de celui qu'on a programmé.
//

import Foundation

enum WeeklySummary {

    /// Ce qui fait taire le bilan d'une journée.
    struct Quiet {
        /// Fin de la pause des rappels en cours.
        var snoozedUntil: Date?
        /// Faux un jour off sans rappels.
        var remindersEnabled: Bool
        /// Pauses de la série et congés.
        var pauses: [StreakPause]
        var leave: ClosedRange<String>?

        func silences(_ date: Date, calendar: Calendar) -> Bool {
            if let snoozedUntil, date < snoozedUntil { return true }
            let key = DayKey.string(for: date, calendar: calendar)
            return !remindersEnabled || pauses.contains { $0.covers(key) } || leave?.contains(key) == true
        }
    }

    enum Body: Equatable {
        /// Sans chiffres : d'ici là, des prises peuvent être notées sans que
        /// le bilan soit refait (widget).
        case neutral
        /// `goalDays` : `nil` sans aucun jour d'objectif, qu'on ne dit pas.
        case figures(goalDays: Int?, averageMl: Double)
    }

    /// Ce que peut dire un bilan daté de `date`, calculé à `today.date`.
    /// - Returns: `nil` s'il ne doit pas partir : journée silencieuse, ou
    ///   aucune prise sur les sept jours.
    static func body(on date: Date, today: HydrationStats.Today, history: [HistoryEntry], quiet: Quiet,
                     calendar: Calendar = .current) -> Body? {
        guard !quiet.silences(date, calendar: calendar) else { return nil }
        let isToday = calendar.isDate(date, inSameDayAs: today.date)
        let day = isToday ? today : HydrationStats.Today(date: date, amountMl: 0, targetMl: 0)
        guard HydrationStats.total(lastDays: 7, history: history, today: day, calendar: calendar) > 0 else { return nil }
        guard isToday else { return .neutral }
        let summary = HydrationStats.weekSummary(history: history, today: day, calendar: calendar)
        return .figures(goalDays: summary.goalDays > 0 ? summary.goalDays : nil, averageMl: summary.averageMl)
    }

    /// Le bilan programmé, à l'heure de l'horloge comme son déclencheur : après
    /// un vol, 21 h reste 21 h.
    struct Mark: Codable, Equatable {
        let day: String
        let hour: Int

        init(date: Date, calendar: Calendar) {
            day = DayKey.string(for: date, calendar: calendar)
            hour = calendar.component(.hour, from: date)
        }

        /// Son heure dans le fuseau de `calendar`.
        func date(calendar: Calendar) -> Date? {
            DayKey.date(from: day, calendar: calendar).flatMap {
                ActiveWindow.wallClock(hour: hour, on: calendar.startOfDay(for: $0), calendar: calendar)
            }
        }
    }
}

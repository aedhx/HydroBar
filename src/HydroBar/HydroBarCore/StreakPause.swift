//
//  StreakPause.swift
//  HydroBar
//
//  Pause déclarée de la série (malade, en voyage, repos). Pendant une pause,
//  un jour non régulier est neutre : la série ne bouge pas et aucun jour de
//  grâce n'est consommé. Un jour régulier y compte quand même.
//
//  Pur : les jours sont des clés `yyyy-MM-dd`, la date et le calendrier sont
//  passés en paramètres.
//

import Foundation

struct StreakPause: Codable, Equatable, Identifiable {
    enum Reason: String, Codable, CaseIterable {
        case sick, travel, rest
    }

    let id: UUID
    /// Premier et dernier jour couverts, inclus.
    var startDay: String
    var endDay: String
    var reason: Reason

    /// Les clés `yyyy-MM-dd` se comparent comme des dates.
    func covers(_ dayKey: String) -> Bool {
        startDay <= dayKey && dayKey <= endDay
    }
}

enum StreakPauses {
    static let maxDays = 90

    enum Start: Equatable, Hashable {
        case today, yesterday
    }

    enum Failure: Error, Equatable {
        case invalidLength, overlaps
    }

    /// Ajoute une pause de `days` jours à partir d'aujourd'hui ou d'hier.
    /// Déclarer hier rattrape un jour manqué.
    static func declare(reason: StreakPause.Reason,
                        start: Start,
                        days: Int,
                        existing: [StreakPause],
                        today: Date,
                        calendar: Calendar,
                        id: UUID = UUID()) -> Result<[StreakPause], Failure> {
        guard (1...maxDays).contains(days) else { return .failure(.invalidLength) }
        let todayStart = calendar.startOfDay(for: today)
        guard let startDate = calendar.date(byAdding: .day, value: start == .yesterday ? -1 : 0, to: todayStart),
              let endDate = calendar.date(byAdding: .day, value: days - 1, to: startDate)
        else { return .failure(.invalidLength) }
        let startKey = IntakeLog.dayKey(for: startDate, calendar: calendar)
        let endKey = IntakeLog.dayKey(for: endDate, calendar: calendar)
        if existing.contains(where: { $0.startDay <= endKey && startKey <= $0.endDay }) {
            return .failure(.overlaps)
        }
        return .success(existing + [StreakPause(id: id, startDay: startKey, endDay: endKey, reason: reason)])
    }

    /// La pause qui couvre aujourd'hui, s'il y en a une.
    static func active(in pauses: [StreakPause], today: Date, calendar: Calendar) -> StreakPause? {
        let key = IntakeLog.dayKey(for: today, calendar: calendar)
        return pauses.first { $0.covers(key) }
    }

    /// « Reprendre maintenant » : la pause en cours s'arrête hier, ou disparaît
    /// si elle commençait aujourd'hui. Les autres pauses ne bougent pas.
    static func resume(_ pauses: [StreakPause], today: Date, calendar: Calendar) -> [StreakPause] {
        let todayKey = IntakeLog.dayKey(for: today, calendar: calendar)
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: today))
        else { return pauses }
        let yesterdayKey = IntakeLog.dayKey(for: yesterday, calendar: calendar)
        return pauses.compactMap { pause in
            guard pause.covers(todayKey) else { return pause }
            guard pause.startDay != todayKey else { return nil }
            var ended = pause
            ended.endDay = yesterdayKey
            return ended
        }
    }

    /// Archive la part écoulée de congés qui vont disparaître du plan : une
    /// pause « repos » couvre `start ... min(end, hier)`. Sans cela, terminer
    /// ou remplacer les congés rendrait leurs jours passés manqués. Renvoie
    /// `existing` tel quel si rien n'est écoulé, si la plage est invalide ou
    /// si ces jours sont déjà couverts (idempotent).
    static func archivingLeave(start: String, end: String, existing: [StreakPause],
                               today: Date, calendar: Calendar, id: UUID = UUID()) -> [StreakPause] {
        guard start <= end,
              let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: today))
        else { return existing }
        let lastKey = min(end, IntakeLog.dayKey(for: yesterday, calendar: calendar))
        guard start <= lastKey,
              var day = date(fromDayKey: start, calendar: calendar) else { return existing }
        var covered = true
        while true {
            let key = IntakeLog.dayKey(for: day, calendar: calendar)
            if key > lastKey { break }
            if !existing.contains(where: { $0.covers(key) }) { covered = false; break }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        guard !covered else { return existing }
        return existing + [StreakPause(id: id, startDay: start, endDay: lastKey, reason: .rest)]
    }

    /// Date (début de journée) d'une clé `yyyy-MM-dd`, `nil` si illisible.
    static func date(fromDayKey key: String, calendar: Calendar) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}

/// Persistance des pauses, en JSON dans les préférences.
/// Synchronisé (`SyncedSettings`, le plus récent gagne) : « Reprendre » efface
/// ou raccourcit une pause, ce qu'une union annulerait.
struct StreakPauseStore {
    static let key = "streakPauses"
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> [StreakPause] {
        guard let data = defaults.data(forKey: Self.key),
              let pauses = try? JSONDecoder().decode([StreakPause].self, from: data)
        else { return [] }
        return pauses
    }

    func save(_ pauses: [StreakPause]) {
        guard let data = try? JSONEncoder().encode(pauses) else { return }
        defaults.set(data, forKey: Self.key)
    }
}

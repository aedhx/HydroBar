//
//  DayKey.swift
//  HydroBarCore
//
//  La clé d'une journée, `yyyy-MM-dd`, toujours en calendrier grégorien et
//  dans le fuseau de l'appareil. Les premières versions prenaient l'année du
//  calendrier de l'utilisateur (2569 en Thaïlande) : `repaired` les convertit.
//

import Foundation

enum DayKey {
    /// Une année hors de cette plage ne vient pas du calendrier grégorien :
    /// HydroBar n'existait pas avant 2025.
    private static let plausibleYears = 2025...2200

    /// Calendriers qu'un système propose par défaut selon la région. Pas les
    /// calendriers islamiques : ils diffèrent entre eux d'un jour ou deux.
    private static let regionalCalendars: [Calendar.Identifier] = [.buddhist, .japanese, .republicOfChina, .persian, .hebrew, .indian]

    static func gregorian(like calendar: Calendar) -> Calendar {
        guard calendar.identifier != .gregorian else { return calendar }
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        return gregorian
    }

    static func string(for date: Date, calendar: Calendar) -> String {
        digits(of: date, in: gregorian(like: calendar))
    }

    static func date(from key: String, calendar: Calendar) -> Date? {
        guard let parts = components(of: key) else { return nil }
        return gregorian(like: calendar).date(from: parts)
    }

    private static func digits(of date: Date, in calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    private static func components(of key: String) -> DateComponents? {
        guard key.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil else { return nil }
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return DateComponents(year: parts[0], month: parts[1], day: parts[2])
    }

    // MARK: - Anciennes clés

    /// La clé grégorienne d'une clé écrite dans un autre calendrier ; `nil` si
    /// elle est déjà juste, ou si on ne sait pas la lire sans deviner.
    static func repaired(_ key: String, calendar: Calendar, now: Date = Date()) -> String? {
        guard let year = components(of: key)?.year, !plausibleYears.contains(year) else { return nil }
        // Le calendrier actuel de l'utilisateur d'abord, puis les autres, à
        // condition qu'un seul donne une date récente.
        if calendar.identifier != .gregorian, let own = convert(key, from: calendar, now: now) { return own }
        let candidates = Set(regionalCalendars.compactMap { identifier -> String? in
            var other = Calendar(identifier: identifier)
            other.timeZone = calendar.timeZone
            return convert(key, from: other, now: now)
        })
        return candidates.count == 1 ? candidates.first : nil
    }

    private static func convert(_ key: String, from calendar: Calendar, now: Date) -> String? {
        guard var parts = components(of: key) else { return nil }
        parts.era = calendar.component(.era, from: now)
        // Pas plus d'un an devant (congés prévus), jamais avant 2025. Relue,
        // la date redonne la clé : `Calendar` accepte un 30 février.
        guard let date = calendar.date(from: parts), date < now.addingTimeInterval(400 * 86_400),
              digits(of: date, in: calendar) == key else { return nil }
        // Mois ou jour redoublé (calendriers lunaires) : deux jours, une clé.
        parts.isLeapMonth = true
        let twins = [calendar.date(from: parts)] + [-1, 1].map { calendar.date(byAdding: .day, value: $0, to: date) }
        guard !twins.contains(where: { $0.map { $0 != date && digits(of: $0, in: calendar) == key } ?? false }) else { return nil }
        let converted = string(for: date, calendar: calendar)
        guard let year = components(of: converted)?.year, plausibleYears.contains(year) else { return nil }
        return converted
    }

    // MARK: - Réglages

    /// Réglages synchronisés dont le JSON contient des clés de jour.
    static let syncedKeys = ["dayPlan", StreakPauseStore.key, ActiveChallenge.key, ChallengeHistory.key, GoalBonusState.key]

    /// Repères du jour, propres à l'appareil : la gourde en cours, les fêtes
    /// et les choix déjà faits le jour de la mise à jour.
    private static let deviceKeys = ["bottleDay", "lastGoalCelebrationDay", DailyCelebration.storageKey, "safetyNoteDismissedDay",
                                     GoalBonusDecisions.key, HeatCache.key]

    /// Avant l'observation des réglages : une réparation n'est pas un geste de
    /// l'utilisateur, elle ne reçoit pas de nouveau tampon.
    static func repairSettings(in defaults: UserDefaults, calendar: Calendar, now: Date = Date()) {
        for key in syncedKeys + deviceKeys {
            if let data = defaults.data(forKey: key) {
                guard let repaired = repairedJSON(data, calendar: calendar, now: now) else { continue }
                defaults.set(repaired, forKey: key)
            } else if let text = defaults.string(forKey: key),
                      let repaired = repairedText(text, calendar: calendar, now: now) {
                defaults.set(repaired, forKey: key)
            }
        }
    }

    /// Une clé seule, ou un JSON qui en contient. `nil` : rien à changer.
    static func repairedText(_ text: String, calendar: Calendar, now: Date = Date()) -> String? {
        repaired(text, calendar: calendar, now: now)
            ?? repairedJSON(Data(text.utf8), calendar: calendar, now: now).flatMap { String(data: $0, encoding: .utf8) }
    }

    /// `nil` : rien à changer.
    static func repairedJSON(_ data: Data, calendar: Calendar, now: Date = Date()) -> Data? {
        guard let object = try? JSONSerialization.jsonObject(with: data) else { return nil }
        var changed = false
        let result = repair(object, calendar: calendar, now: now, changed: &changed)
        guard changed else { return nil }
        return try? JSONSerialization.data(withJSONObject: result, options: [.sortedKeys])
    }

    private static func repair(_ value: Any, calendar: Calendar, now: Date, changed: inout Bool) -> Any {
        switch value {
        case let text as String:
            guard let key = repaired(text, calendar: calendar, now: now) else { return text }
            changed = true
            return key
        case let list as [Any]:
            return list.map { repair($0, calendar: calendar, now: now, changed: &changed) }
        case let object as [String: Any]:
            var result: [String: Any] = [:]
            // Dans un ordre fixe : deux appareils réparent pareil.
            for (key, item) in object.sorted(by: { $0.key < $1.key }) {
                let item = repair(item, calendar: calendar, now: now, changed: &changed)
                guard let better = repaired(key, calendar: calendar, now: now) else {
                    result[key] = item
                    continue
                }
                changed = true
                // Ce jour a déjà une clé juste : c'est elle qui compte.
                if object[better] == nil, result[better] == nil { result[better] = item }
            }
            return result
        default:
            return value
        }
    }
}

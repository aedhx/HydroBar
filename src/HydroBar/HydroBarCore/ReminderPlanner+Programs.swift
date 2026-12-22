//  ReminderPlanner+Programs.swift
//  HydroBar
//
//  Programmes de rappels (spec Santé § 5) : « Au réveil » au début des
//  heures actives, « Avant de dormir » N minutes avant leur fin. Ce sont des
//  rappels : ils suivent les jours sans rappels, la pause et l'objectif
//  atteint, comme les autres. Réglages synchronisés, éteints par défaut.
//

import Foundation

struct ReminderPrograms: Equatable {
    static let wakeKey = "programWake"
    static let bedtimeKey = "programBedtime"
    static let bedtimeLeadKey = "programBedtimeLeadMinutes"
    static let leadChoices = [30, 45, 60]
    static let defaultLead = 45

    var wake = false
    var bedtime = false
    var bedtimeLeadMinutes = ReminderPrograms.defaultLead

    /// L'avance du coucher ; une valeur hors des choix revient à 45 min.
    var lead: TimeInterval {
        TimeInterval((Self.leadChoices.contains(bedtimeLeadMinutes) ? bedtimeLeadMinutes : Self.defaultLead) * 60)
    }

    static func load(from defaults: UserDefaults) -> ReminderPrograms {
        ReminderPrograms(wake: defaults.bool(forKey: wakeKey),
                         bedtime: defaults.bool(forKey: bedtimeKey),
                         bedtimeLeadMinutes: (defaults.object(forKey: bedtimeLeadKey) as? Int) ?? defaultLead)
    }
}

extension ReminderPlanner {
    /// Jours examinés pour le prochain réveil (une semaine de jours off, plus un).
    static let programLookahead = 8

    /// Le prochain « Au réveil » : début des heures actives du premier jour
    /// qui a des rappels, après `now`. Sauté aujourd'hui si une prise existe
    /// déjà ou si l'objectif est atteint ; sauté (pas décalé) si une pause
    /// le couvre.
    static func wakeDate(_ context: Context, firstIntakeToday: Date?) -> Date? {
        let calendar = context.calendar
        let today = calendar.startOfDay(for: context.now)
        for offset in 0..<programLookahead {
            guard let day = DayMath.day(offset, after: today, calendar: calendar) else { return nil }
            let rules = context.rules(on: day)
            guard rules.remindersEnabled, (0..<24).contains(rules.startHour), rules.startHour < rules.endHour,
                  let start = ActiveWindow.wallClock(hour: rules.startHour, on: day, calendar: calendar),
                  start > context.now
            else { continue }
            // `start > now` : une prise d'aujourd'hui est forcément avant lui.
            if offset == 0, context.goalReachedToday || firstIntakeToday != nil { continue }
            if let notBefore = context.notBefore, start < notBefore { continue }
            return start
        }
        return nil
    }

    /// « Avant de dormir » aujourd'hui, `lead` avant la fin des heures
    /// actives ; `nil` si l'objectif est atteint, si l'heure est passée ou
    /// si la journée n'a pas de rappels.
    static func bedtimeDate(_ context: Context, lead: TimeInterval) -> Date? {
        let calendar = context.calendar
        let today = calendar.startOfDay(for: context.now)
        let rules = context.rules(on: today)
        guard rules.remindersEnabled, !context.goalReachedToday,
              (0..<24).contains(rules.startHour), (1...24).contains(rules.endHour), rules.startHour < rules.endHour,
              let start = ActiveWindow.wallClock(hour: rules.startHour, on: today, calendar: calendar),
              let end = ActiveWindow.wallClock(hour: rules.endHour, on: today, calendar: calendar)
        else { return nil }
        let date = end.addingTimeInterval(-lead)
        guard date > context.now, date > start, context.notBefore.map({ date >= $0 }) ?? true else { return nil }
        return date
    }
}

extension ReminderPrograms {
    /// « 45 min avant », pour le choix de l'avance : court, pour que la
    /// valeur tienne à côté de « Moment » (la phrase de « Avant de dormir »
    /// dit déjà « avant la fin de la journée »).
    static func leadText(minutes: Int) -> String {
        String(format: String(localized: "%@ before",
                              comment: "Bedtime program lead choice, short; %@ is a duration (45 min, 1 h)"),
               GoalBonus.durationText(minutes: minutes))
    }
}

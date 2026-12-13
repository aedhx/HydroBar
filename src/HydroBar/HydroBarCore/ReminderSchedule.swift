//
//  ReminderSchedule.swift
//  HydroBar
//
//  Quels rappels programmer, et avec quel texte. Calcul pur, sorti de
//  HydrationManager.scheduleNotifications() : la programmation elle-même
//  (UNUserNotificationCenter) reste à l'appelant, sur Mac comme sur iPhone.
//

import Foundation

struct PlannedReminder: Equatable {
    enum Kind: Equatable {
        case regular(index: Int)
        case lastCall
    }

    let kind: Kind
    let date: Date
    let body: String
    /// Seulement quand le rappel compte (retard, dernier appel) ; dans les
    /// temps, il s'affiche sans bruit.
    let playsSound: Bool

    var identifier: String {
        switch kind {
        case .regular(let index): return "\(ReminderSchedule.identifierPrefix)_\(index)"
        case .lastCall: return ReminderSchedule.lastCallIdentifier
        }
    }
}

enum ReminderSchedule {

    static let identifierPrefix = "HYDRATION_REMINDER"
    static let lastCallIdentifier = "LAST_CALL"
    static let maxPlanned = 6
    /// Pas deux notifications à quelques minutes d'écart.
    static let lastCallSpacing: TimeInterval = 20 * 60

    struct Input {
        var context: ReminderPlanner.Context
        var day: ReminderContent.Day
        var lastCallEnabled: Bool
        /// Les rappels sont-ils actifs aujourd'hui (jour off sans rappels) ?
        var remindersEnabledToday: Bool
        var snoozedUntil: Date?
        /// Nombre maximal de rappels ordinaires programmés d'un coup. Six sur
        /// Mac, où le minuteur reprogramme au fil de la journée ; davantage
        /// sur iPhone, où l'app suspendue ne reprogramme rien.
        var maxPlanned: Int = ReminderSchedule.maxPlanned
    }

    /// Rappels réguliers, puis dernier appel s'il y en a un.
    static func plan(_ input: Input, format: (Double) -> String) -> [PlannedReminder] {
        let now = input.context.now
        let calendar = input.context.calendar
        var dates = ReminderPlanner.upcoming(input.context, limit: input.maxPlanned)

        var lastCall: Date?
        if input.lastCallEnabled, input.remindersEnabledToday,
           let date = ReminderContent.lastCallDate(now: now, day: input.day, calendar: calendar),
           input.snoozedUntil.map({ date > $0 }) ?? true {
            lastCall = date
            dates.removeAll { abs($0.timeIntervalSince(date)) < lastCallSpacing }
        }

        var planned = dates.enumerated().map { index, date in
            let message = ReminderContent.message(at: date, now: now, day: input.day,
                                                  calendar: calendar, format: format)
            return PlannedReminder(kind: .regular(index: index), date: date,
                                   body: message.body, playsSound: message.isBehind)
        }
        if let lastCall {
            planned.append(PlannedReminder(kind: .lastCall, date: lastCall,
                                           body: ReminderContent.lastCallBody(day: input.day, format: format),
                                           playsSound: true))
        }
        return planned
    }
}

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
        /// Programme « Au réveil » (spec Santé § 5.1).
        case wake
        /// Programme « Avant de dormir » (spec Santé § 5.2).
        case bedtime
        /// Après un appel (Mac), s'il en a retenu un.
        case afterCall
    }

    let kind: Kind
    let date: Date
    let body: String
    /// Seulement quand le rappel compte (retard, dernier appel, programmes) ;
    /// dans les temps, il s'affiche sans bruit.
    let playsSound: Bool

    var identifier: String {
        switch kind {
        case .regular(let index): return "\(ReminderSchedule.identifierPrefix)_\(index)"
        case .lastCall: return ReminderSchedule.lastCallIdentifier
        case .wake: return ReminderSchedule.wakeIdentifier
        case .bedtime: return ReminderSchedule.bedtimeIdentifier
        case .afterCall: return ReminderSchedule.afterCallIdentifier
        }
    }
}

enum ReminderSchedule {

    static let identifierPrefix = "HYDRATION_REMINDER"
    static let lastCallIdentifier = "LAST_CALL"
    static let wakeIdentifier = "\(identifierPrefix)_WAKE"
    static let bedtimeIdentifier = "\(identifierPrefix)_BEDTIME"
    static let afterCallIdentifier = "AFTER_CALL"
    static let maxPlanned = 6
    /// Pas deux notifications à quelques minutes d'écart.
    static let lastCallSpacing: TimeInterval = 20 * 60
    /// « Avant de dormir » remplace les rappels ordinaires de l'heure qui le précède.
    static let bedtimeWindow: TimeInterval = 3_600

    struct Input {
        var context: ReminderPlanner.Context
        var day: ReminderContent.Day
        var lastCallEnabled: Bool
        /// Les rappels sont-ils actifs aujourd'hui (jour off sans rappels) ?
        var remindersEnabledToday: Bool
        var snoozedUntil: Date?
        /// Les rappels ordinaires disent-ils où l'on en est ? Pas sur iPhone :
        /// écrits des heures à l'avance, ils seraient faux après un verre noté
        /// depuis le widget, qui ne réveille pas l'app.
        var showsAmounts = true
        /// Nombre maximal de rappels ordinaires programmés d'un coup. Six sur
        /// Mac, où le minuteur reprogramme au fil de la journée ; davantage
        /// sur iPhone, où l'app suspendue ne reprogramme rien.
        var maxPlanned: Int = ReminderSchedule.maxPlanned
        /// Programmes « Au réveil » et « Avant de dormir ».
        var programs = ReminderPrograms()
        /// Première prise réelle d'aujourd'hui : le réveil est alors sauté.
        var firstIntakeToday: Date?
    }

    /// Ce qu'une reprogrammation doit faire.
    enum Step: Equatable {
        /// Rappels coupés, mode discret, absence ou appel : tout retirer.
        case clear
        /// Journal illisible pour l'instant : rien de juste à programmer, les
        /// rappels déjà prévus restent à partir de cette date (fin de pause).
        case keepPlanned(from: Date?)
        case plan
    }

    /// Ce que l'utilisateur a coupé l'est même sans journal.
    static func step(allowed: Bool, journalAvailable: Bool, snoozedUntil: Date?) -> Step {
        guard allowed else { return .clear }
        return journalAvailable ? .plan : .keepPlanned(from: snoozedUntil)
    }

    /// Quand sonnera le premier rappel : son déclencheur nomme la seconde
    /// supérieure. Reprogrammer avant le retirerait sans qu'il ait sonné.
    static func nextRing(of planned: [PlannedReminder]) -> Date? {
        planned.map { ReminderTrigger.wholeSecond($0.date) }.min()
    }

    /// Les rappels prévus avant `end`. Une date inconnue compte comme avant.
    static func identifiers(dueBefore end: Date, in planned: [String: Date?]) -> [String] {
        planned.filter { $0.value.map { $0 < end } ?? true }.keys.sorted()
    }

    /// Rappels réguliers, puis réveil, dernier appel et coucher s'il y en a.
    static func plan(_ input: Input, format: (Double) -> String) -> [PlannedReminder] {
        let now = input.context.now
        let calendar = input.context.calendar
        var dates = ReminderPlanner.upcoming(input.context, limit: input.maxPlanned)

        var bedtime: Date?
        if input.programs.bedtime, input.remindersEnabledToday,
           let date = ReminderPlanner.bedtimeDate(input.context, lead: input.programs.lead) {
            bedtime = date
            // Il remplace le dernier rappel ordinaire s'il tombe dans l'heure
            // avant lui, et tout ce qui suivrait ce soir.
            dates.removeAll { calendar.isDate($0, inSameDayAs: date) && $0 >= date.addingTimeInterval(-bedtimeWindow) }
        }

        // Le coucher tient lieu de dernier appel : un seul message du soir,
        // qui ne demande jamais de quantité.
        var lastCall: Date?
        if bedtime == nil, input.lastCallEnabled, input.remindersEnabledToday,
           let date = ReminderContent.lastCallDate(now: now, day: input.day, calendar: calendar),
           input.snoozedUntil.map({ date > $0 }) ?? true {
            lastCall = date
            dates.removeAll { abs($0.timeIntervalSince(date)) < lastCallSpacing }
        }

        var wake: Date?
        if input.programs.wake,
           let date = ReminderPlanner.wakeDate(input.context, firstIntakeToday: input.firstIntakeToday) {
            wake = date
            dates.removeAll { abs($0.timeIntervalSince(date)) < lastCallSpacing }
        }

        var planned = dates.enumerated().map { index, date in
            let message = ReminderContent.message(at: date, now: now, day: input.day,
                                                  calendar: calendar, format: format)
            return PlannedReminder(kind: .regular(index: index), date: date,
                                   body: input.showsAmounts ? message.body : ReminderContent.plainBody(index: index),
                                   playsSound: message.isBehind)
        }
        if let wake {
            planned.append(PlannedReminder(kind: .wake, date: wake, body: ReminderContent.wakeBody, playsSound: true))
        }
        if let lastCall {
            planned.append(PlannedReminder(kind: .lastCall, date: lastCall,
                                           body: ReminderContent.lastCallBody(day: input.day, format: format),
                                           playsSound: true))
        }
        if let bedtime {
            planned.append(PlannedReminder(kind: .bedtime, date: bedtime, body: ReminderContent.bedtimeBody, playsSound: true))
        }
        // Une pause, l'objectif ou la fin de la plage l'annulent.
        if let afterCall = ReminderPlanner.unansweredAfterCall(input.context), afterCall > now,
           ReminderPlanner.place(afterCall, input.context) == afterCall {
            planned.append(PlannedReminder(kind: .afterCall, date: afterCall, body: ReminderContent.afterCallBody, playsSound: true))
        }
        return planned
    }
}

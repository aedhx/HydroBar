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
        /// Prises du jour : la rotation des textes sans quantité part d'elles.
        var intakesToday = 0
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

        let (bedtime, lastCall) = evening(input, from: now)
        // Déjà parti, le message du soir écarte encore ses voisins : un recalcul
        // ne ramène pas le rappel de 21 h 10 après un dernier appel à 21 h.
        let tonight = evening(input, from: calendar.startOfDay(for: now))
        if let date = tonight.bedtime {
            // Il remplace le dernier rappel ordinaire s'il tombe dans l'heure
            // avant lui, et tout ce qui suivrait ce soir.
            dates.removeAll { calendar.isDate($0, inSameDayAs: date) && $0 >= date.addingTimeInterval(-bedtimeWindow) }
        }

        if let date = tonight.lastCall {
            dates.removeAll { abs($0.timeIntervalSince(date)) < lastCallSpacing }
        }

        var wake: Date?
        if input.programs.wake,
           let date = ReminderPlanner.wakeDate(input.context, firstIntakeToday: input.firstIntakeToday) {
            wake = date
            dates.removeAll { abs($0.timeIntervalSince(date)) < lastCallSpacing }
        }

        let passed = input.showsAmounts ? 0 : ReminderPlanner.passedCount(input.context)
        var planned = dates.enumerated().map { index, date in
            let message = ReminderContent.message(at: date, now: now, day: input.day,
                                                  calendar: calendar, format: format)
            return PlannedReminder(kind: .regular(index: index), date: date,
                                   body: input.showsAmounts ? message.body : plainBody(position: passed + index, input),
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
        if let afterCall = afterCallDate(input) {
            planned.append(PlannedReminder(kind: .afterCall, date: afterCall, body: ReminderContent.afterCallBody, playsSound: true))
        }
        return planned
    }

    /// Le message du soir prévu après `now`. Le coucher tient lieu de dernier
    /// appel : un seul message, qui ne demande jamais de quantité. Celui qu'une
    /// pause a couvert n'a pas sonné : il ne compte pas, même passé.
    private static func evening(_ input: Input, from now: Date) -> (bedtime: Date?, lastCall: Date?) {
        guard input.remindersEnabledToday else { return (nil, nil) }
        var context = input.context
        context.now = now
        if input.programs.bedtime, let date = ReminderPlanner.bedtimeDate(context, lead: input.programs.lead),
           context.resumedAt.map({ date > $0 }) ?? true {
            return (date, nil)
        }
        guard input.lastCallEnabled,
              let date = ReminderContent.lastCallDate(now: now, day: input.day, calendar: context.calendar),
              [input.snoozedUntil, context.notBefore, context.resumedAt].allSatisfy({ $0.map { date > $0 } ?? true })
        else { return (nil, nil) }
        return (nil, date)
    }

    /// Le rappel d'après appel, s'il est encore à venir. Une pause, l'objectif
    /// ou la fin de la plage l'annulent, un message du soir tout proche aussi :
    /// cherché depuis la fin de l'appel, il compte même s'il vient de partir.
    private static func afterCallDate(_ input: Input) -> Date? {
        guard let date = ReminderPlanner.unansweredAfterCall(input.context), date > input.context.now,
              ReminderPlanner.place(date, input.context) == date
        else { return nil }
        let (bedtime, lastCall) = evening(input, from: date.addingTimeInterval(-ReminderPlanner.afterCallDelay))
        if let bedtime, bedtime.timeIntervalSince(date) < bedtimeWindow { return nil }
        if let lastCall, abs(lastCall.timeIntervalSince(date)) < lastCallSpacing { return nil }
        return date
    }

    /// Une suite alterne deux textes, et une prise la fait commencer par le
    /// troisième : un verre à la fois, jamais deux fois le même de suite, quel
    /// que soit le rappel auquel on a répondu. Le même texte peut revenir dans
    /// deux cas : plusieurs prises entre deux rappels, ou un compte qui repart
    /// (pause, « Reprendre », minuit). `position` part de la dernière prise.
    private static func plainBody(position: Int, _ input: Input) -> String {
        ReminderContent.plainBody(index: input.intakesToday + 2 * (position % 2))
    }
}

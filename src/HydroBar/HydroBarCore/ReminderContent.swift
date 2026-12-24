//
//  ReminderContent.swift
//  HydroBar
//
//  Ce que dit un rappel. « Time to hydrate! » n'apprenait rien : le message
//  donne maintenant où l'on en est et ce qu'il reste, ou l'écart avec
//  l'allure quand on est en retard.
//
//  Le texte est calculé au moment de programmer le rappel, pour l'heure où il
//  partira. Sur Mac, chaque prise reprogramme les rappels : il reste donc
//  juste. Sur iPhone, une prise du widget ne réveille pas l'app : `plainBody`.
//
//  Pur : ni Date(), ni réglages.
//

import Foundation

enum ReminderContent {

    struct Day {
        var currentMl: Double
        var targetMl: Double
        var startHour: Int
        var endHour: Int

        var isGoalReached: Bool { GoalReach.isReached(amountMl: currentMl, goalMl: targetMl) }
    }

    struct Message: Equatable {
        var body: String
        /// En retard sur l'allure à l'heure du rappel : le seul cas sonore.
        var isBehind: Bool
    }

    /// - Parameters:
    ///   - date: heure du rappel.
    ///   - day: état de la journée en cours, au moment de la programmation.
    ///   - format: mise en forme d'une quantité dans l'unité choisie.
    static func message(at date: Date, now: Date, day: Day, calendar: Calendar,
                        format: (Double) -> String) -> Message {
        // Un rappel d'un autre jour ne sait rien de ce jour-là.
        guard calendar.isDate(date, inSameDayAs: now), day.targetMl > 0, !day.isGoalReached else {
            return Message(body: String(localized: "Time to hydrate!", comment: "Notification body message"),
                           isBehind: false)
        }

        let fraction = HydrationPace.expectedFraction(at: date, startHour: day.startHour,
                                                      endHour: day.endHour, calendar: calendar)
        if HydrationPace.deficitMl(currentMl: day.currentMl, targetMl: day.targetMl,
                                   expectedFraction: fraction) != nil,
           let fraction {
            let body = String(format: String(localized: "You're at %@ of %@. By now, you'd ideally be at %@.",
                                             comment: "Reminder when behind pace; current amount, goal, expected amount"),
                              format(day.currentMl), format(day.targetMl), format(fraction * day.targetMl))
            return Message(body: body, isBehind: true)
        }

        let remaining = format(day.targetMl - day.currentMl)
        guard let end = endOfDay(on: date, endHour: day.endHour, calendar: calendar) else {
            let body = String(format: String(localized: "%@ to go today.", comment: "Reminder; %@ is the amount left"),
                              remaining)
            return Message(body: body, isBehind: false)
        }
        let body = String(format: String(localized: "%@ of %@ · %@ to go by %@.",
                                         comment: "Reminder; current amount, goal, amount left, end time"),
                          format(day.currentMl), format(day.targetMl), remaining,
                          end.formatted(date: .omitted, time: .shortened))
        return Message(body: body, isBehind: false)
    }

    // MARK: Sans quantité

    /// Sur iPhone, un rappel est écrit des heures à l'avance : ni quantité ni
    /// heure, rien qui puisse devenir faux. Trois textes (ordre : ReminderSchedule).
    static func plainBody(index: Int) -> String {
        switch index % 3 {
        case 0: return String(localized: "A glass of water?", comment: "Reminder written ahead of time, without an amount")
        case 1: return String(localized: "Time to hydrate!", comment: "Notification body message")
        default: return String(localized: "A few sips, whenever suits you.",
                               comment: "Reminder written ahead of time, without an amount")
        }
    }

    // MARK: Dernier appel

    /// Le dernier appel part une heure avant la fin de la plage active.
    static let lastCallLead: TimeInterval = 3_600

    /// Heure du dernier appel aujourd'hui, `nil` s'il est passé ou sans objet.
    static func lastCallDate(now: Date, day: Day, calendar: Calendar) -> Date? {
        guard day.targetMl > 0, !day.isGoalReached,
              let end = endOfDay(on: now, endHour: day.endHour, calendar: calendar),
              day.startHour < day.endHour
        else { return nil }
        let date = end.addingTimeInterval(-lastCallLead)
        guard date > now,
              let start = ActiveWindow.wallClock(hour: day.startHour, on: calendar.startOfDay(for: now), calendar: calendar),
              date > start
        else { return nil }
        return date
    }

    /// Le dernier appel ne chiffre plus ce qui reste : à une heure de la fin
    /// de journée, un montant pousserait à boire d'un trait (spec § 6).
    /// La signature reste pour les appelants existants.
    static func lastCallBody(day: Day, format: (Double) -> String) -> String {
        String(localized: "A glass before the day ends? Let thirst guide you.",
               comment: "Last call notification body, deliberately without an amount")
    }

    // MARK: Après un appel

    static var afterCallBody: String {
        String(localized: "Call's over. Time for a glass?", comment: "Reminder sent right after a call")
    }

    // MARK: Programmes

    /// « Au réveil » : un verre, jamais une quantité.
    static var wakeBody: String {
        String(localized: "A glass of water to start the day.", comment: "Wake-up program reminder")
    }

    /// « Avant de dormir » : un verre, pas un rattrapage.
    static var bedtimeBody: String {
        String(localized: "One last glass before bed.", comment: "Bedtime program reminder; never asks for an amount")
    }

    // MARK: Saisie libre

    /// Quantité tapée dans la notification (« 33 », « 1,5 L », « 8 fl oz »),
    /// convertie en ml. Une unité écrite l'emporte sur l'unité affichée.
    /// `nil` si illisible, d'une unité inconnue ou hors bornes : on ne devine
    /// jamais, « 2 verres » ne doit pas devenir 2 cl.
    static func amountMl(fromTyped text: String, unit: AppUnit, locale: Locale = .current) -> Double? {
        let compact = text.lowercased().filter { !$0.isWhitespace }
        let suffix = String(compact.reversed().prefix(while: \.isLetter).reversed())
        let typedUnit: AppUnit
        switch suffix {
        case "":   typedUnit = unit
        case "ml": typedUnit = .ml
        case "cl": typedUnit = .cl
        case "l":  typedUnit = .liter
        // « oz » ne dit pas laquelle : celle des réglages, l'américaine sinon.
        case "oz", "floz": typedUnit = unit == .ozUK ? .ozUK : .oz
        default:   return nil
        }
        guard let value = NumberInput.parse(String(compact.dropLast(suffix.count)), locale: locale) else {
            return nil
        }
        let ml = typedUnit.toMl(value)
        return ml.isFinite && HydrationLimits.single.contains(ml) ? ml : nil
    }

    /// Longueur au-delà de laquelle le texte refusé est coupé dans le message.
    private static let quotedTextLimit = 30

    /// Message d'une saisie refusée : ce qui a été reçu, et un exemple lisible.
    /// - Parameter example: une quantité dans l'unité de l'app (« 25 cl »).
    static func refusedAmountBody(typed: String, example: String) -> String {
        var quoted = typed.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        if quoted.count > quotedTextLimit {
            quoted = quoted.prefix(quotedTextLimit) + "…"
        }
        return String(format: String(localized: "Couldn’t log “%@”. Type an amount such as %@.",
                                     comment: "Refused typed amount; first %@ is the text received, second an example"),
                      quoted, example)
    }

    // MARK: Outils

    private static func endOfDay(on date: Date, endHour: Int, calendar: Calendar) -> Date? {
        guard (1...24).contains(endHour) else { return nil }
        return ActiveWindow.wallClock(hour: endHour, on: calendar.startOfDay(for: date), calendar: calendar)
    }
}

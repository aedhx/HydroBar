//
//  ReminderTrigger.swift
//  HydroBar
//
//  Déclencheur d'un rappel à l'heure de l'horloge : après un changement de
//  fuseau, un rappel de 10 h 30 sonne à 10 h 30, pas à l'heure du départ.
//  Quand l'horloge ne suffit pas à désigner l'instant, la durée reprend.
//

import Foundation
import UserNotifications

enum ReminderTrigger {
    static func make(at date: Date, now: Date, calendar: Calendar) -> UNNotificationTrigger {
        // Trop proche pour une heure à la seconde : elle serait déjà passée.
        guard date.timeIntervalSince(now) >= 2 else { return interval(to: date, from: now) }
        // À la seconde supérieure : tronqué, un rappel posé à la fin d'une pause
        // sonnerait juste avant elle et serait retiré avec elle.
        let whole = wholeSecond(date)
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: whole)
        // Heure qui passe deux fois (retour à l'heure d'hiver) : les composantes
        // désignent la première, la seconde ne se dit qu'en durée.
        guard let named = calendar.date(from: components), abs(named.timeIntervalSince(whole)) < 1 else {
            return interval(to: date, from: now)
        }
        return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    }

    /// La seconde entière, ou la suivante.
    static func wholeSecond(_ date: Date) -> Date {
        Date(timeIntervalSinceReferenceDate: date.timeIntervalSinceReferenceDate.rounded(.up))
    }

    /// `trigger` si le système le relit à `date` ; sinon (calendrier relu
    /// autrement, ou aucune prochaine date : il ne sonnerait jamais), la durée.
    static func confirmed(_ trigger: UNNotificationTrigger, at date: Date, now: Date) -> UNNotificationTrigger {
        guard let calendarTrigger = trigger as? UNCalendarNotificationTrigger else { return trigger }
        if let planned = calendarTrigger.nextTriggerDate(), abs(planned.timeIntervalSince(date)) <= 1 {
            return trigger
        }
        return interval(to: date, from: now)
    }

    /// Quand sonnera un rappel déjà programmé. Un déclencheur à l'heure le dit
    /// lui-même, fuseau du moment compris ; la date rendue par une durée part
    /// du moment où on la demande : `plannedAt`, notée à la programmation, fait foi.
    static func dueDate(of trigger: UNNotificationTrigger?, plannedAt: Double?) -> Date? {
        (trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() ?? plannedAt.map(Date.init(timeIntervalSince1970:))
    }

    private static func interval(to date: Date, from now: Date) -> UNNotificationTrigger {
        UNTimeIntervalNotificationTrigger(timeInterval: max(date.timeIntervalSince(now), 1), repeats: false)
    }
}

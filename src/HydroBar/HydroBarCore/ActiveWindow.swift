//
//  ActiveWindow.swift
//  HydroBar
//
//  La plage active d'une journée en dates, à l'heure murale : 8 h reste 8 h
//  le jour d'un changement d'heure. Sert à l'objectif adaptatif (pas de
//  proposition en fin de journée), à la météo (une requête après le début
//  de la journée) et aux défis.
//

import Foundation

struct ActiveWindow: Equatable {
    let start: Date
    let end: Date

    init(start: Date, end: Date) {
        self.start = start
        self.end = end
    }

    /// `nil` si la plage est invalide (vide, hors bornes ou à cheval sur minuit).
    init?(on date: Date, startHour: Int, endHour: Int, calendar: Calendar) {
        guard (0..<24).contains(startHour), (1...24).contains(endHour), startHour < endHour else { return nil }
        let day = calendar.startOfDay(for: date)
        guard let start = Self.wallClock(hour: startHour, on: day, calendar: calendar),
              let end = Self.wallClock(hour: endHour, on: day, calendar: calendar),
              start < end
        else { return nil }
        self.init(start: start, end: end)
    }

    /// La plage du jour, ou celle du repère d'allure par défaut (8 h – 22 h)
    /// quand la plage réglée est invalide.
    static func resolved(on date: Date, startHour: Int, endHour: Int, calendar: Calendar) -> ActiveWindow {
        if let window = ActiveWindow(on: date, startHour: startHour, endHour: endHour, calendar: calendar) {
            return window
        }
        if let window = ActiveWindow(on: date, startHour: HydrationPace.defaultStartHour,
                                     endHour: HydrationPace.defaultEndHour, calendar: calendar) {
            return window
        }
        let day = calendar.startOfDay(for: date)
        return ActiveWindow(start: day, end: calendar.date(byAdding: .day, value: 1, to: day) ?? day.addingTimeInterval(86_400))
    }

    /// `hour` heures à l'horloge du jour `day` (début de journée) ; 24 donne
    /// le minuit suivant.
    static func wallClock(hour: Int, on day: Date, calendar: Calendar) -> Date? {
        hour == 24
            ? calendar.date(byAdding: .day, value: 1, to: day)
            : calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)
    }

    var duration: TimeInterval { end.timeIntervalSince(start) }
}

//
//  DayMath.swift
//  HydroBar
//
//  Compter des jours sans dépendre de minuit : certains pays le sautent le
//  jour du passage à l'heure d'été.
//

import Foundation

enum DayMath {
    private static func noon(_ date: Date, _ calendar: Calendar) -> Date {
        calendar.date(bySettingHour: 12, minute: 0, second: 0, of: calendar.startOfDay(for: date)) ?? date
    }

    /// Début du jour situé `offset` jours après celui de `start`.
    static func day(_ offset: Int, after start: Date, calendar: Calendar) -> Date? {
        calendar.date(byAdding: .day, value: offset, to: noon(start, calendar)).map(calendar.startOfDay(for:))
    }

    static func days(from start: Date, to end: Date, calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: noon(start, calendar), to: noon(end, calendar)).day ?? 0
    }
}

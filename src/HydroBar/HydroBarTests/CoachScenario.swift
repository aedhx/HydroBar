//
//  CoachScenario.swift
//  HydroBarTests
//
//  Les situations des tests du coach (`CoachTests`).
//

import Foundation
@testable import HydroBar

private func paris(_ identifier: Calendar.Identifier = .gregorian) -> Calendar {
    var calendar = Calendar(identifier: identifier)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}

/// Une situation et les réglages du coach ; chaque test n'en change qu'un point.
struct CoachScenario {
    /// Le jour « aujourd'hui » : un mercredi, sans changement d'heure depuis 28 jours.
    var today = DateComponents(year: 2026, month: 12, day: 16)
    var hour = 14, minute = 0, second = 0
    var calendar = paris()
    var startHour = 8, endHour = 22
    var events: [IntakeEvent] = []
    var customDrinks: [DrinkKind] = []
    var presets: [QuickPreset] = [.water(200), .water(500)]
    var unit = AppUnit.ml
    var currentMl = 800.0, goalMl = 2000.0
    var isEnabled = true, isMedical = false, isReadOnly = false, limitsCoffee = false
    var log = CoachLog()
    var challenge: ChallengeID?

    /// `back` jours avant aujourd'hui, à l'heure de l'horloge.
    func at(_ back: Int, _ hour: Int, _ minute: Int = 0, _ second: Int = 0) -> Date {
        var parts = today
        parts.day = today.day! - back
        parts.hour = hour
        parts.minute = minute
        parts.second = second
        return paris().date(from: parts)!
    }

    func key(_ back: Int) -> String { IntakeLog.dayKey(for: at(back, 12), calendar: paris()) }

    var now: Date { at(0, hour, minute, second) }

    func at(clock hour: Int, _ minute: Int = 0, _ second: Int = 0) -> CoachScenario {
        var copy = self
        (copy.hour, copy.minute, copy.second) = (hour, minute, second)
        return copy
    }

    func with(_ change: (inout CoachScenario) -> Void) -> CoachScenario {
        var copy = self
        change(&copy)
        return copy
    }

    /// Un verre d'eau par heure active, sauf pendant `quiet`.
    mutating func drinkHourly(_ days: ClosedRange<Int>, quiet: Range<Int> = 0..<0, ml: (Int) -> Double = { _ in 200 }) {
        for back in days {
            for hour in startHour..<endHour where !quiet.contains(hour) {
                events.append(IntakeEvent(date: at(back, hour, 10), amountMl: ml(back)))
            }
        }
    }

    var advice: CoachAdvice? {
        let window = ActiveWindow.resolved(on: now, startHour: startHour, endHour: endHour, calendar: calendar)
        let context = Challenge.DayContext(day: calendar.startOfDay(for: now), window: window, goalMl: goalMl, calendar: calendar,
                                           customDrinks: customDrinks)
        return Coach.advice(Coach.Inputs(
            now: now, window: window,
            startHour: startHour, endHour: endHour, events: events, customDrinks: customDrinks, presets: presets,
            unit: unit, currentMl: currentMl, goalMl: goalMl, isEnabled: isEnabled, isMedical: isMedical, isReadOnly: isReadOnly,
            limitsCoffee: limitsCoffee, log: log, calendar: calendar,
            challenge: challenge.map { Coach.RunningChallenge(id: $0, today: context) }))
    }

    // MARK: Les trois cas qui donnent un conseil

    /// Rien entre 14 h et 17 h depuis `days` jours.
    static func dip(_ days: ClosedRange<Int> = 1...28) -> CoachScenario {
        var scenario = CoachScenario()
        scenario.drinkHourly(days, quiet: 14..<17)
        return scenario
    }

    /// Plage 8 h – 22 h : limite à 14 h ; un café à 16 h 30 ces trois derniers jours.
    static func coffee(_ days: [Int] = [1, 2, 3], drinkID: String = "coffee", hour: Int = 16, minute: Int = 30) -> CoachScenario {
        var scenario = CoachScenario(hour: 13, minute: 30)
        scenario.drinkHourly(1...28)
        for back in days {
            scenario.events.append(IntakeEvent(date: scenario.at(back, hour, minute), amountMl: 100, drinkID: drinkID, factor: 0.8))
        }
        return scenario
    }

    /// Le mercredi, `ml` par heure au lieu de 200.
    static func weakDay(_ ml: Double = 100) -> CoachScenario {
        var scenario = CoachScenario(hour: 10)
        scenario.drinkHourly(1...28) { $0.isMultiple(of: 7) ? ml : 200 }
        return scenario
    }
}

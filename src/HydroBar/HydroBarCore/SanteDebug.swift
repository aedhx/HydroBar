//
//  SanteDebug.swift
//  HydroBar
//
//  Arguments de lancement Debug des captures du sous-projet Santé (le
//  simulateur n'a ni Santé signé ni WeatherKit). Lus seulement en Debug par
//  les appelants.
//

import Foundation

enum SanteDebug {
    /// `-HBBonus workout|heat` : une proposition fixe sur Aujourd'hui.
    static func bonusItem(arguments: [String]) -> GoalBonus.Item? {
        switch DashboardDebug.value(after: "-HBBonus", in: arguments) {
        case "workout": GoalBonus.Item(source: .workout(id: "debug", kind: .other, minutes: 45), amountMl: 400)
        case "heat": GoalBonus.Item(source: .heat(celsius: 31), amountMl: 250)
        default: nil
        }
    }

    /// `-HBHeat <°C>` (par exemple `31` ou `33.5`) : remplace la maximale du
    /// jour lue par WeatherKit, pour essayer la plaque Chaleur sur un vrai
    /// iPhone (31 °C : +25 cl ; 33 °C : +50 cl). Lu au lancement par
    /// `xcrun devicectl device process launch … -- -HBHeat 31`.
    static func heatCelsius(arguments: [String]) -> Double? {
        guard let raw = DashboardDebug.value(after: "-HBHeat", in: arguments),
              let celsius = Double(raw.replacingOccurrences(of: ",", with: ".")), celsius.isFinite
        else { return nil }
        return celsius
    }
}

extension SanteDebug {
    /// `-HBChallenge <id>:<jour>` : défi en cours au jour 1 à 7, les jours
    /// précédents validés ; jour 0 : prévu, il commence demain.
    /// `-HBChallenge end:<n>` : bilan de « Un verre au réveil » avec `n`
    /// jours validés sur 7, les autres neutres.
    static func challengeProgress(arguments: [String], now: Date, calendar: Calendar) -> ChallengeProgress? {
        guard let value = DashboardDebug.value(after: "-HBChallenge", in: arguments) else { return nil }
        let parts = value.split(separator: ":").map(String.init)
        guard parts.count == 2, let number = Int(parts[1]) else { return nil }
        let today = calendar.startOfDay(for: now)
        if parts[0] == "end" {
            guard (0...Challenge.length).contains(number),
                  let start = calendar.date(byAdding: .day, value: -Challenge.length, to: today) else { return nil }
            let days = (0..<Challenge.length).map { $0 < number ? ChallengeDayState.done : .missed }
            return ChallengeProgress(id: .wakeGlass, start: start, days: days, phase: .summary)
        }
        guard let id = ChallengeID(rawValue: parts[0]), (0...Challenge.length).contains(number) else { return nil }
        if number == 0 {
            guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) else { return nil }
            return ChallengeProgress(id: id, start: tomorrow, days: Array(repeating: .future, count: Challenge.length),
                                     phase: .scheduled)
        }
        guard let start = calendar.date(byAdding: .day, value: 1 - number, to: today) else { return nil }
        let days = (0..<Challenge.length).map { index -> ChallengeDayState in
            index < number - 1 ? .done : (index == number - 1 ? .open : .future)
        }
        return ChallengeProgress(id: id, start: start, days: days, phase: .running(dayIndex: number - 1))
    }
}

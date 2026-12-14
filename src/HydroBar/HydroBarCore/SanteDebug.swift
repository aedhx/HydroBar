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
}

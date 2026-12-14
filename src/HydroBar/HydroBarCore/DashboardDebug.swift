//
//  DashboardDebug.swift
//  HydroBar
//
//  Arguments de lancement des captures de recette du tableau de bord
//  (spec § 5). Lus dans `ProcessInfo.arguments` et non dans UserDefaults :
//  le domaine des arguments prendrait le « -3 » de `-HBDayDetail -3` pour
//  un nouveau drapeau. Les appels sont sous `#if DEBUG` ; l'analyse, pure,
//  est testée.
//

import Foundation

enum DashboardDebug {

    /// La valeur qui suit `flag`, s'il y en a une.
    static func value(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }

    /// `-HBPage dashboard`, ou `-HBScreen stats` (qui ouvrait la feuille
    /// Statistiques, disparue).
    static func opensDashboard(arguments: [String]) -> Bool {
        value(after: "-HBPage", in: arguments) == "dashboard"
            || value(after: "-HBScreen", in: arguments) == "stats"
    }

    /// `-HBDayDetail -3` : le jour d'il y a 3 jours (0 : aujourd'hui). Un
    /// nombre sans signe compte aussi en arrière.
    static func dayOffset(arguments: [String]) -> Int? {
        value(after: "-HBDayDetail", in: arguments).flatMap { Int($0) }.map { -abs($0) }
    }

    static func query(arguments: [String]) -> DashboardQuery? {
        value(after: "-HBDashboard", in: arguments).flatMap(query(parsing:))
    }

    /// `period=quarter;drinks=coffee,tea;days=weekdays`. `days` accepte
    /// `all`, `weekdays`, `weekend` ou des numéros (`1,7`, 1 = dimanche).
    /// Une clé ou une période inconnue est ignorée ; sans aucune clé
    /// comprise, `nil`.
    static func query(parsing text: String) -> DashboardQuery? {
        var period = DashboardPeriod.month
        var drinks = Set<String>()
        var days = Set<Int>()
        var understood = false
        for pair in text.split(separator: ";") {
            let parts = pair.split(separator: "=", maxSplits: 1)
                .map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 2 else { continue }
            switch parts[0] {
            case "period":
                guard let value = DashboardPeriod(rawValue: parts[1]) else { continue }
                period = value
            case "drinks":
                drinks = Set(parts[1].split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) })
            case "days":
                switch parts[1] {
                case "all": days = []
                case "weekdays": days = DashboardQuery.workdays
                case "weekend": days = DashboardQuery.weekend
                default: days = Set(parts[1].split(separator: ",").compactMap { Int($0) })
                }
            default:
                continue
            }
            understood = true
        }
        return understood ? DashboardQuery(period: period, drinkIDs: drinks, weekdays: days) : nil
    }
}

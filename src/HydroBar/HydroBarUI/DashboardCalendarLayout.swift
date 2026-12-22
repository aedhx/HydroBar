//
//  DashboardCalendarLayout.swift
//  HydroBar
//
//  La géométrie du calendrier, sans SwiftUI, pour la tester : remplissage
//  de chaque case, semaines rangées selon le premier jour de la semaine de
//  l'utilisateur, noms des mois des grilles longues, taille des cases.
//

import Foundation

/// Remplissage d'une case ; chaque plateforme en tire sa couleur.
enum DashboardCellFill: Equatable {
    /// Jour retiré par le filtre de jours : estompé.
    case excluded
    /// Aucune prise.
    case empty
    /// Part de l'objectif (ou du plus gros jour, sans objectif), entre 0 et 1.
    case partial(Double)
    /// Objectif atteint.
    case goal
    /// 150 % de l'objectif ou plus.
    case beyond
}

/// Nom de mois au-dessus d'une colonne de semaines.
struct DashboardMonthLabel: Equatable {
    let column: Int
    /// Premier jour du mois.
    let month: Date
}

/// Nom de mois posé : abscisse (en points) depuis le bord gauche de la grille.
struct DashboardPlacedMonthLabel: Equatable {
    let month: Date
    let x: CGFloat
}

enum DashboardCalendarLayout {

    static func fill(for day: DashboardDay, goalMetricsAvailable: Bool, maxMl: Double) -> DashboardCellFill {
        guard day.isIncluded else { return .excluded }
        guard day.hydratedMl > 0 else { return .empty }
        guard goalMetricsAvailable else {
            return .partial(maxMl > 0 ? min(day.hydratedMl / maxMl, 1) : 0)
        }
        let ratio = day.goalMl > 0 ? day.hydratedMl / day.goalMl : 0
        if GoalReach.isReached(ratio: ratio, share: 1.5) { return .beyond }
        if GoalReach.isReached(ratio: ratio) { return .goal }
        return .partial(ratio)
    }

    /// Les jours (consécutifs) rangés en semaines de 7 cases, la première
    /// étant `calendar.firstWeekday`. `nil` : hors période.
    static func weeks(of days: [DashboardDay], calendar: Calendar) -> [[DashboardDay?]] {
        guard let first = days.first else { return [] }
        let leading = (calendar.component(.weekday, from: first.date) - calendar.firstWeekday + 7) % 7
        var slots: [DashboardDay?] = Array(repeating: nil, count: leading)
        slots.append(contentsOf: days.map { Optional($0) })
        slots.append(contentsOf: Array(repeating: nil, count: (7 - slots.count % 7) % 7))
        return stride(from: 0, to: slots.count, by: 7).map { Array(slots[$0..<$0 + 7]) }
    }

    /// Un nom de mois sur la colonne qui contient son premier jour ; la
    /// première colonne porte son mois. Deux noms trop proches (moins de
    /// `minimumGap` colonnes) : le plus ancien s'efface.
    static func monthLabels(for weeks: [[DashboardDay?]], calendar: Calendar,
                            minimumGap: Int) -> [DashboardMonthLabel] {
        var labels: [DashboardMonthLabel] = []
        for (column, week) in weeks.enumerated() {
            let days = week.compactMap { $0 }
            let firstOfMonth = days.first { calendar.component(.day, from: $0.date) == 1 }
            guard let anchor = firstOfMonth ?? (column == 0 ? days.first : nil),
                  let month = calendar.dateInterval(of: .month, for: anchor.date)?.start
            else { continue }
            if let last = labels.last, column - last.column < minimumGap {
                labels.removeLast()
            }
            labels.append(DashboardMonthLabel(column: column, month: month))
        }
        return labels
    }

    /// Pose les noms de mois sans chevauchement ni débordement. Chaque nom
    /// part de sa colonne (`pitch` points par colonne), décalé vers la gauche
    /// s'il sortirait de `totalWidth`. On part du plus récent : quand deux
    /// noms se toucheraient (moins de `spacing` points entre eux), le plus
    /// ancien s'efface.
    static func placeMonthLabels(_ labels: [DashboardMonthLabel], pitch: CGFloat, totalWidth: CGFloat,
                                 spacing: CGFloat, width: (DashboardMonthLabel) -> CGFloat)
        -> [DashboardPlacedMonthLabel] {
        var placed: [DashboardPlacedMonthLabel] = []
        var nextX = CGFloat.infinity
        for label in labels.reversed() {
            let labelWidth = width(label)
            let x = max(0, min(CGFloat(label.column) * pitch, totalWidth - labelWidth))
            guard x + labelWidth + spacing <= nextX else { continue }
            placed.append(DashboardPlacedMonthLabel(month: label.month, x: x))
            nextX = x
        }
        return placed.reversed()
    }

    /// Côté d'une case pour `columns` colonnes dans `width`, sans dépasser
    /// `maximum`.
    static func cellSide(width: CGFloat, columns: Int, spacing: CGFloat, maximum: CGFloat) -> CGFloat {
        guard columns > 0, width > 0 else { return 0 }
        let side = (width - spacing * CGFloat(columns - 1)) / CGFloat(columns)
        return max(0, min(maximum, side))
    }
}

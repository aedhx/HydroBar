//
//  MonthDrops.swift
//  HydroBarCore
//
//  Le calendrier de gouttes du bilan du mois (spec Cartes en feutrine § 1.4) :
//  une goutte par jour écoulé, rangée sous son jour de semaine. Les jours à
//  venir n'y sont pas. Cases et places sont dans le repère des cartes. Pur.
//

import Foundation

struct MonthDrops: Equatable {
    enum Level: Equatable {
        /// Aucune prise.
        case empty
        /// Part de l'objectif, entre 0 et 1 exclus.
        case partial(Double)
        case reached
    }

    struct Drop: Equatable, Identifiable {
        let day: Int
        let row: Int
        let column: Int
        let level: Level
        var id: Int { day }
    }

    /// Semaines du mois entier : le calendrier ne bouge pas d'un jour à l'autre.
    let rowCount: Int
    let drops: [Drop]

    /// - Parameter month: une date quelconque du mois.
    static func make(month: Date, history: [HistoryEntry], today: HydrationStats.Today, calendar: Calendar) -> MonthDrops {
        guard let first = calendar.dateInterval(of: .month, for: month)?.start,
              let dayCount = calendar.range(of: .day, in: .month, for: first)?.count
        else { return MonthDrops(rowCount: 0, drops: []) }
        let leading = (calendar.component(.weekday, from: first) - calendar.firstWeekday + 7) % 7
        let todayStart = calendar.startOfDay(for: today.date)
        var byDay: [Date: HistoryEntry] = [:]
        for entry in history where calendar.isDate(entry.date, equalTo: first, toGranularity: .month) {
            byDay[calendar.startOfDay(for: entry.date)] = entry
        }

        let drops = (0..<dayCount).compactMap { offset -> Drop? in
            guard let date = DayMath.day(offset, after: first, calendar: calendar), date <= todayStart else { return nil }
            let share: Double
            if date == todayStart {
                // La journée en cours fait foi plutôt que son entrée d'historique.
                share = FeltWaves.share(amountMl: today.amountMl, targetMl: today.targetMl)
            } else if let entry = byDay[date] {
                share = FeltWaves.share(amountMl: entry.amountMl, targetMl: entry.targetMl)
            } else {
                share = 0
            }
            let level: Level = share <= 0 ? .empty : (share >= 1 ? .reached : .partial(share))
            return Drop(day: offset + 1, row: (leading + offset) / 7, column: (leading + offset) % 7, level: level)
        }
        return MonthDrops(rowCount: (leading + dayCount + 6) / 7, drops: drops)
    }

    // MARK: - Places

    private static let top = 240.0
    private static let height = 620.0
    private static let widestPitch = 124.0
    private static let firstColumn = 122.0
    private static let columnPitch = 139.0

    /// Hauteur d'une semaine : six semaines se serrent, rien n'est rogné.
    var rowPitch: Double { min(Self.widestPitch, Self.height / Double(max(rowCount, 1))) }

    /// Rayon du ventre d'une goutte, haute de 2,75 rayons.
    var radius: Double { rowPitch * 0.335 }

    /// Le cadre d'une goutte.
    func frame(of drop: Drop) -> CardRect {
        let height = radius * 2.75
        return CardRect(x: Self.firstColumn + Double(drop.column) * Self.columnPitch - radius,
                      y: Self.top + (Double(drop.row) + 0.5) * rowPitch - height / 2,
                      width: radius * 2, height: height)
    }

    /// La goutte de l'icône, en bas à droite, à la place des derniers jours de
    /// la dernière semaine. `nil` quand ces jours sont dessinés.
    var mascotFrame: CardRect? {
        let height = 410.0
        let y = Self.top + Double(max(rowCount, 5) - 1) * rowPitch + 8
        let frame = CardRect(x: 752, y: y, width: height * MilestoneScene.mascotAspect, height: height)
        return drops.contains { self.frame(of: $0).intersects(frame) } ? nil : frame
    }
}

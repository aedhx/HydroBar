//
//  CardExport.swift
//  HydroBariOS
//
//  Debug : `-HBCards export` écrit chaque carte de partage en PNG dans
//  Documents/cards, avec les polices de l'iPhone, pour la relecture à l'œil
//  (docs/TESTFLIGHT_IOS.md § 19), et le temps de rendu de chacune dans la
//  console. Absent de Release.
//

#if DEBUG
import SwiftUI
import UIKit

@MainActor
enum CardExport {
    static func runIfAsked(manager: HydrationManager) {
        guard UserDefaults.standard.string(forKey: "HBCards") == "export",
              let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let folder = documents.appendingPathComponent("cards", isDirectory: true)
        try? FileManager.default.removeItem(at: folder)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        func write(_ card: some View, _ name: String) {
            let start = ContinuousClock.now
            let image = FeltCardRenderer.image(card)
            print("[cards] \(name) : \(ContinuousClock.now - start)")
            guard let image, let data = UIImage(cgImage: image).pngData() else { return }
            try? data.write(to: folder.appendingPathComponent("\(name).png"))
        }
        for milestone in Milestone.allCases {
            write(MilestoneCard(milestone: milestone, shares: manager.weekShares()), "milestone-\(milestone.numeralAsset)")
        }
        write(MilestoneCard(milestone: .days365, shares: []), "milestone-empty-week")
        if let month = manager.monthlySummaries.last {
            let recap = manager.monthlyRecap(month)
            write(MonthlyRecapCard(recap: recap), "month")
            write(MonthlyRecapCard(recap: allLevels(like: recap)), "month-all-levels")
        }
        print("[cards] \(folder.path)")
    }

    /// Les mêmes textes, sauf la ligne d'objectif, sur un mois passé entier, avec des jours vides, en
    /// partie et à l'objectif : les journaux de démonstration n'atteignent
    /// jamais l'objectif.
    private static func allLevels(like recap: MonthlyRecap) -> MonthlyRecap {
        let calendar = Calendar.current
        let now = Date()
        let month = calendar.date(byAdding: .month, value: -1, to: now) ?? now
        let first = calendar.dateInterval(of: .month, for: month)?.start ?? month
        let history = (0..<31).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: first).map {
                HistoryEntry(date: $0, amountMl: offset % 10 == 9 ? 0 : Double(600 + offset * 370 % 1600), targetMl: 2000)
            }
        }
        let today = HydrationStats.Today(date: now, amountMl: 0, targetMl: 2000)
        let goalLine = HydrationStats.monthlySummaries(history: history, today: today, months: 2, calendar: calendar)
            .first { calendar.isDate($0.month, equalTo: first, toGranularity: .month) }
            .flatMap { MonthlyRecap.goalLine(goalDays: $0.goalDays, trackedDays: $0.trackedDays) }
        return MonthlyRecap(monthName: MonthlyRecap.monthName(month),
                            drops: .make(month: month, history: history, today: today, calendar: calendar),
                            average: recap.average, averageCaption: recap.averageCaption, goalLine: goalLine,
                            drinksLines: recap.drinksLines, streakLine: recap.streakLine)
    }
}
#endif

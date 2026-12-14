//
//  DashboardFigures.swift
//  HydroBar
//
//  Chiffres clés du tableau de bord (spec § 4.2) : la moyenne par jour et sa
//  comparaison, le total, et les jours où l'objectif est atteint quand
//  l'objectif a un sens (aucun filtre de boisson).
//

import SwiftUI

struct DashboardFigures: View {
    @ObservedObject var manager: HydrationManager
    let snapshot: DashboardSnapshot

    var body: some View {
        let totals = snapshot.totals
        let delta = snapshot.comparison.averageDailyDeltaPercent
        VStack(spacing: Theme.Spacing.tile) {
            KPICardView(title: String(localized: "Average", comment: "KPI card title for daily average"),
                        value: number(totals.averageDailyMl),
                        unit: manager.selectedUnit.symbol,
                        icon: "chart.line.uptrend.xyaxis",
                        detail: DashboardText.comparison(deltaPercent: delta),
                        detailIsRise: (delta ?? 0) > 0)

            HStack(spacing: Theme.Spacing.tile) {
                KPICardView(title: String(localized: "Total", comment: "Dashboard KPI: total counted over the period"),
                            value: number(totals.totalMl),
                            unit: manager.selectedUnit.symbol,
                            icon: "drop.fill")
                if snapshot.goalMetricsAvailable {
                    KPICardView(title: String(localized: "Goal Reached",
                                              comment: "Dashboard KPI: days the goal was reached"),
                                value: String(format: String(localized: "%@ / %@"),
                                              totals.goalDays.formatted(), totals.eligibleDays.formatted()),
                                unit: "",
                                icon: "checkmark.seal.fill")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func number(_ ml: Double) -> String {
        manager.selectedUnit.formattedNumber(ml: ml)
    }
}

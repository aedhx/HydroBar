//
//  StreakKPIs.swift
//  HydroBar
//
//  La série dans les statistiques : série, record, total, réserve de grâce,
//  et la pause en cours avec « Reprendre maintenant ». Remplace l'ancien
//  « Current streak 🔥 / You're unstoppable! ».
//

import SwiftUI

struct StreakKPIs: View {
    @ObservedObject var manager: HydrationManager

    private var status: StreakStatus { manager.streakStatus }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Même grille que StatsHeaderView.
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: Theme.Spacing.tile),
                GridItem(.flexible(), spacing: Theme.Spacing.tile)
            ], spacing: Theme.Spacing.tile) {
                KPICardView(title: String(localized: "Streak", comment: "Streak title: section, sheet or KPI label"),
                            value: "\(status.current)",
                            unit: String(localized: "days", comment: "Unit after a day count"),
                            icon: "drop.fill")
                KPICardView(title: String(localized: "Record", comment: "Statistics KPI: best streak"),
                            value: "\(status.best)",
                            unit: String(localized: "days", comment: "Unit after a day count"),
                            icon: "rosette")
                KPICardView(title: String(localized: "Regular days", comment: "Statistics KPI: total regular days"),
                            value: "\(status.totalRegularDays)",
                            unit: String(localized: "total", comment: "Unit after a cumulative count"),
                            icon: "calendar")
            }
            Text(String(localized: "Grace days: \(status.graceBank) of \(StreakEngine.maxGrace)",
                        comment: "Grace days left in reserve"))
                .font(captionFont)
                .foregroundStyle(Theme.label2)
            if let pause = status.activePause {
                HStack {
                    Text(verbatim: StreakText.pausedUntil(pause))
                        .font(captionFont)
                        .foregroundStyle(Theme.label2)
                    Spacer()
                    Button(String(localized: "Resume now", comment: "Ends the streak pause today")) {
                        manager.resumeStreak()
                    }
                    .font(captionFont)
                    #if os(macOS)
                    .popoverButton()
                    #endif
                }
            }
        }
    }

    private var captionFont: Font {
        #if os(iOS)
        StatsFont.caption
        #else
        Theme.Font.caption
        #endif
    }
}

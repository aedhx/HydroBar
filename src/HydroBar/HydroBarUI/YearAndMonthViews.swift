//
//  YearAndMonthViews.swift
//  HydroBar
//
//  Vue sur l'année (moyenne quotidienne de chaque mois) et bilan du mois,
//  partageable en image. Possibles depuis que l'historique n'est plus tronqué
//  à 30 jours.
//

import SwiftUI
import Charts
#if os(macOS)
import AppKit
#endif

// MARK: - Année

struct YearChartView: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        let months = manager.monthlySummaries
        let goal = manager.selectedUnit.fromMl(manager.defaultTargetMl)

        if months.allSatisfy({ $0.trackedDays == 0 }) {
            StatsEmptyState(systemImage: "calendar",
                            message: Text("Your year will fill in as you log.", comment: "Year chart empty state"))
        } else {
            Chart {
                ForEach(months) { month in
                    BarMark(
                        x: .value("Month", month.month, unit: .month),
                        y: .value("Average", manager.selectedUnit.fromMl(month.averageMl))
                    )
                    .foregroundStyle(month.averageMl >= manager.defaultTargetMl ? Theme.goal : Theme.water)
                    .cornerRadius(3)
                }
                // L'objectif en pointillés : chaque barre se lit par rapport à lui.
                RuleMark(y: .value("Goal", goal))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .foregroundStyle(Color.secondary)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .month)) { value in
                    // Centré sous la barre, comme les jours de la semaine.
                    AxisValueLabel(centered: true) {
                        if let date = value.as(Date.self) {
                            Text(date.formatted(.dateTime.month(.narrow)))
                                #if os(iOS)
                                .font(StatsFont.footnote)
                                #else
                                .font(Theme.Font.footnote)
                                #endif
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in
                    AxisGridLine().foregroundStyle(Color.secondary.opacity(0.2))
                }
            }
            .frame(height: 110)
            .accessibilityElement()
            .accessibilityLabel(Text("Average daily intake for each of the last 12 months",
                                     comment: "VoiceOver label of the year chart"))
        }
    }
}

// MARK: - Bilan du mois

struct MonthlyRecapView: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        if let month = manager.monthlySummaries.last, month.trackedDays > 0 {
            let card = MonthlyRecapCard(summary: month,
                                        streak: manager.currentStreak,
                                        format: manager.displayValue(for:))
            VStack(alignment: .leading, spacing: Theme.Spacing.title) {
                card
                    .frame(maxWidth: .infinity)
                    #if os(iOS)
                    .shadow(color: .black.opacity(0.14), radius: 25, y: 24)
                    #endif

                HStack(spacing: Theme.Spacing.title) {
                    #if os(macOS)
                    if let image = render(card) {
                        ShareLink(item: Image(nsImage: image),
                                  preview: SharePreview(String(localized: "My month with HydroBar",
                                                               comment: "Share preview title of the monthly recap"),
                                                        image: Image(nsImage: image))) {
                            Label(String(localized: "Share", comment: "Share the monthly recap image"),
                                  systemImage: "square.and.arrow.up")
                        }
                        Button {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.writeObjects([image])
                        } label: {
                            Label(String(localized: "Copy Image", comment: "Copy the monthly recap image"),
                                  systemImage: "doc.on.doc")
                        }
                    }
                    #else
                    if let image = render(card) {
                        ShareLink(item: Image(uiImage: image),
                                  preview: SharePreview(String(localized: "My month with HydroBar",
                                                               comment: "Share preview title of the monthly recap"),
                                                        image: Image(uiImage: image))) {
                            Label(String(localized: "Share", comment: "Share the monthly recap image"),
                                  systemImage: "square.and.arrow.up")
                        }
                    }
                    #endif
                }
                .controlSize(.small)
                #if os(iOS)
                .tint(Brand.labelOnDark)
                #endif
            }
        }
    }

    /// Rendu en image, à deux fois la résolution pour un partage net.
    #if os(macOS)
    @MainActor
    private func render(_ card: MonthlyRecapCard) -> NSImage? {
        let renderer = ImageRenderer(content: card.frame(width: 300))
        renderer.scale = 2
        return renderer.nsImage
    }
    #else
    @MainActor
    private func render(_ card: MonthlyRecapCard) -> UIImage? {
        let renderer = ImageRenderer(content: card.frame(width: 300))
        renderer.scale = 3
        return renderer.uiImage
    }
    #endif
}

/// La carte elle-même : pensée pour être partagée, donc lisible seule.
struct MonthlyRecapCard: View {
    let summary: HydrationStats.MonthSummary
    let streak: Int
    let format: (Double) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("HydroBar", systemImage: "drop.fill")
                    #if os(iOS)
                    .font(StatsFont.calloutEmphasis)
                    #else
                    .font(Theme.Font.calloutEmphasis)
                    #endif
                Spacer()
                Text(summary.month.formatted(.dateTime.month(.wide).year()))
                    #if os(iOS)
                    .font(StatsFont.calloutMedium)
                    #else
                    .font(Theme.Font.calloutMedium)
                    #endif
            }
            .opacity(0.9)

            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: format(summary.averageMl))
                    #if os(iOS)
                    .font(BrandFonts.display(26, weight: .bold, relativeTo: .title))
                    .monospacedDigit()
                    #else
                    .font(Theme.Font.kpiValue)
                    #endif
                Text("a day on average", comment: "Monthly recap: under the average amount")
                    #if os(iOS)
                    .font(StatsFont.caption)
                    #else
                    .font(Theme.Font.caption)
                    #endif
                    .opacity(0.85)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(String(format: String(localized: "Goal reached %lld of %lld days",
                                           comment: "Monthly recap; goal days out of tracked days"),
                            summary.goalDays, summary.trackedDays))
                if let best = summary.bestDay {
                    Text(String(format: String(localized: "Best day: %@, %@",
                                               comment: "Monthly recap; %1$@ is a date, %2$@ an amount"),
                                best.date.formatted(.dateTime.day().month(.abbreviated)),
                                format(best.amountMl)))
                }
                if streak > 1 {
                    Text(String(format: String(localized: "Current streak: %lld days.",
                                               comment: "Weekly summary streak; %lld is the streak length"),
                                streak))
                }
            }
            #if os(iOS)
            .font(StatsFont.callout)
            #else
            .font(Theme.Font.callout)
            #endif
        }
        .foregroundColor(.white)
        .padding(16)
        #if os(iOS)
        .background(
            LinearGradient(colors: [Brand.recapDeep, Brand.recapBright],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        #else
        .background(
            LinearGradient(colors: [Theme.water, Theme.waterLight],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        #endif
    }
}

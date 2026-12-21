//
//  YearAndMonthViews.swift
//  HydroBar
//
//  Bilan du mois, partageable en image. La vue sur l'année est devenue la
//  carte Volume du tableau de bord, sur 1 an.
//

import SwiftUI
#if os(macOS)
import AppKit
#endif

// MARK: - Bilan du mois

struct MonthlyRecapView: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        if let month = manager.monthlySummaries.last, month.trackedDays > 0 {
            let card = MonthlyRecapCard(summary: month,
                                        streak: manager.showStreak ? manager.currentStreak : 0,
                                        drinks: drinkLine(month: month.month),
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

    /// « Eau 80 % · Café 15 % · Thé 5 % » en part comptée, `nil` si le mois
    /// n'a vu que de l'eau (même règle que la carte « Boissons »).
    private func drinkLine(month: Date) -> String? {
        let slices = DrinkBreakdown.slices(month: month, events: manager.log.events, calendar: .current)
        let parts = DrinkBreakdown.shareParts(slices)
        guard !parts.isEmpty else { return nil }
        return parts.map { part in
            let name = part.drinkID.map { manager.drinkName(manager.drink(withID: $0)) }
                ?? String(localized: "Others", comment: "Monthly recap drinks line: the drinks beyond the first three")
            // Nom puis part, dans toutes les langues : « Café 15 % ».
            return name + " " + DrinkBreakdown.percentText(part.percent)
        }
        .joined(separator: " · ")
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
    /// La ligne des boissons, seulement si le mois n'est pas que de l'eau.
    var drinks: String?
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
                Text(String(localized: "Goal reached \(summary.goalDays) of \(summary.trackedDays) days",
                            comment: "Monthly recap; goal days out of tracked days"))
                if let best = summary.bestDay {
                    Text(String(format: String(localized: "Best day: %@, %@",
                                               comment: "Monthly recap; %1$@ is a date, %2$@ an amount"),
                                best.date.formatted(.dateTime.day().month(.abbreviated)),
                                format(best.amountMl)))
                }
                if let drinks {
                    Text(verbatim: drinks)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if streak > 1 {
                    Text(String(localized: "Current streak: \(streak) days.",
                                comment: "Weekly summary streak; the number is the streak length"))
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
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        #else
        .background(
            LinearGradient(colors: [Theme.water, Theme.waterLight],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card))
        #endif
    }
}

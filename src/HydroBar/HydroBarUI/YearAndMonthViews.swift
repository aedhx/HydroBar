//
//  YearAndMonthViews.swift
//  HydroBar
//
//  Bilan du mois dans le tableau de bord : l'aperçu est l'image partagée
//  elle-même (`MonthlyRecapCard`), rendue une fois par changement. Le meilleur
//  jour, qui n'est plus sur la carte, se lit dessous. La vue sur l'année est
//  devenue la carte Volume du tableau de bord, sur 1 an.
//

import SwiftUI
#if os(macOS)
import AppKit
#endif

// MARK: - Bilan du mois

struct MonthlyRecapView: View {
    @ObservedObject var manager: HydrationManager
    /// La dernière image, avec le bilan qu'elle montre : le bilan affiché peut
    /// avoir changé depuis.
    @State private var rendered: (recap: MonthlyRecap, image: CGImage)?

    var body: some View {
        if let month = manager.monthlySummaries.last, month.trackedDays > 0 {
            let recap = manager.monthlyRecap(month)
            VStack(alignment: .leading, spacing: Theme.Spacing.title) {
                preview(recap)
                if let best = month.bestDay { bestDay(best) }
                if let rendered {
                    HStack(spacing: Theme.Spacing.title) { actions(rendered.image) }
                        .controlSize(.small)
                        // Jamais partager une image en retard sur le bilan.
                        .disabled(rendered.recap != recap)
                        #if os(iOS)
                        .tint(Brand.labelOnDark)
                        #endif
                }
            }
            .task(id: recap) { await render(recap) }
        }
    }

    /// Lue d'un bloc par VoiceOver : le mois, la moyenne, les jours atteints s'il y en a.
    private func preview(_ recap: MonthlyRecap) -> some View {
        #if os(iOS)
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        #else
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.card)
        #endif
        return Group {
            if let image = rendered?.image {
                Image(decorative: image, scale: 1).resizable().interpolation(.high)
            } else {
                FeltColor.yellow
            }
        }
        .aspectRatio(FeltCard.width / FeltCard.height, contentMode: .fit)
        .clipShape(shape)
        .frame(maxWidth: .infinity)
        #if os(iOS)
        .shadow(color: .black.opacity(0.14), radius: 25, y: 24)
        #endif
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: recap.spoken))
        .accessibilityAddTraits(.isImage)
    }

    private func bestDay(_ best: HistoryEntry) -> some View {
        Text(String(format: String(localized: "Best day: %@, %@",
                                   comment: "Monthly recap; %1$@ is a date, %2$@ an amount"),
                    best.date.formatted(.dateTime.day().month(.abbreviated)),
                    manager.displayValue(for: best.amountMl)))
            #if os(iOS)
            .font(StatsFont.callout)
            .foregroundStyle(Brand.labelOnSky2)
            #else
            .font(Theme.Font.callout)
            .foregroundStyle(Theme.label2)
            #endif
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func actions(_ card: CGImage) -> some View {
        let image = Image(decorative: card, scale: 1)
        ShareLink(item: image,
                  preview: SharePreview(String(localized: "My month with HydroBar",
                                               comment: "Share preview title of the monthly recap"),
                                        image: image)) {
            Label(String(localized: "Share", comment: "Share the monthly recap image"),
                  systemImage: "square.and.arrow.up")
        }
        #if os(macOS)
        .popoverButton()
        #endif
        #if os(macOS)
        Button {
            // 540 × 675 points à deux pixels par point : l'image garde ses 1 080 × 1 350 pixels.
            let copy = NSImage(cgImage: card, size: NSSize(width: card.width / 2, height: card.height / 2))
            NSPasteboard.general.clearContents()
            NSPasteboard.general.writeObjects([copy])
        } label: {
            Label(String(localized: "Copy Image", comment: "Copy the monthly recap image"),
                  systemImage: "doc.on.doc")
        }
        .popoverButton()
        #endif
    }

    /// La première image vient tout de suite ; les suivantes attendent que le
    /// total se pose (« Maintenir pour ajouter » le change 20 fois par seconde).
    /// Rien à refaire si le bilan est déjà celui de l'image.
    private func render(_ recap: MonthlyRecap) async {
        guard rendered?.recap != recap else { return }
        if rendered != nil {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
        }
        guard let image = FeltCardRenderer.image(MonthlyRecapCard(recap: recap)) else { return }
        rendered = (recap, image)
    }
}

extension HydrationManager {
    /// Ce que dit la carte du mois : textes traduits, montants dans l'unité choisie.
    func monthlyRecap(_ summary: HydrationStats.MonthSummary) -> MonthlyRecap {
        MonthlyRecap(
            monthName: MonthlyRecap.monthName(summary.month),
            drops: MonthDrops.make(month: summary.month, history: historyEntries, today: todayForStats, calendar: .current),
            average: displayValue(for: summary.averageMl),
            averageCaption: String(localized: "a day on average", comment: "Monthly recap: under the average amount"),
            goalLine: MonthlyRecap.goalLine(goalDays: summary.goalDays, trackedDays: summary.trackedDays),
            drinksLines: recapDrinksLines(month: summary.month),
            streakLine: showStreak && currentStreak > 1
                ? String(localized: "Current streak: \(currentStreak) days.",
                         comment: "Weekly summary streak; the number is the streak length")
                : nil)
    }

    /// En part comptée ; vide si le mois n'a vu que de l'eau (même règle que
    /// la carte « Boissons »).
    private func recapDrinksLines(month: Date) -> [String] {
        let slices = DrinkBreakdown.slices(month: month, events: log.events, calendar: .current)
        return MonthlyRecap.drinksLines(DrinkBreakdown.shareParts(slices)) { drinkID in
            drinkID.map { drinkName(drink(withID: $0)) }
                ?? String(localized: "Others", comment: "Monthly recap drinks line: the drinks beyond the first three")
        }
    }
}

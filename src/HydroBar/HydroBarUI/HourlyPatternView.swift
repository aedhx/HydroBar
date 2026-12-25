//
//  HourlyPatternView.swift
//  HydroBar
//
//  « Quand je bois » : moyenne par heure sur la période du tableau de bord, et le plus long creux
//  de la plage active. Impossible avant le journal d'événements (F5), qui
//  enregistre l'heure de chaque prise.
//

import SwiftUI
import Charts

/// Des valeurs, pas le manager (revue finale, I-1).
struct HourlyPatternView: View, Equatable {
    /// Moyenne par heure sur la période et les filtres du tableau de bord.
    let pattern: HydrationStats.HourlyPattern
    let unit: AppUnit
    /// Plage active des réglages : borne la recherche du plus long creux.
    let activeStartHour: Int
    let activeEndHour: Int
    @State private var hoveredHour: Int?
    #if os(macOS)
    private let tones = ThemedTones()
    private var barColor: Color { tones(Theme.water, \.barWater) }
    #else
    private var barColor: Color { Theme.water }
    #endif

    /// En dessous, la moyenne ne dit encore rien.
    private static let minimumDays = 3

    var body: some View {
        let data = pattern

        VStack(alignment: .leading, spacing: Theme.Spacing.title) {
            if data.dayCount < Self.minimumDays {
                StatsEmptyState(systemImage: "clock",
                                message: Text("Log a few days to see when you drink.",
                                              comment: "Hourly pattern empty state"))
            } else {
                insight(for: data.averages)
                chart(for: data.averages)
            }
        }
    }

    // MARK: Phrase de synthèse

    @ViewBuilder
    private func insight(for averages: [Double]) -> some View {
        if let stretch = HydrationStats.quietestStretch(averages: averages,
                                                        activeStartHour: activeStartHour,
                                                        activeEndHour: activeEndHour) {
            Label {
                Text(String(format: String(localized: "Your longest dry spell: %@ – %@.",
                                           comment: "Hourly pattern insight; %@ are times of day"),
                            hourLabel(stretch.start), hourLabel(stretch.end)))
            } icon: {
                Image(systemName: "hourglass")
            }
            #if os(iOS)
            .font(StatsFont.callout)
            #else
            .font(Theme.Font.callout)
            #endif
            .foregroundStyle(Theme.label2)
        }
    }

    // MARK: Graphique

    private func chart(for averages: [Double]) -> some View {
        Chart {
            ForEach(0..<24, id: \.self) { hour in
                BarMark(
                    x: .value("Hour", hour),
                    y: .value("Average", unit.fromMl(averages[hour]))
                )
                .foregroundStyle(barColor.opacity(hoveredHour == nil || hoveredHour == hour ? 0.85 : 0.4))
                .cornerRadius(2)
            }
        }
        // Une demi-colonne de retrait de chaque côté (280 pt / 24 h / 2) : les
        // barres de 0 h et de 23 h, centrées sur les bords du tracé, débordaient
        // de moitié sur la marge.
        .chartXScale(range: .plotDimension(padding: 6))
        .chartXAxis {
            AxisMarks(values: [0, 6, 12, 18]) { value in
                AxisValueLabel {
                    if let hour = value.as(Int.self) {
                        #if os(iOS)
                        Text(hourLabel(hour)).font(StatsFont.footnote)
                        #else
                        Text(hourLabel(hour)).font(Theme.Font.footnote)
                        #endif
                    }
                }
                .foregroundStyle(Theme.label2)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in
                AxisGridLine().foregroundStyle(Theme.label2.opacity(0.2))
            }
        }
        .chartOverlay { proxy in
            GeometryReader { _ in
                Rectangle()
                    .fill(Color.clear)
                    .contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let location):
                            if let hour = proxy.value(atX: location.x, as: Int.self) {
                                hoveredHour = min(max(hour, 0), 23)
                            }
                        case .ended:
                            hoveredHour = nil
                        }
                    }
            }
        }
        .overlay(alignment: .topTrailing) {
            if let hour = hoveredHour {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(verbatim: unit.format(ml: averages[hour]))
                        #if os(iOS)
                        .font(StatsFont.calloutEmphasis)
                        #else
                        .font(Theme.Font.calloutEmphasis)
                        #endif
                    Text(String(format: String(localized: "on average around %@",
                                               comment: "Hourly pattern tooltip; %@ is a time of day"),
                                hourLabel(hour)))
                        #if os(iOS)
                        .font(StatsFont.footnote)
                        #else
                        .font(Theme.Font.footnote)
                        #endif
                        .foregroundStyle(Theme.label2)
                }
                .statsTooltip()
            }
        }
        .frame(height: 110)
        .accessibilityElement()
        .accessibilityLabel(Text("Average intake by hour of the day",
                                 comment: "VoiceOver label of the hourly pattern chart"))
        .accessibilityValue(Text(accessibilitySummary(averages)))
    }

    // MARK: Utilitaires

    /// Les données seules : l'heure survolée n'y entre pas.
    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.pattern == rhs.pattern && lhs.unit == rhs.unit
            && lhs.activeStartHour == rhs.activeStartHour && lhs.activeEndHour == rhs.activeEndHour
    }

    private func hourLabel(_ hour: Int) -> String {
        let normalized = hour % 24
        guard let date = Calendar.current.date(bySettingHour: normalized, minute: 0, second: 0, of: Date()) else {
            return String(format: "%02d:00", normalized)
        }
        return date.formatted(date: .omitted, time: .shortened)
    }

    /// VoiceOver ne lit pas les barres : on lui donne l'heure de pointe.
    private func accessibilitySummary(_ averages: [Double]) -> String {
        guard let peak = averages.indices.max(by: { averages[$0] < averages[$1] }), averages[peak] > 0 else { return "" }
        return String(format: String(localized: "Most around %@.", comment: "VoiceOver: hour of peak intake"),
                      hourLabel(peak))
    }
}

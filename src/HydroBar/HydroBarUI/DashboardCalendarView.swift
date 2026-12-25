//
//  DashboardCalendarView.swift
//  HydroBar
//
//  Carte Calendrier du tableau de bord (spec § 4.4) : une case par jour de
//  la période, pour voir la régularité. Elle généralise l'ancienne carte
//  Régularité (30 jours). Toucher une case ouvre le jour.
//

import SwiftUI

/// Ne suit pas le manager (revue finale, I-1) : jusqu'à 365 cases ne se
/// redessinent plus à chaque publication pendant l'ajout maintenu.
/// `StatisticsView` lui passe des valeurs et l'enveloppe dans `.equatable()`.
struct DashboardCalendarView: View, Equatable {
    let snapshot: DashboardSnapshot
    let unit: AppUnit
    /// Stable en pratique : elle ouvre le jour par l'état du conteneur.
    /// Elle n'entre donc pas dans la comparaison.
    let onOpenDay: (Date) -> Void

    /// Largeur mesurée de la carte : 280 pt dans le popover Mac.
    @State private var width: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.isFelt) private var isFelt
    @Environment(\.colorScheme) private var scheme

    private let calendar = Calendar.current
    #if os(macOS)
    private let tones = ThemedTones()
    #endif

    var body: some View {
        let maxMl = snapshot.allDays.map(\.hydratedMl).max() ?? 0
        VStack(alignment: .leading, spacing: Theme.Spacing.title) {
            Group {
                switch snapshot.query.period {
                case .week:
                    weekRow(maxMl: maxMl)
                case .month:
                    monthGrid(maxMl: maxMl)
                case .quarter, .half, .year:
                    compactGrid(maxMl: maxMl)
                }
            }
            // Des cases aux mêmes données ne se redessinent pas : sans cela, un thème choisi ou une nuit qui
            // tombe pendant que le tableau est ouvert leur laisserait les couleurs d'avant.
            .id(isFelt ? scheme : nil)
            legend
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { width = $0 }
    }

    // MARK: 7 jours

    private func weekRow(maxMl: Double) -> some View {
        HStack(spacing: Theme.Spacing.cell) {
            ForEach(snapshot.allDays) { day in
                VStack(spacing: 4) {
                    cell(day, maxMl: maxMl)
                    weekdayText(day.date.formatted(.dateTime.weekday(.narrow)))
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: 30 jours

    private func monthGrid(maxMl: Double) -> some View {
        let weeks = DashboardCalendarLayout.weeks(of: snapshot.allDays, calendar: calendar)
        let symbols = calendar.veryShortWeekdaySymbols
        return VStack(spacing: Theme.Spacing.cell) {
            HStack(spacing: Theme.Spacing.cell) {
                ForEach(DashboardText.orderedWeekdays(calendar), id: \.self) { weekday in
                    weekdayText(symbols[weekday - 1])
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)
            ForEach(weeks.indices, id: \.self) { row in
                HStack(spacing: Theme.Spacing.cell) {
                    ForEach(0..<7, id: \.self) { column in
                        if let day = weeks[row][column] {
                            cell(day, maxMl: maxMl)
                        } else {
                            placeholderCell
                        }
                    }
                }
            }
        }
    }

    // MARK: 3, 6 et 12 mois

    private func compactGrid(maxMl: Double) -> some View {
        let weeks = DashboardCalendarLayout.weeks(of: snapshot.allDays, calendar: calendar)
        let spacing: CGFloat = weeks.count > 30 ? 2 : 3
        let side = DashboardCalendarLayout.cellSide(width: width, columns: weeks.count,
                                                    spacing: spacing, maximum: 16)
        let anchors = DashboardCalendarLayout.monthLabels(for: weeks, calendar: calendar, minimumGap: 1)
        let labels = DashboardCalendarLayout.placeMonthLabels(
            anchors, pitch: side + spacing, totalWidth: width, spacing: 4
        ) { DashboardTextWidth.footnote(monthName($0.month), dynamicTypeSize) }
        return VStack(alignment: .leading, spacing: 4) {
            ZStack(alignment: .topLeading) {
                ForEach(labels, id: \.month) { label in
                    weekdayText(monthName(label.month))
                        .fixedSize()
                        .offset(x: label.x)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityHidden(true)
            HStack(alignment: .top, spacing: spacing) {
                ForEach(weeks.indices, id: \.self) { column in
                    VStack(spacing: spacing) {
                        ForEach(0..<7, id: \.self) { row in
                            if let day = weeks[column][row] {
                                cell(day, maxMl: maxMl, side: side)
                            } else {
                                Color.clear.frame(width: side, height: side)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: Cases

    private func cell(_ day: DashboardDay, maxMl: Double, side: CGFloat? = nil) -> some View {
        let fill = DashboardCalendarLayout.fill(for: day, goalMetricsAvailable: snapshot.goalMetricsAvailable,
                                                maxMl: maxMl)
        let radius: CGFloat = side.map { min(Theme.Radius.row, $0 / 4) } ?? Theme.Radius.row
        return Button { onOpenDay(day.date) } label: {
            RoundedRectangle(cornerRadius: radius)
                .fill(color(fill))
                .aspectRatio(1, contentMode: .fit)
                .frame(width: side, height: side)
                .frame(maxWidth: side == nil ? .infinity : nil)
                .shadow(color: fill == .beyond && !isFelt ? goalGlow : .clear, radius: 2)
                .overlay {
                    if day.date == snapshot.today {
                        RoundedRectangle(cornerRadius: radius)
                            .strokeBorder(todayRing, lineWidth: side.map { $0 < 8 ? 0.75 : 1.5 } ?? 1.5)
                    }
                }
                .contentShape(Rectangle())
        }
        #if os(macOS)
        // Dans l'espace entre deux cases : 2 points sur un an.
        .popoverPlainButton(radius: radius, gap: 2)
        #else
        .buttonStyle(.plain)
        #endif
        .help(Text(day.date, format: .dateTime.day().month(.abbreviated).year()) + Text(verbatim: " · ")
              + Text(verbatim: value(of: day)))
        .accessibilityLabel(Text(day.date, format: .dateTime.weekday(.wide).day().month(.wide)))
        .accessibilityValue(Text(verbatim: value(of: day)))
    }

    private func value(of day: DashboardDay) -> String {
        guard day.isIncluded else {
            return String(localized: "Not in the filter", comment: "Dashboard calendar: day left out by the day filter")
        }
        guard day.intakeCount > 0 else {
            return String(localized: "Nothing logged", comment: "Dashboard bar or day without any intake")
        }
        return DashboardText.dayValue(
            hydrated: unit.format(ml: day.hydratedMl),
            goal: snapshot.goalMetricsAvailable ? unit.format(ml: day.goalMl) : nil)
    }

    /// Les données seules : `onOpenDay` et l'état local n'y entrent pas.
    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.snapshot == rhs.snapshot && lhs.unit == rhs.unit
    }

    #if os(macOS)
    private var todayRing: Color { tones(.primary, \.ink).opacity(0.7) }
    private var placeholderRing: Color { tones(.secondary, \.ink2).opacity(0.3) }
    #else
    private var todayRing: some ShapeStyle { Theme.label.opacity(0.7) }
    private var placeholderRing: some ShapeStyle { Theme.label2.opacity(0.3) }
    #endif

    /// Case hors période (grille de 30 jours) : contour en pointillés, plein sous
    /// la Feutrine, où des pointillés se liraient comme une couture.
    private var placeholderCell: some View {
        RoundedRectangle(cornerRadius: Theme.Radius.row)
            .strokeBorder(placeholderRing, style: StrokeStyle(lineWidth: 1, dash: isFelt ? [] : [3, 3]))
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }

    private func monthName(_ month: Date) -> String {
        month.formatted(.dateTime.month(.abbreviated))
    }

    private func weekdayText(_ text: String) -> some View {
        Text(verbatim: text)
            #if os(iOS)
            .font(StatsFont.footnote)
            #else
            .font(Theme.Font.footnote)
            #endif
            .foregroundStyle(Theme.label2)
    }

    // MARK: Légende

    private var legend: some View {
        let samples: [DashboardCellFill] = snapshot.goalMetricsAvailable
            ? [.empty, .partial(0.25), .partial(0.75), .goal, .beyond]
            : [.empty, .partial(0.25), .partial(0.6), .partial(1)]
        return HStack(spacing: Theme.Spacing.title) {
            weekdayText(String(localized: "Less", comment: "Legend label for less activity"))
            HStack(spacing: 4) {
                ForEach(samples.indices, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(color(samples[index]))
                        .frame(width: 12, height: 12)
                }
            }
            weekdayText(String(localized: "More", comment: "Legend label for more activity"))
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .accessibilityHidden(true)
    }

    // MARK: Couleurs

    private var goalGlow: Color {
        #if os(iOS)
        Brand.goal.opacity(0.5)
        #else
        Theme.goal.opacity(0.5)
        #endif
    }

    /// iPhone : la rampe du site (ancienne `MonthlyHeatmapView.siteColor`).
    /// Mac : la même logique en couleurs système.
    private func color(_ fill: DashboardCellFill) -> Color {
        #if os(iOS)
        switch fill {
        case .excluded: return Brand.emptyCell.opacity(0.35)
        case .empty: return Brand.emptyCell
        case .partial(let share): return Brand.barWater.opacity(0.25 + 0.6 * share)
        case .goal: return Brand.barGoal
        case .beyond: return Brand.barBeyond
        }
        #else
        switch fill {
        case .excluded: return Color.primary.opacity(0.03)
        case .empty: return tones(Theme.emptyDay, \.emptyCell)
        case .partial(let share): return tones(Theme.water, \.barWater).opacity(0.25 + 0.6 * share)
        case .goal: return tones(Theme.goal, \.barGoal)
        case .beyond: return tones(Theme.goal, \.barBeyond)
        }
        #endif
    }
}

//
//  DashboardVolumeChart.swift
//  HydroBar
//
//  Carte Volume du tableau de bord (spec § 4.3) : moyenne quotidienne par
//  jour, semaine ou mois. Elle remplace « Cette semaine » (7 jours) et
//  « Votre année » (1 an).
//

import SwiftUI
import Charts

/// Ne suit pas le manager (revue finale, I-1) : la page reste vivante
/// derrière Aujourd'hui, et l'ajout maintenu publie 20 fois par seconde.
/// `StatisticsView` lui passe des valeurs et l'enveloppe dans `.equatable()`.
struct DashboardVolumeChart: View, Equatable {
    let snapshot: DashboardSnapshot
    let unit: AppUnit
    /// Stable en pratique : elle ouvre le jour par l'état du conteneur.
    /// Elle n'entre donc pas dans la comparaison.
    let onOpenDay: (Date) -> Void

    /// Barre dont la bulle est affichée (séries par semaine ou par mois, et
    /// survol sur Mac).
    @State private var selected: DashboardBucket?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale
    #if os(macOS)
    @Environment(\.isFelt) private var isFelt
    private let tones = ThemedTones()
    #endif

    private let calendar = Calendar.current
    // Libellés internes des axes : des String, pas des clés à traduire.
    private static let xLabel = "start"
    private static let yLabel = "average"
    private static let goalLabel = "goal"

    private var granularity: DashboardPeriod.Granularity { snapshot.query.period.granularity }

    var body: some View {
        GeometryReader { proxy in chart(ticks: axisTicks(width: proxy.size.width)) }
            .frame(height: 150)
            .overlay(alignment: .topLeading) {
                if let selected {
                    bubble(for: selected)
                        .allowsHitTesting(false)
                }
            }
            .onChange(of: snapshot.query) { selected = nil }
    }

    private func chart(ticks: [Date]) -> some View {
        Chart {
            ForEach(snapshot.buckets.filter { $0.dayCount > 0 }) { bucket in
                BarMark(x: .value(Self.xLabel, bucket.start, unit: granularity.component),
                        y: .value(Self.yLabel, unit.fromMl(bucket.averageMl)))
                    .foregroundStyle(barColor(bucket))
                    .opacity(bucket.isPartial ? 0.45 : 1)
                    .cornerRadius(snapshot.buckets.count > 14 ? 2 : 4)
                    .accessibilityLabel(Text(verbatim: label(of: bucket)))
                    .accessibilityValue(Text(verbatim: value(of: bucket)))
            }
            if snapshot.goalMetricsAvailable, snapshot.totals.averageGoalMl > 0 {
                RuleMark(y: .value(Self.goalLabel, unit.fromMl(snapshot.totals.averageGoalMl)))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .foregroundStyle(goalColor.opacity(0.8))
            }
        }
        // Toute la période, pas seulement les jours qui ont une barre.
        .chartXScale(domain: snapshot.volumeDomain(calendar: calendar))
        .chartXAxis {
            // Charts centre un texte entre sa graduation et la suivante : tous les jours en ont une,
            // et la fin du domaine, avec ou sans texte.
            let domain = snapshot.volumeDomain(calendar: calendar)
            let days = DashboardAxis.ticks(for: snapshot.query.period, in: domain, calendar: calendar)
            AxisMarks(values: isCentred ? days + [domain.upperBound] : ticks) { value in
                AxisValueLabel(centered: isCentred, collisionResolution: .disabled) {
                    if let tick = value.as(Date.self), ticks.contains(tick) { Text(verbatim: axisText(tick)).font(Self.axisFont) }
                }
                .foregroundStyle(Theme.label2)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in
                AxisGridLine().foregroundStyle(Theme.label2.opacity(0.2))
                #if os(macOS)
                // Le Mac ne résout pas un style à deux thèmes dans une graduation : sous le Verre, il la rendait noire.
                if isFelt {
                    AxisValueLabel().font(Self.axisFont).foregroundStyle(tones(.secondary, \.ink2))
                } else {
                    AxisValueLabel().font(Self.axisFont)
                }
                #else
                AxisValueLabel().font(Self.axisFont).foregroundStyle(Theme.label2)
                #endif
            }
        }
        .chartOverlay { proxy in
            GeometryReader { geometry in
                Rectangle()
                    .fill(Color.clear)
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        tap(bucket(at: location, proxy: proxy, geometry: geometry))
                    }
                    #if os(macOS)
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let location):
                            selected = bucket(at: location, proxy: proxy, geometry: geometry)
                        case .ended:
                            selected = nil
                        }
                    }
                    #endif
            }
        }
        #if os(iOS)
        .gatedSensoryFeedback(.selection, trigger: selected) { _, new in new != nil }
        #endif
    }

    // MARK: Sélection

    private func bucket(at location: CGPoint, proxy: ChartProxy, geometry: GeometryProxy) -> DashboardBucket? {
        guard let plotFrame = proxy.plotFrame else { return nil }
        let x = location.x - geometry[plotFrame].origin.x
        guard let date: Date = proxy.value(atX: x) else { return nil }
        // Les groupes d'avant la première prise n'ont pas de barre ni de cible.
        return snapshot.bucket(at: date, calendar: calendar).flatMap { $0.dayCount > 0 ? $0 : nil }
    }

    /// Série par jour : ouvre le jour. Par semaine ou par mois : affiche ou
    /// retire la bulle (iPhone), l'affiche (Mac), sans navigation.
    private func tap(_ bucket: DashboardBucket?) {
        guard let bucket else {
            selected = nil
            return
        }
        if granularity == .day {
            onOpenDay(bucket.start)
        } else {
            #if os(macOS)
            // Le survol vient de poser la bulle : le clic la garde.
            selected = bucket
            #else
            selected = selected == bucket ? nil : bucket
            #endif
        }
    }

    /// Les données seules : `onOpenDay` et l'état local n'y entrent pas.
    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.snapshot == rhs.snapshot && lhs.unit == rhs.unit
    }

    private func bubble(for bucket: DashboardBucket) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: value(of: bucket))
                #if os(iOS)
                .font(StatsFont.calloutEmphasis)
                #else
                .font(Theme.Font.calloutEmphasis)
                #endif
            Text(verbatim: label(of: bucket))
                #if os(iOS)
                .font(StatsFont.footnote)
                #else
                .font(Theme.Font.footnote)
                #endif
                .foregroundStyle(Theme.label2)
        }
        .statsTooltip()
    }

    // MARK: Textes

    private func label(of bucket: DashboardBucket) -> String {
        switch granularity {
        case .day:
            return bucket.start.formatted(.dateTime.weekday(.wide).day().month(.wide))
        case .week:
            return String(format: String(localized: "Week of %@",
                                         comment: "Dashboard volume bar for a week; %@ is its first day"),
                          bucket.start.formatted(.dateTime.day().month(.abbreviated)))
        case .month:
            return bucket.start.formatted(.dateTime.month(.wide).year())
        }
    }

    private func value(of bucket: DashboardBucket) -> String {
        guard bucket.averageMl > 0 else {
            return String(localized: "Nothing logged", comment: "Dashboard bar or day without any intake")
        }
        return DashboardText.dayValue(
            hydrated: unit.format(ml: bucket.averageMl),
            goal: snapshot.goalMetricsAvailable ? unit.format(ml: bucket.goalMl) : nil)
    }

    // MARK: Axes et couleurs

    /// Le texte d'une graduation, dans la langue de l'app.
    private func axisText(_ tick: Date) -> String { tick.formatted(axisFormat.locale(locale)) }

    /// Les dates qui tiennent en entier sous un graphique de cette largeur.
    private func axisTicks(width: CGFloat) -> [Date] {
        let domain = snapshot.volumeDomain(calendar: calendar)
        // L'échelle des quantités, au plus large : Charts arrondit au-dessus du maximum.
        let top = snapshot.buckets.map(\.averageMl).max() ?? 0
        let scale = DashboardTextWidth.axis((unit.fromMl(max(top, snapshot.totals.averageGoalMl)) * 2)
            .formatted(.number.precision(.fractionLength(0)).locale(locale)), dynamicTypeSize) + 8
        return DashboardAxis.fitting(DashboardAxis.ticks(for: snapshot.query.period, in: domain, calendar: calendar),
                                     in: domain, width: width - scale, centred: isCentred) { DashboardTextWidth.axis(axisText($0), dynamicTypeSize) }
    }

    /// L'initiale d'un jour se lit sous sa barre ; une date marque le début d'un jour ou d'un mois.
    private var isCentred: Bool { snapshot.query.period == .week }

    /// Le corps que Charts donne à ses axes, écrit ici pour pouvoir mesurer les textes.
    private static let axisFont: Font = {
        #if os(iOS)
        .caption2
        #else
        .caption
        #endif
    }()

    private var axisFormat: Date.FormatStyle {
        switch snapshot.query.period {
        case .week: return .dateTime.weekday(.narrow)
        case .month: return .dateTime.day().month(.abbreviated)
        case .quarter, .half, .year: return .dateTime.month(.abbreviated)
        }
    }

    private func barColor(_ bucket: DashboardBucket) -> Color {
        let reached = snapshot.goalMetricsAvailable && GoalReach.isReached(amountMl: bucket.averageMl, goalMl: bucket.goalMl)
        #if os(iOS)
        return reached ? Brand.barGoal : Brand.barWater
        #else
        return reached ? tones(Theme.goal, \.barGoal) : tones(Theme.water, \.barWater)
        #endif
    }

    private var goalColor: Color {
        #if os(iOS)
        Brand.goal
        #else
        tones(Theme.goal, \.goal)
        #endif
    }
}

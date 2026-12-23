//
//  DashboardAxis.swift
//  HydroBarCore
//
//  Les dates sous le graphique Volume : lesquelles porter, pour qu'aucune ne
//  soit coupée au bord de la carte ni ne touche sa voisine. Swift Charts, lui,
//  laisse la dernière déborder.
//

import Foundation

enum DashboardAxis {
    /// Écart entre une graduation et le début de son texte.
    static let labelInset: CGFloat = 5
    /// Espace minimal entre deux textes.
    static let labelGap: CGFloat = 4

    /// Les graduations d'une période. Sur 30 jours et sur un an, elles se
    /// comptent depuis la fin : la dernière garde devant elle autant de place
    /// que les autres. Sur 3 et 6 mois, elles tombent au premier du mois.
    static func ticks(for period: DashboardPeriod, in domain: ClosedRange<Date>, calendar: Calendar) -> [Date] {
        switch period {
        case .week: return backwards(from: domain, by: .day, count: 1, calendar: calendar)
        case .month: return backwards(from: domain, by: .day, count: 7, calendar: calendar)
        case .year: return backwards(from: domain, by: .month, count: 2, calendar: calendar)
        case .quarter, .half:
            let first = calendar.dateInterval(of: .month, for: domain.lowerBound)?.start ?? domain.lowerBound
            return (0...12).compactMap { calendar.date(byAdding: .month, value: $0, to: first) }
                .filter { $0 >= domain.lowerBound && $0 < domain.upperBound }
        }
    }

    private static func backwards(from domain: ClosedRange<Date>, by component: Calendar.Component, count: Int,
                                  calendar: Calendar) -> [Date] {
        var ticks: [Date] = []
        while let tick = calendar.date(byAdding: component, value: -count * (ticks.count + 1), to: domain.upperBound),
              tick >= domain.lowerBound {
            ticks.append(tick)
        }
        return ticks.reversed()
    }

    /// Les graduations dont le texte tient dans `width`. Trop serrées (très
    /// grand Dynamic Type), il en reste une sur deux, sur trois… en gardant la
    /// dernière qui tient. `centred` : une graduation par jour, le texte au
    /// milieu du sien et non à droite de la graduation.
    static func fitting(_ ticks: [Date], in domain: ClosedRange<Date>, width: CGFloat, centred: Bool = false,
                        labelWidth: (Date) -> CGFloat) -> [Date] {
        let length = domain.upperBound.timeIntervalSince(domain.lowerBound)
        guard length > 0, width > 0 else { return [] }
        let slot = width / CGFloat(max(ticks.count, 1))
        func start(_ tick: Date) -> CGFloat {
            CGFloat(tick.timeIntervalSince(domain.lowerBound) / length) * width
                + (centred ? (slot - labelWidth(tick)) / 2 : labelInset)
        }
        let whole = ticks.filter { start($0) + labelWidth($0) <= width }
        guard whole.count > 1 else { return whole }
        for step in 1..<whole.count {
            let kept = stride(from: whole.count - 1, through: 0, by: -step).map { whole[$0] }.reversed().map { $0 }
            let clear = zip(kept, kept.dropFirst()).allSatisfy { start($0) + labelWidth($0) + labelGap <= start($1) }
            if clear { return kept }
        }
        return whole.suffix(1)
    }
}

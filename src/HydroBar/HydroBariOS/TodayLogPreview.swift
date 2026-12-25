//
//  TodayLogPreview.swift
//  HydroBariOS
//
//  Une prise du journal (partagée par l'aperçu et la feuille du journal) et
//  l'aperçu du journal sur Aujourd'hui. Masqué dans le mode Modifier (spec
//  Personnalisation § 4.1), l'aperçu perd ses trois lignes mais garde
//  « Journal du jour (n) », seul accès au journal complet.
//

import SwiftUI

/// Une prise du journal : heure (ou « Plus tôt » pour un total repris de la
/// v1) en chiffres tabulaires, quantité.
struct LogEventRow: View {
    @ObservedObject var manager: HydrationManager
    let event: IntakeEvent
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                // La quantité sous l'heure : à côté, « compte » se coupait en deux.
                VStack(alignment: .leading, spacing: 4) {
                    time
                    HStack(alignment: .firstTextBaseline) { amount }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack {
                    time
                    Spacer()
                    amount
                }
            }
        }
        .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
        .monospacedDigit()
    }

    private var time: some View {
        Group {
            if event.isAggregate {
                Text("Earlier", comment: "Time label for a total imported from the previous version")
            } else {
                Text(event.date, style: .time)
            }
        }
        .foregroundStyle(Brand.labelOnDark2)
    }

    /// Icône de la boisson, puis « +25 cl · compte 20 cl » hors eau.
    @ViewBuilder private var amount: some View {
        let drink = manager.drink(withID: event.drinkID)
        DrinkIcon(drink: drink, textStyle: .subheadline, label: manager.drinkName(drink))
        LogAmount(text: manager.logAmountText(for: event))
    }
}

/// « +25 cl · compte 20 cl ». Trop large aux plus grandes tailles, « compte 20 cl » passe entier à la ligne.
struct LogAmount: View {
    let text: String
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize, let dot = text.range(of: " · ") {
                ViewThatFits(in: .horizontal) {
                    Text(verbatim: text).lineLimit(1)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(verbatim: String(text[..<dot.lowerBound]))
                        Text(verbatim: String(text[dot.upperBound...]))
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: text))
            } else {
                Text(verbatim: text)
            }
        }
        .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
        .foregroundStyle(Brand.labelOnDark)
    }
}

/// Les trois dernières prises du jour en lignes fines (filets blancs à
/// 12 %), puis l'accès au journal complet.
struct TodayLogPreview: View {
    @ObservedObject var manager: HydrationManager
    /// Faux quand le bloc est masqué : seule reste la ligne du journal.
    var showsRows = true
    let onShowAll: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .subheadline) private var chevronSize = 13.0

    /// Une nouvelle prise glisse depuis le haut ; celle qui sort du top 3
    /// s'en va par le bas, poussée.
    private static let rowTransition = AnyTransition.asymmetric(
        insertion: .move(edge: .top).combined(with: .opacity),
        removal: .move(edge: .bottom).combined(with: .opacity))

    var body: some View {
        let events = manager.todayEvents
        let shown = showsRows ? Array(events.prefix(3)) : []
        VStack(spacing: 0) {
            if events.isEmpty && showsRows {
                Text("Nothing logged yet today.", comment: "Empty state of today's log")
                    .font(BrandFonts.text(15, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 12)
                hairline
            }
            ForEach(shown) { event in
                LogEventRow(manager: manager, event: event)
                    .padding(.vertical, 12)
                    .transition(Self.rowTransition)
                hairline
            }
            Button(action: onShowAll) {
                HStack {
                    Text(String(format: String(localized: "Today's log (%lld)",
                                               comment: "Disclosure title for today's intake list; %lld is the number of entries"),
                                events.count))
                        .monospacedDigit()
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: chevronSize, weight: .semibold))
                        .foregroundStyle(Brand.labelOnDark2)
                        .accessibilityHidden(true)
                }
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
        }
        // Seules les trois lignes affichées comptent : la clé reste de trois
        // identifiants, quelle que soit la longueur du journal.
        .animation(reduceMotion ? nil : Brand.uiCurve(0.45), value: shown.map(\.id))
    }

    private var hairline: some View {
        Rectangle().fill(Brand.hairline).frame(height: 1)
    }
}

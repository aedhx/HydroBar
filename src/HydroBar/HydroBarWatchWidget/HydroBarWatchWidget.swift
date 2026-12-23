//
//  HydroBarWatchWidget.swift
//  HydroBarWatchWidget
//
//  La complication (spec Apple Watch § 5) : un type, quatre formats. L'app de
//  la montre écrit l'état dans l'App Group et la recharge quand ce qu'elle
//  montre change.
//

import AppIntents
import SwiftUI
import WidgetKit

struct WatchEntry: TimelineEntry {
    let date: Date
    /// `nil` : aucun état lisible, une goutte sans chiffre.
    let snapshot: HydrationSnapshot?
}

struct WatchTimelineProvider: TimelineProvider {
    /// Les chiffres d'exemple : ici, masqués par le système, et dans la galerie.
    func placeholder(in context: Context) -> WatchEntry { WatchEntry(date: Date(), snapshot: .placeholder) }

    func getSnapshot(in context: Context, completion: @escaping (WatchEntry) -> Void) {
        let now = Date()
        let shown = context.isPreview ? .placeholder : AppGroupStore.written()?.asOf(now)
        completion(WatchEntry(date: now, snapshot: shown))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WatchEntry>) -> Void) {
        let plan = WatchGlance.plan(for: AppGroupStore.written(), now: Date(), calendar: .current)
        completion(Timeline(entries: plan.moments.map { WatchEntry(date: $0.date, snapshot: $0.snapshot) },
                            policy: .after(plan.nextReading)))
    }

    /// La montre ne lit pas `TimelineEntry.relevance`, réservé à l'iPhone.
    func relevance() async -> WidgetRelevance<Void> {
        guard let interval = WatchGlance.relevance(of: AppGroupStore.written(), now: Date(), calendar: .current) else {
            return WidgetRelevance([])
        }
        return WidgetRelevance([WidgetRelevanceAttribute(context: .date(from: interval.start, to: interval.end))])
    }
}

private struct ComplicationView: View {
    let entry: WatchEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            // L'app se montre sur Aujourd'hui, quelle que soit l'adresse.
            .widgetURL(URL(string: "hydrobar://open/today"))
            // Dans la pile intelligente ; le cadran, lui, retire le fond.
            .containerBackground(for: .widget) {
                if family == .accessoryRectangular { background } else { Color.clear }
            }
    }

    @ViewBuilder
    private var content: some View {
        if let snapshot = entry.snapshot {
            switch family {
            case .accessoryCorner: CornerComplication(snapshot: snapshot)
            case .accessoryRectangular: RectangularComplication(snapshot: snapshot)
            case .accessoryInline: InlineComplication(snapshot: snapshot)
            default: CircularComplication(snapshot: snapshot)
            }
        } else {
            switch family {
            case .accessoryRectangular, .accessoryInline: EmptyComplication(showsName: true)
            default:
                ZStack {
                    AccessoryWidgetBackground()
                    EmptyComplication(showsName: false)
                }
            }
        }
    }

    private var background: some View {
        let ring = RingColors(RingTheme(storedValue: entry.snapshot?.ringTheme))
        return LinearGradient(colors: [ring.water.opacity(0.32), .clear], startPoint: .top, endPoint: .bottom)
            .background(.black)
    }
}

/// Le total suit le bord de l'écran, la jauge court dessous.
private struct CornerComplication: View {
    let snapshot: HydrationSnapshot

    var body: some View {
        Text(verbatim: snapshot.displayUnit.format(ml: snapshot.currentMl))
            .font(.headline)
            .minimumScaleFactor(0.6)
            .privacySensitive()
            .widgetCurvesContent()
            .spoken(snapshot)
            .widgetLabel {
                ComplicationGauge(snapshot: snapshot) { EmptyView() }
                    .accessibilityHidden(true)
            }
    }
}

@main
struct HydroBarWatchWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WatchGlance.kind, provider: WatchTimelineProvider()) { ComplicationView(entry: $0) }
            .configurationDisplayName("HydroBar")
            .description("Track your daily hydration.")
            .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline])
    }
}

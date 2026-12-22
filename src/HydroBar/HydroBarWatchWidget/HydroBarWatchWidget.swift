//
//  HydroBarWatchWidget.swift
//  HydroBarWatchWidget
//
//  La complication (spec § 5). Coquille : une goutte dans un cercle, sans
//  chiffre, en attendant les quatre formats.
//

import SwiftUI
import WidgetKit

struct WatchEntry: TimelineEntry {
    let date: Date
}

struct WatchTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> WatchEntry { WatchEntry(date: Date()) }

    func getSnapshot(in context: Context, completion: @escaping (WatchEntry) -> Void) {
        completion(WatchEntry(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WatchEntry>) -> Void) {
        completion(Timeline(entries: [WatchEntry(date: Date())], policy: .never))
    }
}

@main
struct HydroBarWatchWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "HydroBarWatchWidget", provider: WatchTimelineProvider()) { _ in
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "drop.fill")
                    .font(.title2)
                    .widgetAccentable()
                    .accessibilityLabel(Text(verbatim: "HydroBar"))
            }
            .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("HydroBar")
        .description("Track your daily hydration.")
        .supportedFamilies([.accessoryCircular])
    }
}

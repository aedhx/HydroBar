//
//  AccessoryWidgetViews.swift
//  HydroBarWidget
//
//  Widgets de l'écran verrouillé de l'iPhone : circulaire (anneau),
//  rectangulaire (quantité et objectif), en ligne.
//

#if os(iOS)
import SwiftUI
import WidgetKit

struct AccessoryCircularView: View {
    let snapshot: HydrationSnapshot

    var body: some View {
        Gauge(value: snapshot.progress) {
            Image(systemName: "drop.fill")
        } currentValueLabel: {
            Text(verbatim: "\(ProgressPercent.whole(snapshot.rawProgress))%")
        }
        .gaugeStyle(.accessoryCircular)
        .widgetAccentable()
        .containerBackground(for: .widget) { AccessoryWidgetBackground() }
    }
}

struct AccessoryRectangularView: View {
    let snapshot: HydrationSnapshot

    var body: some View {
        let unit = AppUnit(rawValue: snapshot.unit) ?? .cl
        VStack(alignment: .leading, spacing: 2) {
            Label {
                Text(verbatim: unit.format(ml: snapshot.currentMl))
            } icon: {
                Image(systemName: "drop.fill")
            }
            .font(.headline)
            .widgetAccentable()
            HStack {
                Text(verbatim: "/ " + unit.format(ml: snapshot.targetMl))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 4)
                if let streak = snapshot.streak {
                    WidgetStreakLabel(streak: streak)
                }
            }
            Gauge(value: snapshot.progress) { EmptyView() }
                .gaugeStyle(.accessoryLinearCapacity)
        }
        .containerBackground(for: .widget) { Color.clear }
    }
}

struct AccessoryInlineView: View {
    let snapshot: HydrationSnapshot

    var body: some View {
        let unit = AppUnit(rawValue: snapshot.unit) ?? .cl
        Label {
            Text(verbatim: unit.format(ml: snapshot.currentMl) + " / " + unit.format(ml: snapshot.targetMl))
        } icon: {
            Image(systemName: "drop.fill")
        }
        .containerBackground(for: .widget) { Color.clear }
    }
}
#endif

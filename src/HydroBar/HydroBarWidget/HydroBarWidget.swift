// HydroBarWidget.swift
// Target Membership: HydroBarWidget ONLY

import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Timeline Entry

struct HydrationEntry: TimelineEntry {
    let date: Date
    let snapshot: HydrationSnapshot
}

// MARK: - Timeline Provider

struct HydroBarTimelineProvider: TimelineProvider {

    func placeholder(in context: Context) -> HydrationEntry {
        HydrationEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (HydrationEntry) -> Void) {
        let now = Date()
        completion(HydrationEntry(date: now, snapshot: AppGroupStore.read().asOf(now)))
    }

    /// Deux entrées : maintenant, et minuit. Avec l'ancienne politique `.never`,
    /// le widget affichait le total de la veille jusqu'à la prochaine écriture
    /// de l'app — toute la matinée si le Mac était resté en veille.
    func getTimeline(in context: Context, completion: @escaping (Timeline<HydrationEntry>) -> Void) {
        let now = Date()
        let snapshot = AppGroupStore.read()
        var entries = [HydrationEntry(date: now, snapshot: snapshot.asOf(now))]

        let calendar = Calendar.current
        guard let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) else {
            completion(Timeline(entries: entries, policy: .never))
            return
        }
        entries.append(HydrationEntry(date: midnight, snapshot: snapshot.asOf(midnight)))
        completion(Timeline(entries: entries, policy: .after(midnight)))
    }
}

// MARK: - Ring Component

struct HydroRing: View {
    let progress: Double   // rawProgress, uncapped — color logic; stroke clamped to 1.0
    let lineWidth: CGFloat

    private var ringColor: Color {
        if progress <= 0 { return Color(white: 0.78) }
        return progress >= 1.0 ? .green : .blue
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(white: 0.85), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1.0))
                .stroke(ringColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}

// MARK: - Helpers

/// Délègue au formateur partagé avec l'app (`AppUnit`, dans AppGroupStore.swift).
/// Le formateur local qu'il remplace utilisait un autre facteur pour l'once et
/// d'autres décimales que l'app.
private func formatMl(_ ml: Double, unit: String) -> String {
    (AppUnit(rawValue: unit) ?? .cl).format(ml: ml)
}

/// Green intensity matching the app's monthly heatmap style.
/// 0 → gray, >0–50% → light green, 50–100% → medium green, 100%+ → full green
private func heatmapColor(amountMl: Double, targetMl: Double) -> Color {
    guard amountMl > 0, targetMl > 0 else { return Color(white: 0.85) }
    let ratio = min(amountMl / targetMl, 1.0)
    return Color.green.opacity(0.2 + ratio * 0.8)
}

// MARK: - Small Widget

struct SmallWidgetView: View {
    let entry: HydrationEntry

    private var pct: Int { Int(entry.snapshot.rawProgress * 100) }
    private var unit: String { entry.snapshot.unit }

    #if os(iOS)
    var body: some View { iosBody }
    #else
    var body: some View {
        VStack(spacing: 8) {
            // Ring — smaller lineWidth so the percentage fits without the subtitle
            ZStack {
                HydroRing(progress: entry.snapshot.rawProgress, lineWidth: 9)
                Text("\(pct)%")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .padding(.horizontal, 16)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Preset buttons
            HStack(spacing: 4) {
                ForEach(entry.snapshot.widgetPresetsMl, id: \.self) { ml in
                    Button(intent: AddWaterIntent(amountMl: ml)) {
                        Text("+\(formatMl(ml, unit: unit))")
                            .font(.system(size: 9, weight: .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(.fill.secondary, in: RoundedRectangle(cornerRadius: 7))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(10)
        .containerBackground(.fill.tertiary, for: .widget)
    }
    #endif
}

// MARK: - Medium Widget

struct MediumWidgetView: View {
    let entry: HydrationEntry

    private var unit: String { entry.snapshot.unit }

    private var paddedHistory: [HistoryEntrySnapshot] {
        let calendar = Calendar.current
        // La date de l'entrée, pas Date() : l'entrée de minuit est calculée à
        // l'avance et doit déjà décaler la semaine.
        let today = calendar.startOfDay(for: entry.date)
        return (0..<7).compactMap { offset -> HistoryEntrySnapshot? in
            guard let date = calendar.date(byAdding: .day, value: -(6 - offset), to: today) else { return nil }
            let existing = entry.snapshot.weekHistory.first {
                calendar.isDate($0.date, inSameDayAs: date)
            }
            return existing ?? HistoryEntrySnapshot(date: date, amountMl: 0, targetMl: entry.snapshot.targetMl)
        }
    }

    private func dayInitial(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.narrow)).uppercased()
    }

    #if os(iOS)
    var body: some View { iosBody }
    #else
    var body: some View {
        HStack(spacing: 16) {
            // Mini ring
            ZStack {
                HydroRing(progress: entry.snapshot.rawProgress, lineWidth: 8)
                VStack(spacing: 1) {
                    Text("\(min(Int(entry.snapshot.rawProgress * 100), 100))%")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.primary)
                    Text(formatMl(entry.snapshot.currentMl, unit: unit))
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 78, height: 78)

            // Right column: heatmap + buttons
            VStack(alignment: .leading, spacing: 8) {
                // 7-day heatmap (app style: green intensity)
                VStack(spacing: 4) {
                    HStack(spacing: 0) {
                        ForEach(paddedHistory, id: \.date) { day in
                            Text(dayInitial(day.date))
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    HStack(spacing: 0) {
                        ForEach(paddedHistory, id: \.date) { day in
                            RoundedRectangle(cornerRadius: 5)
                                .fill(heatmapColor(amountMl: day.amountMl, targetMl: day.targetMl))
                                .aspectRatio(1, contentMode: .fit)
                                .frame(maxWidth: .infinity)
                                .padding(2)
                        }
                    }
                }

                // Preset buttons
                HStack(spacing: 5) {
                    ForEach(entry.snapshot.widgetPresetsMl, id: \.self) { ml in
                        Button(intent: AddWaterIntent(amountMl: ml)) {
                            Text("+\(formatMl(ml, unit: unit))")
                                .font(.system(size: 10, weight: .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                                .background(.fill.secondary, in: RoundedRectangle(cornerRadius: 7))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .containerBackground(.fill.tertiary, for: .widget)
    }
    #endif
}
#if os(iOS)
// MARK: - iPhone : widgets aux couleurs du site

/// Vitre sombre du site, sauf en rendu teinté (iOS 18) : le système retire alors
/// le fond d'écran, et une vitre translucide y serait illisible.
private struct WidgetGlass: ViewModifier {
    @Environment(\.widgetRenderingMode) private var renderingMode

    func body(content: Content) -> some View {
        if renderingMode == .accented {
            content
        } else {
            content.glassPane(.dark, cornerRadius: 18)
        }
    }
}

/// Anneau d'eau fixe : ni gyroscope, ni minuterie, ni animation. Le widget le
/// rend une seule fois.
private struct WidgetRing: View {
    let snapshot: HydrationSnapshot

    var body: some View {
        let pct = Int((snapshot.rawProgress * 100).rounded())
        WaterRingView(
            state: WaterRingState(progress: snapshot.rawProgress, paceFraction: nil, tiltRadians: 0,
                                  wavePhase: 0, isGoalReached: snapshot.rawProgress >= 1, bubbles: false),
            percentText: "\(pct)%",
            accessibilityLabel: "\(pct)%, \(formatMl(snapshot.currentMl, unit: snapshot.unit)) / \(formatMl(snapshot.targetMl, unit: snapshot.unit))")
        .widgetAccentable()
    }
}

/// Touche de preset interactive : l'intention reste `AddWaterIntent`.
private struct WidgetPresetButton: View {
    let ml: Double
    let unit: String
    let fontSize: CGFloat
    let height: CGFloat

    var body: some View {
        Button(intent: AddWaterIntent(amountMl: ml)) {
            Text("+\(formatMl(ml, unit: unit))")
                .font(BrandFonts.text(fontSize, weight: .semibold, relativeTo: .caption2))
                .monospacedDigit()
                .foregroundStyle(Brand.labelOnDark)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: height)
                .background(Brand.waterTint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

extension SmallWidgetView {
    fileprivate var iosBody: some View {
        let snapshot = entry.snapshot
        return VStack(spacing: 5) {
            WidgetRing(snapshot: snapshot)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Text("\(formatMl(snapshot.currentMl, unit: snapshot.unit)) / \(formatMl(snapshot.targetMl, unit: snapshot.unit))")
                .font(BrandFonts.text(12, weight: .medium, relativeTo: .caption))
                .monospacedDigit()
                .foregroundStyle(Brand.labelOnDark2)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            HStack(spacing: 4) {
                ForEach(snapshot.widgetPresetsMl, id: \.self) { ml in
                    WidgetPresetButton(ml: ml, unit: snapshot.unit, fontSize: 10, height: 22)
                }
            }
        }
        .padding(8)
        .modifier(WidgetGlass())
        .containerBackground(for: .widget) { WallpaperView() }
    }
}

extension MediumWidgetView {
    fileprivate var iosBody: some View {
        let snapshot = entry.snapshot
        return HStack(spacing: 14) {
            WidgetRing(snapshot: snapshot)
                .aspectRatio(1, contentMode: .fit)
            VStack(alignment: .leading, spacing: 4) {
                Spacer(minLength: 0)
                Text(formatMl(snapshot.currentMl, unit: snapshot.unit))
                    .font(BrandFonts.display(28, weight: .bold, relativeTo: .title))
                    .monospacedDigit()
                    .foregroundStyle(Brand.labelOnDark)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text("/ \(formatMl(snapshot.targetMl, unit: snapshot.unit))")
                    .font(BrandFonts.text(12, weight: .medium, relativeTo: .caption))
                    .monospacedDigit()
                    .foregroundStyle(Brand.labelOnDark2)
                    .lineLimit(1)
                Spacer(minLength: 0)
                HStack(spacing: 6) {
                    ForEach(snapshot.widgetPresetsMl, id: \.self) { ml in
                        WidgetPresetButton(ml: ml, unit: snapshot.unit, fontSize: 12, height: 30)
                    }
                }
            }
        }
        .padding(10)
        .modifier(WidgetGlass())
        .containerBackground(for: .widget) { WallpaperView() }
    }
}

#endif

// MARK: - Entry View (router)

struct HydroBarWidgetEntryView: View {
    let entry: HydrationEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .systemSmall:
            SmallWidgetView(entry: entry)
        case .systemMedium:
            MediumWidgetView(entry: entry)
        #if os(iOS)
        case .accessoryCircular:
            AccessoryCircularView(snapshot: entry.snapshot)
        case .accessoryRectangular:
            AccessoryRectangularView(snapshot: entry.snapshot)
        case .accessoryInline:
            AccessoryInlineView(snapshot: entry.snapshot)
        #endif
        default:
            SmallWidgetView(entry: entry)
        }
    }
}

// MARK: - Widget Configuration

struct HydroBarWidget: Widget {
    let kind = "HydroBarWidget"
    #if os(iOS)

    /// Les polices de la marque doivent être enregistrées avant le premier rendu.
    init() { BrandFonts.register() }
    #endif

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HydroBarTimelineProvider()) { entry in
            HydroBarWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("HydroBar")
        .description("Track your daily hydration.")
        #if os(iOS)
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
        #else
        .supportedFamilies([.systemSmall, .systemMedium])
        #endif
    }
}

// MARK: - Widget Bundle Entry Point

@main
struct HydroBarWidgetBundle: WidgetBundle {
    #if os(iOS)
    init() { BrandFonts.register() }

    #endif
    var body: some Widget {
        HydroBarWidget()
        #if compiler(>=6.2)
        if #available(macOS 26.0, iOS 18.0, *) {
            AddWaterControl()
        }
        #endif
    }
}

// MARK: - Previews

#Preview("Small – in progress", as: .systemSmall) {
    HydroBarWidget()
} timeline: {
    HydrationEntry(date: .now, snapshot: .placeholder)
}

#Preview("Small – goal reached", as: .systemSmall) {
    HydroBarWidget()
} timeline: {
    HydrationEntry(date: .now, snapshot: HydrationSnapshot(
        currentMl: 5000, targetMl: 2000, unit: "cl",
        lastUpdated: .now, weekHistory: []
    ))
}

#Preview("Medium", as: .systemMedium) {
    HydroBarWidget()
} timeline: {
    HydrationEntry(date: .now, snapshot: .placeholder)
}
#if os(iOS)

private let previewBelow = HydrationSnapshot(currentMl: 1200, targetMl: 2000, unit: "cl", lastUpdated: .now, weekHistory: [])
private let previewGoal = HydrationSnapshot(currentMl: 2400, targetMl: 2000, unit: "cl", lastUpdated: .now, weekHistory: [])
private let previewEmpty = HydrationSnapshot(currentMl: 0, targetMl: 2000, unit: "cl", lastUpdated: .now, weekHistory: [])

#Preview("iPhone petit", as: .systemSmall) {
    HydroBarWidget()
} timeline: {
    HydrationEntry(date: .now, snapshot: previewBelow)
    HydrationEntry(date: .now, snapshot: previewGoal)
    HydrationEntry(date: .now, snapshot: previewEmpty)
}

#Preview("iPhone moyen", as: .systemMedium) {
    HydroBarWidget()
} timeline: {
    HydrationEntry(date: .now, snapshot: previewBelow)
    HydrationEntry(date: .now, snapshot: previewGoal)
    HydrationEntry(date: .now, snapshot: previewEmpty)
}
#endif

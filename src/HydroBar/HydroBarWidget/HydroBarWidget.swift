// HydroBarWidget.swift
// Target Membership: HydroBarWidget ONLY

import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Timeline Entry

struct HydrationEntry: TimelineEntry {
    let date: Date
    let snapshot: HydrationSnapshot
    /// Boutons résolus par la configuration du widget (iPhone) ; `nil` :
    /// les premières touches de l'app.
    var keys: [SnapshotPreset]?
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

// MARK: - Nuances vides

/// Des gris translucides, jamais opaques : un gris clair plein devenait presque
/// blanc sur un fond sombre, et en rendu teinté, où le système ne garde que
/// l'opacité, il se confondait avec l'eau et avec un objectif atteint.
enum WidgetShade {
    /// Piste de l'anneau, comme `Theme.track` et `Brand.track`.
    static let track = Color.gray.opacity(0.3)
    /// Jour sans prise : plus discret que la plus petite prise.
    static let emptyDay = Color.primary.opacity(0.1)
}

// MARK: - Ring Component

struct HydroRing: View {
    let progress: Double   // rawProgress, uncapped — color logic; stroke clamped to 1.0
    let lineWidth: CGFloat

    private var ringColor: Color { GoalReach.isReached(ratio: progress) ? .green : .blue }

    var body: some View {
        ZStack {
            Circle()
                .stroke(WidgetShade.track, lineWidth: lineWidth)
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
/// 0 → faint veil, >0–50% → light green, 50–100% → medium green, 100%+ → full green
private func heatmapColor(amountMl: Double, targetMl: Double) -> Color {
    guard amountMl > 0, targetMl > 0 else { return WidgetShade.emptyDay }
    let ratio = min(amountMl / targetMl, 1.0)
    return Color.green.opacity(0.2 + ratio * 0.8)
}

// MARK: - Small Widget

struct SmallWidgetView: View {
    let entry: HydrationEntry

    private var unit: String { entry.snapshot.unit }

    #if os(iOS)
    var body: some View { iosBody }
    #else
    var body: some View {
        VStack(spacing: 8) {
            // Ring — smaller lineWidth so the percentage fits without the subtitle
            ZStack {
                HydroRing(progress: entry.snapshot.rawProgress, lineWidth: 9)
                Text(verbatim: "\(ProgressPercent.whole(entry.snapshot.rawProgress))%")
                    .accessibilityLabel(ProgressPercent.localized(entry.snapshot.rawProgress))
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .padding(.horizontal, 16)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Preset buttons
            HStack(spacing: 4) {
                ForEach(Array(entry.snapshot.widgetPresets.enumerated()), id: \.offset) { _, preset in
                    Button(intent: AddWaterIntent(preset: preset)) {
                        HStack(spacing: 2) {
                            if !preset.isWater {
                                Image(systemName: preset.symbol)
                                    .foregroundStyle(widgetTint(preset.tintHex))
                            }
                            Text("+\(formatMl(preset.ml, unit: unit))")
                        }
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
    @Environment(\.widgetRenderingMode) private var renderingMode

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

    /// Un jour pour VoiceOver : « mardi, 62 % ».
    private func dayLabel(_ day: HistoryEntrySnapshot) -> String {
        "\(day.date.formatted(.dateTime.weekday(.wide))), \(ProgressPercent.localized(day.amountMl / max(day.targetMl, 1)))"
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
                    Text(verbatim: "\(ProgressPercent.whole(entry.snapshot.rawProgress))%")
                        .accessibilityLabel(ProgressPercent.localized(entry.snapshot.rawProgress))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.primary)
                    Text(formatMl(entry.snapshot.currentMl, unit: unit))
                        .font(.system(size: 9))
                        .foregroundStyle(renderingMode == .accented ? .primary : .secondary)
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
                    // Chaque case dit son jour en entier.
                    .accessibilityHidden(true)
                    HStack(spacing: 0) {
                        ForEach(paddedHistory, id: \.date) { day in
                            RoundedRectangle(cornerRadius: 5)
                                .fill(heatmapColor(amountMl: day.amountMl, targetMl: day.targetMl))
                                .aspectRatio(1, contentMode: .fit)
                                .frame(maxWidth: .infinity)
                                .padding(2)
                                .accessibilityElement()
                                .accessibilityLabel(dayLabel(day))
                        }
                    }
                }

                // Preset buttons
                HStack(spacing: 5) {
                    ForEach(Array(entry.snapshot.widgetPresets.enumerated()), id: \.offset) { _, preset in
                        Button(intent: AddWaterIntent(preset: preset)) {
                            HStack(spacing: 2) {
                                if !preset.isWater {
                                    Image(systemName: preset.symbol)
                                        .foregroundStyle(widgetTint(preset.tintHex))
                                }
                                Text("+\(formatMl(preset.ml, unit: unit))")
                            }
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
            // Vitre plate : un widget ne floute pas son fond et clippe les ombres,
            // donc ni matériau ni ombre portée.
            let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
            content
                .background(shape.fill(Brand.matDark))
                .overlay(shape.strokeBorder(Brand.rim, lineWidth: 1))
        }
    }
}

/// Anneau d'eau fixe : ni gyroscope, ni minuterie, ni animation. Le widget le
/// rend une seule fois.
private struct WidgetRing: View {
    let snapshot: HydrationSnapshot
    /// Affiche la quantité sous le pourcentage, dans l'anneau (petit widget).
    var showsAmount = false
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        WaterRingView(
            state: WaterRingState(progress: snapshot.rawProgress, paceFraction: nil, tiltRadians: 0,
                                  wavePhase: 0, isGoalReached: GoalReach.isReached(ratio: snapshot.rawProgress), bubbles: false),
            percentText: "\(ProgressPercent.whole(snapshot.rawProgress))%",
            accessibilityLabel: ProgressPercent.localized(snapshot.rawProgress)
                + ", \(formatMl(snapshot.currentMl, unit: snapshot.unit)) / \(formatMl(snapshot.targetMl, unit: snapshot.unit))")
        .ringTheme(RingTheme(storedValue: snapshot.ringTheme))
        // Rendu teinté : seule l'opacité compte, l'eau pleine cachait le pourcentage.
        .environment(\.waterOpacity, renderingMode == .accented ? 0.35 : 1)
        .overlay {
            if showsAmount {
                GeometryReader { proxy in
                    Text(formatMl(snapshot.currentMl, unit: snapshot.unit))
                        .font(BrandFonts.text(11, weight: .medium, relativeTo: .caption))
                        .monospacedDigit()
                        // En teinté, la couleur du pourcentage : plus pâle, elle se perdrait dans l'eau.
                        .foregroundStyle(renderingMode == .accented ? Brand.labelOnDark : Brand.labelOnDark2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(width: proxy.size.width * 0.5)
                        // Sous le pourcentage (corps 0,2 d, ligne ~ 0,25 d) sans le
                        // toucher : voir le calcul dans le rapport de la Task 3.
                        .position(x: proxy.size.width / 2,
                                  y: proxy.size.height / 2 + min(proxy.size.width, proxy.size.height) * 0.23)
                }
            }
        }
        .widgetAccentable()
    }
}

/// Touche de preset interactive : l'intention reste `AddWaterIntent`.
private struct WidgetPresetButton: View {
    let preset: SnapshotPreset
    let unit: String
    let fontSize: CGFloat
    let height: CGFloat

    var body: some View {
        Button(intent: AddWaterIntent(preset: preset)) {
            HStack(spacing: 3) {
                if !preset.isWater {
                    Image(systemName: preset.symbol)
                        .foregroundStyle(widgetTint(preset.tintHex))
                }
                Text(verbatim: "+\(formatMl(preset.ml, unit: unit))")
            }
                .font(BrandFonts.text(fontSize, weight: .semibold, relativeTo: .caption2))
                .monospacedDigit()
                .foregroundStyle(Brand.labelOnDark)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: height)
                .background(Brand.waterTint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .widgetAccentable()
        }
        .buttonStyle(.plain)
    }
}

/// La rangée de boutons du widget : une seule ligne, quelle que soit la
/// configuration (le libellé de série de la gamification garde sa place).
private struct WidgetKeyRow: View {
    let keys: [SnapshotPreset]
    let unit: String
    let fontSize: CGFloat
    let height: CGFloat

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Array(keys.enumerated()), id: \.offset) { _, preset in
                WidgetPresetButton(preset: preset, unit: unit, fontSize: fontSize, height: height)
            }
        }
    }
}

extension SmallWidgetView {
    /// Mesures pour un widget de 158 pt : marges par défaut 16, vitre 6, soit
    /// 114 pt utiles ; la touche en prend 32 et l'espacement 6, l'anneau ~76 pt.
    fileprivate var iosBody: some View {
        let snapshot = entry.snapshot
        return VStack(spacing: 6) {
            WidgetRing(snapshot: snapshot, showsAmount: true)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if let streak = snapshot.streak {
                WidgetStreakLabel(streak: streak).foregroundStyle(Brand.labelOnDark2)
            }
            // Deux boutons sur une rangée (spec Personnalisation § 6.3).
            WidgetKeyRow(keys: entry.keys ?? snapshot.widgetPresets(limit: WidgetKeys.smallCount),
                         unit: snapshot.unit, fontSize: 12, height: 32)
        }
        .padding(6)
        .modifier(WidgetGlass())
        .containerBackground(for: .widget) { WallpaperView() }
    }
}

extension MediumWidgetView {
    /// Couleur d'un jour : l'eau selon le pourcentage, le vert seulement à l'objectif.
    fileprivate func dayColor(_ day: HistoryEntrySnapshot) -> Color {
        guard day.amountMl > 0 else { return Brand.emptyCell }
        if day.isComplete { return Brand.goal }
        let ratio = min(day.amountMl / max(day.targetMl, 1), 1)
        return Brand.waterLight.opacity(0.25 + 0.6 * ratio)
    }

    /// Les 7 derniers jours : initiale au-dessus, pastille de couleur dessous.
    fileprivate var weekStrip: some View {
        HStack(spacing: 4) {
            ForEach(paddedHistory, id: \.date) { day in
                VStack(spacing: 2) {
                    Text(dayInitial(day.date))
                        .font(BrandFonts.text(9, weight: .semibold, relativeTo: .caption2))
                        .foregroundStyle(Brand.labelOnDark2)
                        .lineLimit(1)
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(dayColor(day))
                        .frame(height: 16)
                        .widgetAccentable()
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(dayLabel(day))
            }
        }
    }

    fileprivate var iosBody: some View {
        let snapshot = entry.snapshot
        return HStack(spacing: 14) {
            WidgetRing(snapshot: snapshot)
                .aspectRatio(1, contentMode: .fit)
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(formatMl(snapshot.currentMl, unit: snapshot.unit))
                        .font(BrandFonts.display(26, weight: .bold, relativeTo: .title))
                        .monospacedDigit()
                        .foregroundStyle(Brand.labelOnDark)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .widgetAccentable()
                    Text(verbatim: "/ \(formatMl(snapshot.targetMl, unit: snapshot.unit))")
                        .font(BrandFonts.text(12, weight: .medium, relativeTo: .caption))
                        .monospacedDigit()
                        .foregroundStyle(Brand.labelOnDark2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                    if let streak = snapshot.streak {
                        WidgetStreakLabel(streak: streak).foregroundStyle(Brand.labelOnDark2)
                    }
                }
                weekStrip
                // Jusqu'à quatre boutons, sur une seule rangée.
                WidgetKeyRow(keys: entry.keys ?? snapshot.widgetPresets(limit: WidgetKeys.mediumCount),
                             unit: snapshot.unit, fontSize: 11, height: 28)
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
    let kind = WidgetKeys.widgetKind

    /// iPhone : configurable (« Modifier le widget »), même `kind` pour
    /// garder les widgets déjà posés. Mac : inchangé.
    var body: some WidgetConfiguration {
        #if os(iOS)
        AppIntentConfiguration(kind: kind, intent: WidgetKeysIntent.self, provider: HydroBarKeysProvider()) { entry in
            HydroBarWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("HydroBar")
        .description("Track your daily hydration.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
        #else
        StaticConfiguration(kind: kind, provider: HydroBarTimelineProvider()) { entry in
            HydroBarWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("HydroBar")
        .description("Track your daily hydration.")
        .supportedFamilies([.systemSmall, .systemMedium])
        #endif
    }
}

// MARK: - Widget Bundle Entry Point

@main
struct HydroBarWidgetBundle: WidgetBundle {
    #if os(iOS)
    /// Les polices de la marque doivent être enregistrées avant le premier rendu.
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

private let previewWeek: [HistoryEntrySnapshot] = (1...6).compactMap { back in
    Calendar.current.date(byAdding: .day, value: -back, to: .now).map {
        HistoryEntrySnapshot(date: $0, amountMl: [2100, 1500, 0, 800, 2000, 1200][back - 1], targetMl: 2000)
    }
}
private let previewBelow = HydrationSnapshot(currentMl: 1200, targetMl: 2000, unit: "cl", lastUpdated: .now, weekHistory: previewWeek)
private let previewGoal = HydrationSnapshot(currentMl: 2400, targetMl: 2000, unit: "cl", lastUpdated: .now, weekHistory: previewWeek)
private let previewStreak = HydrationSnapshot(currentMl: 1200, targetMl: 2000, unit: "cl", lastUpdated: .now,
                                              weekHistory: previewWeek, streak: StreakSnapshot(current: 12, todayRegular: true, paused: false))
private let previewEmpty = HydrationSnapshot(currentMl: 0, targetMl: 2000, unit: "cl", lastUpdated: .now, weekHistory: previewWeek)

#Preview("iPhone petit", as: .systemSmall) {
    HydroBarWidget()
} timeline: {
    HydrationEntry(date: .now, snapshot: previewStreak)
    HydrationEntry(date: .now, snapshot: previewBelow)
    HydrationEntry(date: .now, snapshot: previewGoal)
    HydrationEntry(date: .now, snapshot: previewEmpty)
}

#Preview("iPhone moyen", as: .systemMedium) {
    HydroBarWidget()
} timeline: {
    HydrationEntry(date: .now, snapshot: previewStreak)
    HydrationEntry(date: .now, snapshot: previewBelow)
    HydrationEntry(date: .now, snapshot: previewGoal)
    HydrationEntry(date: .now, snapshot: previewEmpty)
}

#Preview("Écran verrouillé rectangulaire", as: .accessoryRectangular) {
    HydroBarWidget()
} timeline: {
    HydrationEntry(date: .now, snapshot: previewStreak)
    HydrationEntry(date: .now, snapshot: previewBelow)
}
#endif

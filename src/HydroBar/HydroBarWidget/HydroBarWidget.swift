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
    appUnit(unit).format(ml: ml)
}

private func appUnit(_ raw: String) -> AppUnit { AppUnit(rawValue: raw) ?? .cl }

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
        VStack(spacing: 12) {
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

            WidgetKeyRow(keys: entry.snapshot.widgetPresets, unit: appUnit(unit), steps: WidgetKeyFit.smallSteps)
        }
        // Les marges du système suffisent.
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
                        .font(.system(size: 11))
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
                                .font(.system(size: 11, weight: .semibold))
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

                WidgetKeyRow(keys: entry.snapshot.widgetPresets, unit: appUnit(unit), steps: WidgetKeyFit.mediumSteps)
            }
        }
        // Les marges du système suffisent.
        .containerBackground(.fill.tertiary, for: .widget)
    }
    #endif
}
#if os(iOS)
// MARK: - iPhone : widgets aux couleurs du site

/// Vitre sombre du site, sauf en rendu teinté (iOS 18) : le système retire alors
/// le fond d'écran, et une vitre translucide y serait illisible. Le widget pose
/// lui-même sa marge (`contentMarginsDisabled`) : étroite, sinon celle du
/// système s'ajoutait à celle de la vitre et les touches n'avaient plus de
/// place ; jamais plus large que celle du système (StandBy, CarPlay).
private struct WidgetGlass: ViewModifier {
    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.widgetContentMargins) private var systemMargins

    private var margins: EdgeInsets {
        let most = WidgetKeyFit.glassMargin
        return EdgeInsets(top: min(systemMargins.top, most), leading: min(systemMargins.leading, most),
                          bottom: min(systemMargins.bottom, most), trailing: min(systemMargins.trailing, most))
    }

    func body(content: Content) -> some View {
        // Au-delà de xxLarge, plus rien ne tiendrait dans la hauteur d'un widget.
        let padded = content.padding(WidgetKeyFit.glassPadding).dynamicTypeSize(...DynamicTypeSize.xxLarge)
        if renderingMode == .accented {
            padded.padding(margins)
        } else {
            // Vitre plate : un widget ne floute pas son fond et clippe les ombres,
            // donc ni matériau ni ombre portée. Ses coins suivent ceux du widget.
            padded
                .background(ContainerRelativeShape().fill(Brand.matDark))
                .overlay(ContainerRelativeShape().strokeBorder(Brand.rim, lineWidth: 1))
                .padding(margins)
        }
    }
}

/// Les widgets de l'écran verrouillé gardent les marges du système, que
/// `contentMarginsDisabled` retire à toutes les tailles.
private struct SystemMargins: ViewModifier {
    @Environment(\.widgetContentMargins) private var margins

    func body(content: Content) -> some View { content.padding(margins) }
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
                    let diameter = min(proxy.size.width, proxy.size.height)
                    ViewThatFits(in: .horizontal) {
                        amount(formatMl(snapshot.currentMl, unit: snapshot.unit))
                        amount(appUnit(snapshot.unit).formattedNumber(ml: snapshot.currentMl))
                    }
                    .frame(width: diameter * 0.56)
                    // Sous le pourcentage (corps 0,2 d, ligne ~ 0,25 d) sans le toucher.
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2 + diameter * 0.23)
                }
            }
        }
        .widgetAccentable()
    }

    private func amount(_ text: String) -> some View {
        Text(verbatim: text)
            .font(BrandFonts.text(12, weight: .semibold, relativeTo: .caption))
            .monospacedDigit()
            // En teinté, la couleur du pourcentage : plus pâle, elle se perdrait dans l'eau.
            .foregroundStyle(renderingMode == .accented ? Brand.labelOnDark : Brand.labelOnDark2)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }
}

extension SmallWidgetView {
    /// Mesures pour un widget de 158 pt : marge 7, vitre 8, soit 128 pt utiles ;
    /// la touche en prend 38 et l'espacement 6, l'anneau 84. La série se range
    /// à côté de l'anneau, la goutte sur le nombre : dessous, elle le rapetissait.
    fileprivate var iosBody: some View {
        let snapshot = entry.snapshot
        return VStack(spacing: 6) {
            HStack(spacing: 6) {
                WidgetRing(snapshot: snapshot, showsAmount: true)
                    .aspectRatio(1, contentMode: .fit)
                    .layoutPriority(1)
                if let streak = snapshot.streak {
                    WidgetStreakLabel(streak: streak, font: BrandFonts.text(14, weight: .semibold, relativeTo: .caption), isStacked: true)
                        .foregroundStyle(Brand.labelOnDark2)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // Deux boutons sur une rangée (spec Personnalisation § 6.3).
            WidgetKeyRow(keys: entry.keys ?? snapshot.widgetPresets(limit: WidgetKeys.smallCount),
                         unit: appUnit(snapshot.unit), steps: WidgetKeyFit.smallSteps)
        }
        // Deux touches étroites : le texte y grandit moins que dans le moyen.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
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
                        .font(BrandFonts.text(11, weight: .semibold, relativeTo: .caption2))
                        .foregroundStyle(Brand.labelOnDark2)
                        .lineLimit(1)
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(dayColor(day))
                        .frame(minHeight: 12, maxHeight: 20)
                        .widgetAccentable()
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(dayLabel(day))
            }
        }
    }

    /// Le total, l'objectif et la série sur une ligne. Trop long, l'unité ne se
    /// dit qu'une fois (« 1 250 / 2 500 ml »), puis la ligne se réduit.
    private func summary(showsUnitTwice: Bool, scale: CGFloat = 1) -> some View {
        let snapshot = entry.snapshot
        let unit = appUnit(snapshot.unit)
        return HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(verbatim: showsUnitTwice ? unit.format(ml: snapshot.currentMl) : unit.formattedNumber(ml: snapshot.currentMl))
                .font(BrandFonts.display(26 * scale, weight: .bold, relativeTo: .title))
                .foregroundStyle(Brand.labelOnDark)
                .widgetAccentable()
            Text(verbatim: "/ " + unit.format(ml: snapshot.targetMl))
                .font(BrandFonts.text(max(14 * scale, 13), weight: .medium, relativeTo: .caption))
                .foregroundStyle(Brand.labelOnDark2)
            Spacer(minLength: 4)
            if let streak = snapshot.streak {
                WidgetStreakLabel(streak: streak, font: BrandFonts.text(13, weight: .semibold, relativeTo: .caption))
                    .foregroundStyle(Brand.labelOnDark2)
            }
        }
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.5)
    }

    /// En haut, l'anneau, le total et la semaine ; dessous, les touches sur
    /// toute la largeur : à droite de l'anneau, il leur restait 37 pt.
    fileprivate var iosBody: some View {
        let snapshot = entry.snapshot
        return VStack(spacing: 8) {
            HStack(spacing: 14) {
                WidgetRing(snapshot: snapshot)
                    .aspectRatio(1, contentMode: .fit)
                VStack(alignment: .leading, spacing: 4) {
                    ViewThatFits(in: .horizontal) {
                        summary(showsUnitTwice: true)
                        summary(showsUnitTwice: false)
                        summary(showsUnitTwice: false, scale: 0.9)
                        summary(showsUnitTwice: false, scale: 0.8)
                    }
                    weekStrip
                }
            }
            // Jusqu'à quatre boutons, sur une seule rangée.
            WidgetKeyRow(keys: entry.keys ?? snapshot.widgetPresets(limit: WidgetKeys.mediumCount),
                         unit: appUnit(snapshot.unit), steps: WidgetKeyFit.mediumSteps)
        }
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
            AccessoryCircularView(snapshot: entry.snapshot).modifier(SystemMargins())
        case .accessoryRectangular:
            AccessoryRectangularView(snapshot: entry.snapshot).modifier(SystemMargins())
        case .accessoryInline:
            AccessoryInlineView(snapshot: entry.snapshot).modifier(SystemMargins())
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
        // Chaque vue pose sa marge : `WidgetGlass` ou `SystemMargins`.
        .contentMarginsDisabled()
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

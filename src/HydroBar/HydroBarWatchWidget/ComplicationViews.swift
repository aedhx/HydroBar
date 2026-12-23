//
//  ComplicationViews.swift
//  HydroBarWatchWidget
//
//  Le dessin des formats de la complication (spec Apple Watch § 5). Rien qui
//  n'existe que sur la montre (texte courbe, fond du cadran) : il se rend
//  aussi sur le Mac. Assemblé par `HydroBarWatchWidget`.
//

import SwiftUI
import WidgetKit

/// La jauge aux couleurs de l'anneau : pleine une fois l'objectif dépassé.
/// En teinte unique, elle prend la couleur du cadran et les chiffres restent blancs.
struct ComplicationGauge<Value: View>: View {
    let snapshot: HydrationSnapshot
    @ViewBuilder let value: Value

    @Environment(\.isLuminanceReduced) private var isDimmed

    var body: some View {
        Gauge(value: snapshot.progress) { EmptyView() } currentValueLabel: { value }
            .tint(snapshot.tint(isDimmed: isDimmed))
            .widgetAccentable()
    }
}

private extension HydrationSnapshot {
    /// Écran toujours allumé : moins de lumière, la même lecture.
    func tint(isDimmed: Bool) -> Color {
        let ring = RingColors(RingTheme(storedValue: ringTheme))
        return (GoalReach.isReached(ratio: rawProgress) ? ring.goal : ring.water).opacity(isDimmed ? 0.7 : 1)
    }
}

struct CircularComplication: View {
    let snapshot: HydrationSnapshot

    var body: some View {
        ComplicationGauge(snapshot: snapshot) {
            Text(verbatim: "\(ProgressPercent.whole(snapshot.rawProgress))%")
                .lineLimit(1)
                // « 1250% » doit tenir : coupé, il se lirait 125.
                .minimumScaleFactor(0.3)
                .foregroundStyle(.white)
                .privacySensitive()
                .widgetAccentable(false)
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .spoken(snapshot)
    }
}

struct RectangularComplication: View {
    let snapshot: HydrationSnapshot
    var totalFont = Font.headline
    /// Dans une complication, `.caption` ne fait que 9 points : illisible au poignet.
    var detailFont = Font.body

    @Environment(\.isLuminanceReduced) private var isDimmed

    var body: some View {
        let tint = snapshot.tint(isDimmed: isDimmed)
        VStack(alignment: .leading, spacing: 1) {
            Label {
                // Sans la place pour l'objectif, le total seul, comme en ligne.
                ViewThatFits(in: .horizontal) {
                    Text(verbatim: WatchGlance.total(snapshot))
                    Text(verbatim: snapshot.displayUnit.format(ml: snapshot.currentMl))
                }
                .privacySensitive()
            } icon: {
                Image(systemName: "drop.fill")
                    .foregroundStyle(tint)
                    .widgetAccentable()
            }
            .font(totalFont)
            // Servie la première : les deux lignes se partageraient la hauteur à
            // parts égales, et celle-ci rétrécirait.
            .layoutPriority(1)
            HStack(spacing: 4) {
                Text(verbatim: ProgressPercent.localized(snapshot.rawProgress))
                    .monospacedDigit()
                    .privacySensitive()
                Spacer(minLength: 0)
                if let streak = snapshot.streak { ComplicationStreak(streak: streak) }
            }
            .font(detailFont)
            // Plus clair que `.secondary`, trop pâle en teinte unique.
            .foregroundStyle(.white.opacity(0.7))
            bar(tint)
                .padding(.top, 2)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .spoken(snapshot, streak: snapshot.streak)
    }

    /// Dessinée ici : sa hauteur est connue, les deux lignes au-dessus ne
    /// rétrécissent pas sur une montre de 40 mm.
    private func bar(_ tint: Color) -> some View {
        Capsule()
            .fill(tint.opacity(0.3))
            .overlay {
                GeometryReader { proxy in
                    // Au moins un point rond dès la première gorgée.
                    let width = snapshot.progress > 0 ? max(proxy.size.width * snapshot.progress, proxy.size.height) : 0
                    Capsule().fill(tint).frame(width: width)
                }
            }
            .frame(height: 5)
            .widgetAccentable()
    }
}

struct InlineComplication: View {
    let snapshot: HydrationSnapshot

    var body: some View {
        // Sans la place pour l'objectif, le total seul : un nombre coupé serait faux.
        ViewThatFits(in: .horizontal) {
            label(WatchGlance.total(snapshot))
            label(snapshot.displayUnit.format(ml: snapshot.currentMl))
        }
        .spoken(snapshot)
    }

    private func label(_ text: String) -> some View {
        Label {
            Text(verbatim: text)
                .lineLimit(1)
                .privacySensitive()
        } icon: {
            Image(systemName: "drop.fill")
        }
    }
}

/// Aucun état à montrer : une goutte, jamais les chiffres d'exemple.
struct EmptyComplication: View {
    let showsName: Bool

    var body: some View {
        Group {
            if showsName {
                Label { Text(verbatim: "HydroBar") } icon: { drop }
                    .font(.headline)
            } else {
                drop.font(.title2)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "HydroBar"))
    }

    private var drop: some View { Image(systemName: "drop.fill").widgetAccentable() }
}

/// La série, seulement si l'iPhone l'affiche : une goutte et un chiffre, comme
/// dans ses widgets.
private struct ComplicationStreak: View {
    let streak: StreakSnapshot

    private var symbol: String {
        if streak.paused { return "pause.circle" }
        return streak.todayRegular ? "drop.fill" : "drop"
    }

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: symbol)
            Text(streak.current, format: .number)
                .monospacedDigit()
                .privacySensitive()
        }
        .fontWeight(.semibold)
    }
}

// MARK: - VoiceOver

enum ComplicationText {
    /// « 72 %, 1,5 litre sur 2 litres ».
    static func summary(_ snapshot: HydrationSnapshot) -> String {
        let unit = snapshot.displayUnit
        return String(format: String(localized: "%1$@, %2$@ of %3$@",
                                     comment: "Complication, VoiceOver: percentage of the goal, amount drunk, goal, e.g. “72%, 1.5 liters of 2 liters”"),
                      ProgressPercent.localized(snapshot.rawProgress), WatchGlance.spoken(ml: snapshot.currentMl, unit: unit),
                      WatchGlance.spoken(ml: snapshot.targetMl, unit: unit))
    }

    static func streak(_ streak: StreakSnapshot) -> String {
        let length = String(localized: "\(streak.current) regular days", comment: "Streak length; a regular day reaches half of the goal")
        return "\(length), \(state(streak))"
    }

    /// Le symbole seul dit l'état du jour : VoiceOver l'énonce.
    private static func state(_ streak: StreakSnapshot) -> String {
        if streak.paused { return String(localized: "Paused", comment: "Complication streak state, VoiceOver") }
        return streak.todayRegular
            ? String(localized: "Today counts", comment: "Complication streak state, VoiceOver: today already reached half of the goal")
            : String(localized: "Today in progress", comment: "Complication streak state, VoiceOver: today has not reached half of the goal yet")
    }
}

/// Une seule phrase par complication. Chiffres masqués à l'écran : VoiceOver
/// ne les dit pas non plus.
private struct SpokenComplication: ViewModifier {
    let snapshot: HydrationSnapshot
    let streak: StreakSnapshot?

    @Environment(\.redactionReasons) private var redaction

    func body(content: Content) -> some View {
        content
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: redaction.isEmpty ? ComplicationText.summary(snapshot) : "HydroBar"))
            .accessibilityValue(Text(verbatim: redaction.isEmpty ? streak.map(ComplicationText.streak) ?? "" : ""))
    }
}

extension View {
    func spoken(_ snapshot: HydrationSnapshot, streak: StreakSnapshot? = nil) -> some View {
        modifier(SpokenComplication(snapshot: snapshot, streak: streak))
    }
}

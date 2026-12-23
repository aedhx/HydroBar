//
//  DrinkRow.swift
//  HydroBarWatch
//
//  Le dessin des lignes des écrans Boissons et Journal (spec Apple Watch
//  § 4.2 et 4.3). Rien de la montre ici : il se rend aussi sur le Mac.
//

import SwiftUI

/// Une touche ou une prise : icône, nom, volume, et l'heure d'une prise.
struct DrinkRow: View {
    /// Taille du nom, avant le texte dynamique.
    static let textSize: CGFloat = 16
    /// Au-delà, l'icône passe au-dessus du nom, qui n'aurait plus la place d'un mot.
    private static let widestText: CGFloat = 22

    let symbol: String
    let tintHex: UInt32
    let name: String
    let amount: String
    var time: String?
    /// Prise que l'iPhone n'a pas encore.
    var isWaiting = false
    /// Taille du nom, texte dynamique compris.
    let size: CGFloat

    var body: some View {
        let isLarge = size > Self.widestText
        let layout = isLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(spacing: 8))
        let iconSize = min(size, Self.widestText)
        layout {
            Image(systemName: symbol)
                .font(.system(size: iconSize * 1.15, weight: .semibold))
                .foregroundStyle(Color(ringHex: tintHex))
                .frame(width: isLarge ? nil : iconSize * 1.6)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: name)
                    .font(BrandFonts.text(fixed: size, weight: .semibold))
                    .foregroundStyle(Brand.labelOnDark)
                    .lineLimit(isLarge ? 3 : 2)
                    .minimumScaleFactor(0.7)
                detail
                    .font(BrandFonts.text(fixed: size * 0.9, weight: .medium))
                    .monospacedDigit()
                    .lineLimit(1)
                    .foregroundStyle(Brand.labelOnDark2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // Masqué quand l'écran est au repos (`hidesDrinks`).
        .privacySensitive()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: name))
        .accessibilityValue(Text(verbatim: [time, amount, isWaiting ? Self.waiting : nil].compactMap { $0 }.joined(separator: ", ")))
    }

    /// Sur une ligne si elle suffit : ni l'heure ni le volume ne se coupent.
    @ViewBuilder
    private var detail: some View {
        if let time {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: size * 0.3) {
                    Text(verbatim: "\(time) · \(amount)")
                    waitingClock
                }
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: size * 0.3) {
                        Text(verbatim: time)
                            .minimumScaleFactor(0.6)
                        waitingClock
                    }
                    Text(verbatim: amount)
                        .minimumScaleFactor(0.6)
                }
            }
        } else {
            Text(verbatim: amount)
                .minimumScaleFactor(0.6)
        }
    }

    @ViewBuilder
    private var waitingClock: some View {
        if isWaiting {
            Image(systemName: "clock")
                .font(.system(size: size * 0.75, weight: .semibold))
        }
    }

    private static var waiting: String {
        String(localized: "not sent to the iPhone yet",
               comment: "Watch: VoiceOver, read after a drink of today's log that the iPhone does not have yet")
    }
}

/// La série, au pied du journal. Mêmes symboles que les widgets.
struct WatchStreakLine: View {
    let streak: StreakSnapshot
    let size: CGFloat

    /// L'allemand « regelmäßiger » tient alors sur une ligne en 40 mm.
    private var textSize: CGFloat { min(size, 19) }

    private var symbol: String {
        if streak.paused { return "pause.circle" }
        return streak.todayRegular ? "drop.fill" : "drop"
    }

    private var text: String {
        streak.paused
            ? String(localized: "Streak paused", comment: "Watch: streak under today's log during days off")
            : String(localized: "\(streak.current) regular days", comment: "Streak length; a regular day reaches half of the goal")
    }

    /// Le symbole seul dit l'état du jour : VoiceOver l'énonce.
    private var state: String {
        if streak.paused { return "" }
        return streak.todayRegular
            ? String(localized: "Today counts", comment: "Watch streak state, VoiceOver: today already reached half of the goal")
            : String(localized: "Today in progress", comment: "Watch streak state, VoiceOver: today has not reached half of the goal yet")
    }

    var body: some View {
        HStack(spacing: textSize * 0.35) {
            Image(systemName: symbol)
                .font(.system(size: textSize * 0.85, weight: .semibold))
                .foregroundStyle(streak.todayRegular ? Brand.waterLight : Brand.labelOnDark2)
            Text(verbatim: text)
                .font(BrandFonts.text(fixed: textSize * 0.9, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(Brand.labelOnDark2)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .privacySensitive()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: text))
        .accessibilityValue(Text(verbatim: state))
    }
}

/// Le texte d'une liste vide.
struct WatchNote: View {
    /// Plus grand, un mot ne tient plus sur une ligne de la plus petite montre.
    static let largestText: CGFloat = 22

    let text: Text
    let size: CGFloat

    var body: some View {
        text
            .font(BrandFonts.text(fixed: min(size, Self.largestText), weight: .medium))
            .foregroundStyle(Brand.labelOnDark)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }
}

extension View {
    /// Écran toujours allumé : la liste reste, sans dire ce qui a été bu. Un
    /// tap au repos réveille la montre, il ne note rien.
    func hidesDrinks(_ isDimmed: Bool) -> some View {
        redacted(reason: isDimmed ? .privacy : [])
            .allowsHitTesting(!isDimmed)
    }
}

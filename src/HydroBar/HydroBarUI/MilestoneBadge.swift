//
//  MilestoneBadge.swift
//  HydroBar
//
//  Le médaillon d'un jalon : un disque d'eau clair, liseré de verre, chiffre
//  gravé en bleu nuit (pas de texte blanc sur le bleu d'eau). Partagé par
//  l'iPhone et le Mac.
//

import SwiftUI

struct MilestoneBadge: View {
    let milestone: Milestone
    var earned = true
    var size: CGFloat = 72

    /// #9be3ff → #64d2ff, et un chiffre #062042 pour le contraste.
    private static let top = Color(red: 0.61, green: 0.89, blue: 1.0)
    private static let bottom = Color(red: 0.39, green: 0.82, blue: 1.0)
    private static let ink = Color(red: 0.02, green: 0.13, blue: 0.26)
    /// Pas encore gagné : un voile, blanc, ou d'encre sur la feutrine de jour.
    #if os(iOS)
    private static let unearned = Brand.labelOnDark
    #else
    private static let unearned = Color.white
    #endif

    @Environment(\.isFelt) private var isFelt
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        face
            .frame(width: size, height: size)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: milestone.title))
            .accessibilityValue(earned
                                ? Text("Earned", comment: "VoiceOver value of an earned milestone")
                                : Text("Not yet", comment: "VoiceOver value of a milestone not reached yet"))
    }

    @ViewBuilder private var face: some View {
        if isFelt { felt } else { glass }
    }

    /// Obtenu : un rond de feutrine miel, posé, chiffre marine. À venir : la même découpe,
    /// pâle et à plat ; le chiffre reste lisible.
    private var felt: some View {
        let palette = FeltPalette.of(scheme)
        return numeral(Color(earned ? FeltPalette.day.ink : palette.ink2))
            .frame(width: size, height: size)
            .background { FeltFill(.capsule, earned ? \.pace : \.rail, lift: earned ? .piece : .badge) }
    }

    private var glass: some View {
        ZStack {
            Circle()
                .fill(earned
                      ? AnyShapeStyle(LinearGradient(colors: [Self.top, Self.bottom], startPoint: .top, endPoint: .bottom))
                      : AnyShapeStyle(Self.unearned.opacity(0.06)))
            Circle()
                .strokeBorder((earned ? Color.white : Self.unearned).opacity(earned ? 0.55 : 0.14), lineWidth: max(1, size / 60))
            Circle()
                .inset(by: size * 0.12)
                .strokeBorder((earned ? Self.ink : Self.unearned).opacity(earned ? 0.14 : 0.06), lineWidth: 1)
            numeral(earned ? Self.ink : Self.unearned.opacity(0.4))
        }
    }

    private func numeral(_ color: Color) -> some View {
        Text(verbatim: milestone.badgeText)
            .font(numeralFont)
            .monospacedDigit()
            .foregroundStyle(color)
    }

    private var numeralFont: Font {
        let scale: CGFloat = milestone.badgeText.count >= 3 ? 0.3 : 0.4
        #if os(iOS)
        return BrandFonts.display(size * scale, weight: .heavy, relativeTo: .largeTitle)
        #else
        return .system(size: size * scale, weight: .heavy, design: .rounded)
        #endif
    }
}

//
//  NotificationPlate.swift
//  HydroBariOS
//
//  La plaque de notification du site (§ 4.3) : vitre `plate`, icône de
//  l'app, titre, message, et au besoin l'heure à droite du titre et un
//  bouton d'action en pastille. Deux tailles : le bandeau « Annuler » du
//  journal et l'aperçu des rappels de l'accueil.
//

import SwiftUI

struct NotificationPlate: View {
    enum Size {
        /// Bandeau compact posé au-dessus du journal, avec son ombre.
        case banner
        /// Aperçu de l'accueil, à la taille d'une vraie notification.
        case preview
    }

    let title: String
    let time: String?
    let message: String
    let size: Size
    let actionTitle: String?
    let action: () -> Void
    /// Bandeau : le glyphe suit Dynamic Type dans un carré fixe de 38 pt.
    @Environment(\.cardStyle) private var style
    @ScaledMetric(relativeTo: .body) private var bannerGlyphSize: CGFloat = 18
    /// Aperçu : c'est le carré de l'icône qui suit Dynamic Type.
    @ScaledMetric(relativeTo: .body) private var previewIconSize: CGFloat = 48

    init(title: String, time: String? = nil, message: String, size: Size = .banner,
         actionTitle: String? = nil, action: @escaping () -> Void = {}) {
        self.title = title
        self.time = time
        self.message = message
        self.size = size
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        switch size {
        case .banner:
            content
                .padding(12)
                .cardSurface(.plate, tint: .raised)
                .shadow(color: .black.opacity(style == .glass || style == .solid ? 0.26 : 0),
                        radius: 20, y: 18)
        case .preview:
            content
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background { Color.clear.cardSurface(.plate, tint: .raised) }
        }
    }

    private var content: some View {
        HStack(alignment: size == .preview ? .top : .center, spacing: 12) {
            icon
            VStack(alignment: .leading, spacing: size == .preview ? 3 : 1) {
                titleRow
                Text(verbatim: message)
                    .font(size == .preview ? BrandFonts.text(17, relativeTo: .body)
                                           : BrandFonts.text(15, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark2)
                    .lineLimit(size == .preview ? nil : 2)
                    .fixedSize(horizontal: false, vertical: size == .preview)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let actionTitle {
                actionButton(actionTitle)
            }
        }
    }

    /// `Image("AppIcon")` n'est pas accessible : une goutte blanche dans un
    /// carré arrondi `action` en tient lieu.
    @ViewBuilder
    private var icon: some View {
        let glyph = Image(systemName: "drop.fill").foregroundStyle(Brand.labelOnAction)
        switch size {
        case .banner:
            glyph
                .font(.system(size: bannerGlyphSize, weight: .semibold))
                .frame(width: 38, height: 38)
                .background {
                    PieceFill(RoundedRectangle(cornerRadius: 9, style: .continuous), Brand.action,
                              felt: FeltFill(.rounded(9), \.action, lift: .badge))
                }
                .accessibilityHidden(true)
        case .preview:
            let tile = RoundedRectangle(cornerRadius: previewIconSize * 0.24, style: .continuous)
            glyph
                // Le glyphe suit la tuile (qui suit Dynamic Type), sans plus.
                .font(.system(size: previewIconSize * 0.42, weight: .semibold))
                .frame(width: previewIconSize, height: previewIconSize)
                .background { PieceFill(tile, Brand.action, felt: FeltFill(.rounded(previewIconSize * 0.24), \.action, lift: .badge)) }
                // Liseré de l'icône, à 18 % : propre à la tuile, pas de jeton.
                .overlay { GlassRim(tile, Color.white.opacity(0.18)) }
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private var titleRow: some View {
        let titleText = Text(verbatim: title)
            .font(size == .preview ? BrandFonts.text(17, weight: .bold, relativeTo: .headline)
                                   : BrandFonts.text(15, weight: .bold, relativeTo: .subheadline))
            .foregroundStyle(Brand.labelOnDark)
        if let time {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                titleText
                    .lineLimit(1)
                Spacer(minLength: 0)
                Text(verbatim: time)
                    .font(BrandFonts.text(13, weight: .medium, relativeTo: .footnote))
                    .foregroundStyle(Brand.labelOnDark2)
                    .monospacedDigit()
            }
        } else {
            titleText
        }
    }

    private func actionButton(_ actionTitle: String) -> some View {
        Button(action: action) {
            Text(verbatim: actionTitle)
                .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background {
                    PieceFill(RoundedRectangle(cornerRadius: 8, style: .continuous), Brand.pillFill, felt: FeltFill(.capsule, \.key))
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
    }
}

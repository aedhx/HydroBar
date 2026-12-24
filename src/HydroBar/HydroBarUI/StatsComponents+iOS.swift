//
//  StatsComponents+iOS.swift
//  HydroBar
//
//  Ce que les statistiques n'emploient que sur iPhone : les polices du site
//  et la vitre des cartes.
//

#if os(iOS)
import SwiftUI

/// Textes des statistiques sur iPhone : Instrument Sans, Dynamic Type.
enum StatsFont {
    static let caption = BrandFonts.text(13, relativeTo: .caption)
    static let captionMedium = BrandFonts.text(13, weight: .medium, relativeTo: .caption)
    static let controlMedium = BrandFonts.text(15, weight: .medium, relativeTo: .body)
    static let callout = BrandFonts.text(14, relativeTo: .callout)
    static let calloutMedium = BrandFonts.text(14, weight: .medium, relativeTo: .callout)
    static let calloutEmphasis = BrandFonts.text(14, weight: .semibold, relativeTo: .callout)
    static let footnote = BrandFonts.text(12, relativeTo: .footnote)
    /// La même police, pour mesurer un texte (`DashboardTextWidth`).
    static func footnoteUIFont(_ size: DynamicTypeSize) -> UIFont {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size))
        return UIFontMetrics(forTextStyle: .footnote).scaledFont(for: BrandFonts.textUIFont(12), compatibleWith: traits)
    }
    static let footnoteEmphasis = BrandFonts.text(12, weight: .semibold, relativeTo: .footnote)
}

extension View {
    /// Vitre sombre du site pour une carte ou une tuile de statistiques.
    func statCardBackground(_ level: SurfaceLevel = .card) -> some View {
        cardSurface(level)
    }
}

/// Une période sans prise : sous la Feutrine, le message et son bouton se posent
/// sur une carte ; à même le ciel, ils seraient trop pâles.
struct FeltEmptyCard: ViewModifier {
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        if isFelt { content.padding(.vertical, 6).frame(maxWidth: .infinity).statCardBackground() } else { content }
    }
}
#endif

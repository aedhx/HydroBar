//
//  StatsComponents+iOS.swift
//  HydroBar
//
//  Ce que les statistiques n'emploient que sur iPhone : les polices du site,
//  la vitre des cartes et la rampe de couleurs de la heatmap.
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
    static let footnoteEmphasis = BrandFonts.text(12, weight: .semibold, relativeTo: .footnote)
}

extension View {
    /// Vitre sombre du site pour une carte ou une tuile de statistiques.
    func statCardBackground() -> some View {
        glassPane(.dark, cornerRadius: 22)
    }
}

extension MonthlyHeatmapView {
    /// Comme la bande des 7 jours du widget : case vide en voile clair,
    /// jour entamé en eau d'autant plus franche qu'il approche de
    /// l'objectif, vert seulement à l'objectif atteint (goalLight à 150 %).
    static func siteColor(forPercentage percentage: Double) -> Color {
        if percentage <= 0 { return Brand.emptyCell }
        if percentage >= 1.5 { return Brand.goalLight }
        if percentage >= 1.0 { return Brand.goal }
        return Brand.waterLight.opacity(0.25 + 0.6 * percentage)
    }
}
#endif

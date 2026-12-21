//
//  MilestoneShareCard.swift
//  HydroBariOS
//
//  La carte à partager d'un jalon : fond du site, médaillon, titre, « HydroBar ».
//  Rendue une fois par ImageRenderer, à l'échelle 3 explicite.
//

import SwiftUI

enum MilestoneShareCard {
    @MainActor
    static func image(for milestone: Milestone) -> Image? {
        let renderer = ImageRenderer(content: card(milestone))
        renderer.scale = 3
        guard let image = renderer.uiImage else { return nil }
        return Image(uiImage: image)
    }

    @MainActor
    private static func card(_ milestone: Milestone) -> some View {
        VStack(spacing: 18) {
            MilestoneBadge(milestone: milestone, size: 170)
            Text(verbatim: milestone.title)
                .font(BrandFonts.display(30, weight: .bold, relativeTo: .title))
                .foregroundStyle(Brand.labelOnDark)
            Text(verbatim: milestone.subtitle)
                .font(BrandFonts.text(17, relativeTo: .body))
                .foregroundStyle(Brand.labelOnDark2)
            Text(verbatim: "HydroBar")
                .font(BrandFonts.display(15, weight: .semibold, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
                .padding(.top, 8)
        }
        .padding(32)
        .frame(width: 400, height: 400)
        // Fond opaque : `matDeep` est translucide et sortirait transparent du rendu.
        .background(Color(red: 14 / 255, green: 16 / 255, blue: 22 / 255))
        .environment(\.colorScheme, .dark)
    }
}

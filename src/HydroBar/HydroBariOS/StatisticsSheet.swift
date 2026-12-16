//
//  StatisticsSheet.swift
//  HydroBariOS
//
//  Les statistiques du Mac, en feuille grande hauteur.
//

import SwiftUI

struct StatisticsSheet: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss
    /// `StatisticsView` ne s'en sert pas pour naviguer (le retour du Mac vit
    /// dans MainView) : une valeur fixe suffit, la feuille se ferme par « Done ».
    @State private var currentView: ViewType = .statistics
    #if DEBUG
    @State private var scrollPosition = ScrollPosition()
    #endif

    var body: some View {
        NavigationStack {
            ScrollView {
                StatisticsView(manager: manager, currentView: $currentView)
                    .padding(Theme.Spacing.inset)
            }
            #if DEBUG
            .scrollPosition($scrollPosition)
            .task { await debugScroll() }
            #endif
            .navigationTitle(Text("Statistics", comment: "Title for statistics view"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Statistics", comment: "Title for statistics view")
                        .font(BrandFonts.display(18, relativeTo: .headline))
                        .accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done", comment: "Onboarding navigation")) { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
        .presentationBackground { WallpaperView(style: manager.effectiveWallpaper) }
        .preferredColorScheme(.dark)
    }

    #if DEBUG
    /// Debug : `-HBStatsAnchor heatmap|recap|end` fait défiler la feuille
    /// (captures de recette).
    private func debugScroll() async {
        guard let anchor = UserDefaults.standard.string(forKey: "HBStatsAnchor") else { return }
        try? await Task.sleep(for: .seconds(1))
        switch anchor {
        case "heatmap": scrollPosition.scrollTo(y: 800)
        case "recap": scrollPosition.scrollTo(y: 1400)
        default: scrollPosition.scrollTo(edge: .bottom)
        }
    }
    #endif
}

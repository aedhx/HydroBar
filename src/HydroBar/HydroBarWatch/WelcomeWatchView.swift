//
//  WelcomeWatchView.swift
//  HydroBarWatch
//
//  Le premier lancement (spec Apple Watch § 4) : l'iPhone n'a encore rien
//  envoyé. Rien de la montre ici : il se rend aussi sur le Mac.
//

import SwiftUI

struct WelcomeWatchView: View {
    static let textSize: CGFloat = 16

    /// Texte dynamique compris.
    let size: CGFloat

    var body: some View {
        // Le texte d'abord : l'anneau cède la place, puis l'écran défile.
        ViewThatFits(in: .vertical) {
            withRing(68)
            withRing(46)
            texts
            ScrollView { texts }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 10)
        .background {
            LinearGradient(colors: [Brand.water.opacity(0.32), .clear], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.6))
                .background(.black)
                .ignoresSafeArea()
        }
    }

    private func withRing(_ diameter: CGFloat) -> some View {
        VStack(spacing: 8) {
            ring
                .frame(width: diameter, height: diameter)
            texts
        }
    }

    /// L'anneau de la marque : un dessin, pas une mesure.
    private var ring: some View {
        WaterRingView(state: WaterRingState(progress: 0.7, paceFraction: nil, tiltRadians: 0, wavePhase: 0.9,
                                            isGoalReached: false, bubbles: false),
                      percentText: "", accessibilityLabel: "HydroBar")
            .accessibilityHidden(true)
    }

    var texts: some View {
        let size = min(size, WatchNote.largestText)
        return VStack(spacing: 4) {
            Text("Open HydroBar on your iPhone to begin.", comment: "Watch: nothing received from the iPhone yet")
                .font(BrandFonts.text(fixed: size, weight: .semibold))
                .foregroundStyle(Brand.labelOnDark)
            // Sans cela, ouvrir une app absente ou ancienne ne commencerait rien.
            Text("It must be installed there and up to date.",
                 comment: "Watch: under “Open HydroBar on your iPhone to begin.”; it is the HydroBar app")
                .font(BrandFonts.text(fixed: size * 0.82))
                .foregroundStyle(Brand.labelOnDark2)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
}

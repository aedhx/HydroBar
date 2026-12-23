//
//  HydroBarWatchApp.swift
//  HydroBarWatch
//
//  Point d'entrée de l'app de la montre, satellite de l'iPhone (spec § 2).
//  Coquille : l'anneau de la marque avec des chiffres d'exemple, en attendant
//  les vrais écrans.
//

import SwiftUI

@main
struct HydroBarWatchApp: App {
    @WKApplicationDelegateAdaptor private var delegate: WatchAppDelegate
    @Environment(\.scenePhase) private var scenePhase

    init() {
        BrandFonts.register()
    }

    var body: some Scene {
        WindowGroup {
            ShellRing(progress: HydrationSnapshot.placeholder.rawProgress)
        }
        // `initial` : la scène peut naître déjà active.
        .onChange(of: scenePhase == .active, initial: true) { _, isActive in
            PhoneLink.shared.screenChanged(isActive: isActive)
        }
    }
}

private struct ShellRing: View {
    let progress: Double

    var body: some View {
        WaterRingView(state: WaterRingState(progress: progress, paceFraction: nil, tiltRadians: 0, wavePhase: 0.9,
                                            isGoalReached: GoalReach.isReached(ratio: progress), bubbles: false),
                      accessibilityLabel: ProgressPercent.localized(progress))
            .padding()
    }
}

#Preview {
    ShellRing(progress: HydrationSnapshot.placeholder.rawProgress)
}

//
//  HydroBarWatchApp.swift
//  HydroBarWatch
//
//  Point d'entrée de l'app de la montre, satellite de l'iPhone (spec § 2).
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
            TodayWatchView()
        }
        // `initial` : la scène peut naître déjà active.
        .onChange(of: scenePhase == .active, initial: true) { _, isActive in
            PhoneLink.shared.screenChanged(isActive: isActive)
        }
    }
}

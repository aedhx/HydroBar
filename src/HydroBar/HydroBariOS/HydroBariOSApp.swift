//
//  HydroBariOSApp.swift
//  HydroBariOS
//
//  Point d'entrée de l'app iPhone : un seul écran, comme le popover Mac.
//

import SwiftUI

@main
struct HydroBariOSApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        BrandFonts.register()
    }

    var body: some Scene {
        WindowGroup {
            RootView(manager: .shared)
        }
        .backgroundTask(.appRefresh(BackgroundRefresh.identifier)) {
            await MainActor.run {
                HydrationManager.shared.catchUp()
                HydrationManager.shared.flushPendingWrites()
            }
            BackgroundRefresh.schedule()
        }
    }
}

/// Écran Aujourd'hui, accueil au premier lancement, rattrapage au retour au
/// premier plan et écriture sur disque au départ en arrière-plan.
struct RootView: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.scenePhase) private var scenePhase
    @State private var showsOnboarding = false

    var body: some View {
        // Vitre sombre partout (spec § 2), quel que soit le réglage du système.
        TodayView(manager: manager, initialSheet: Self.debugInitialSheet, isCovered: showsOnboarding)
            .preferredColorScheme(.dark)
            .fullScreenCover(isPresented: $showsOnboarding) {
                OnboardingView(manager: manager) {
                    UserDefaults.standard.set(true, forKey: OnboardingGate.completedKey)
                    showsOnboarding = false
                }
                .preferredColorScheme(.dark)
            }
            .onAppear {
                let defaults = UserDefaults.standard
                if Self.debugScreen == "onboarding" {
                    // Accueil forcé pour les captures, sans toucher à hasCompletedOnboarding.
                    showsOnboarding = true
                    return
                }
                showsOnboarding = OnboardingGate.isNeeded(
                    completed: defaults.bool(forKey: OnboardingGate.completedKey),
                    hasEvents: !manager.log.events.isEmpty,
                    hasStoredGoal: defaults.object(forKey: "targetMl") != nil,
                    hasStoredPresets: defaults.object(forKey: "presetsMl") != nil)
            }
            .onChange(of: scenePhase) { _, phase in
                switch phase {
                case .active: manager.catchUp()
                case .background:
                    manager.flushPendingWrites()
                    BackgroundRefresh.schedule()
                default: break
                }
            }
    }
    /// Debug : l'argument de lancement `-HBScreen today|log|stats|settings|onboarding`
    /// (domaine des arguments de UserDefaults) ouvre directement un écran,
    /// pour les captures au simulateur. Toujours nil en Release.
    private static var debugScreen: String? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "HBScreen")
        #else
        nil
        #endif
    }

    private static var debugInitialSheet: TodayView.InitialSheet {
        switch debugScreen {
        case "log": .log
        case "stats": .statistics
        case "settings": .settings
        default: .none
        }
    }
}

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
        TodayView(manager: manager)
            .fullScreenCover(isPresented: $showsOnboarding) {
                OnboardingView(manager: manager) {
                    UserDefaults.standard.set(true, forKey: OnboardingGate.completedKey)
                    showsOnboarding = false
                }
            }
            .onAppear {
                let defaults = UserDefaults.standard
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
}

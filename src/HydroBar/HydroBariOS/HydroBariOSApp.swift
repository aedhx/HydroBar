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
        Self.applyDebugUsageReasonReset()
        Self.applyDebugSupportNudgeReset()
    }

    /// Debug : `-HBResetUsageReason YES` efface la raison et le drapeau « déjà
    /// demandé » enregistrés, avant le premier rendu, pour rejouer la carte
    /// d'Aujourd'hui sans passer `-usageReasonAsked NO` (qui masquerait
    /// l'écriture de « Plus tard »). Absent de Release.
    private static func applyDebugUsageReasonReset() {
        #if DEBUG
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: "HBResetUsageReason") else { return }
        defaults.removeObject(forKey: "usageReason")
        defaults.removeObject(forKey: "usageReasonAsked")
        #endif
    }

    /// Debug : `-HBSupportNudge YES` efface le drapeau « mention déjà vue » et
    /// force la carte Soutien d'Aujourd'hui, même sous 7 jours. Absent de Release.
    private static func applyDebugSupportNudgeReset() {
        #if DEBUG
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: "HBSupportNudge") else { return }
        defaults.removeObject(forKey: SupportNudge.shownKey)
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView(manager: .shared)
                // Créé et démarré par l'AppDelegate, à chaque lancement.
                .environmentObject(appDelegate.support)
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
    /// Le voile de lancement : visible au premier rendu, sauf s'il a déjà
    /// joué dans ce processus ou avec « Réduire les animations ».
    @State private var showsLaunchVeil = !Self.didPlayLaunchVeil && !UIAccessibility.isReduceMotionEnabled
    /// Une fois par lancement du processus, pas à chaque retour au premier
    /// plan ni à chaque nouvelle scène.
    @MainActor private static var didPlayLaunchVeil = false

    var body: some View {
        // Vitre sombre partout (spec § 2), quel que soit le réglage du système.
        TodayView(manager: manager, initialSheet: Self.debugInitialSheet,
                  settingsDestination: Self.debugSettingsDestination, isCovered: showsOnboarding)
            .preferredColorScheme(.dark)
            // Teinte de l'anneau et de l'eau (pack Soutien) ; les feuilles et l'accueil en héritent.
            .ringTheme(manager.effectiveRingTheme)
            .modifier(LaunchVeil(isShown: showsLaunchVeil))
            .fullScreenCover(isPresented: $showsOnboarding) {
                OnboardingView(manager: manager) {
                    UserDefaults.standard.set(true, forKey: OnboardingGate.completedKey)
                    showsOnboarding = false
                }
                .preferredColorScheme(.dark)
                // L'accueil s'ouvre au-dessus du voile de l'écran : il porte
                // le sien, qui s'efface en même temps.
                .modifier(LaunchVeil(isShown: showsLaunchVeil))
            }
            .onAppear {
                // Même règle que la carte « Qu'est-ce qui vous amène ? »
                // (HydrationManager+UsageReason.swift).
                let needsOnboarding = Self.debugScreen == "onboarding" || !manager.onboardingIsSettled
                // Accueil forcé (`-HBScreen onboarding`) pour les captures,
                // sans toucher à hasCompletedOnboarding.
                if needsOnboarding && showsLaunchVeil {
                    // Sous le voile, l'accueil est déjà là quand il s'efface,
                    // au lieu de monter par-dessus l'écran Aujourd'hui.
                    var instant = Transaction()
                    instant.disablesAnimations = true
                    withTransaction(instant) { showsOnboarding = true }
                } else {
                    showsOnboarding = needsOnboarding
                }
                liftLaunchVeil()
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
    /// L'écran de lancement est le bleu marine `LaunchBackground` ; l'app
    /// s'ouvre sur un fond d'écran dont le haut est sarcelle. Le voile, de la
    /// même couleur, s'efface en 0,4 s sur la courbe du site : le passage de
    /// l'un à l'autre devient continu.
    private func liftLaunchVeil() {
        Self.didPlayLaunchVeil = true
        guard showsLaunchVeil else { return }
        withAnimation(Brand.uiCurve(0.4)) { showsLaunchVeil = false }
    }

    /// Debug : l'argument de lancement `-HBScreen today|log|stats|settings|streak|appearance|support|onboarding`
    /// (domaine des arguments de UserDefaults) ouvre directement un écran,
    /// pour les captures au simulateur. Toujours nil en Release.
    private static var debugScreen: String? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "HBScreen")
        #else
        nil
        #endif
    }

    private static var debugSettingsDestination: SettingsDestination? {
        switch debugScreen {
        case "appearance": .appearance
        case "support": .support
        default: nil
        }
    }

    private static var debugInitialSheet: TodayView.InitialSheet {
        switch debugScreen {
        case "log": .log
        case "stats": .statistics
        case "settings", "appearance", "support": .settings
        case "streak": .streak
        default: .none
        }
    }
}


/// Le voile bleu marine du lancement, posé par-dessus l'écran. Il ne capte
/// aucun toucher (même pendant son effacement), VoiceOver l'ignore, et il
/// quitte la hiérarchie une fois effacé.
private struct LaunchVeil: ViewModifier {
    let isShown: Bool

    func body(content: Content) -> some View {
        content.overlay {
            if isShown {
                Color("LaunchBackground")
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .transition(.opacity)
            }
        }
    }
}

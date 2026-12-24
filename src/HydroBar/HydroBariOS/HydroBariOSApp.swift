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
        #if DEBUG
        CoachDebug.resetIfRequested()
        #endif
        // Avant tout rendu : TipKit doit être configuré avant la première astuce.
        TodayTips.configure()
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
        defaults.removeObject(forKey: UsageReasonStore.suggestionsOffKey)
        defaults.removeObject(forKey: DeviceOnlyKeys.usageReasonMedical)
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
            // D'abord : interrompue par le système, la tâche ne se
            // reprogrammerait plus.
            BackgroundRefresh.schedule()
            await MainActor.run {
                HydrationManager.shared.catchUp()
                HydrationManager.shared.flushPendingWrites()
            }
            await SanteRefresh.run()
        }
    }
}

/// Pager Aujourd'hui / Tableau de bord, accueil au premier lancement,
/// rattrapage au retour au premier plan et écriture sur disque au départ
/// en arrière-plan.
struct RootView: View {
    /// Les deux pages côte à côte (spec § 5). Non mémorisée : l'app s'ouvre
    /// toujours sur Aujourd'hui.
    enum Page: Int, CaseIterable, Hashable {
        case today, dashboard
    }

    @State private var page: Page = RootView.initialPage
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @ObservedObject var manager: HydrationManager
    /// La question du nouveau compte iCloud. Seul ce drapeau du coordinateur
    /// est suivi : observer tout le coordinateur redessinerait l'écran à
    /// chaque changement d'état de la synchro.
    @State private var asksAboutNewAccount = false
    @Environment(\.scenePhase) private var scenePhase
    @State private var showsOnboarding = false
    /// « Voir les défis » de l'accueil : le choix des défis s'ouvre une fois
    /// l'accueil descendu (spec 2026-12-21 § 2.3, écart 1).
    @State private var opensChallengesAfterOnboarding = false
    @State private var showsChallengeChooser = false
    /// La carte de jalon à l'écran. `TodayView` décide quand l'ouvrir ; elle
    /// se dessine ici pour couvrir tout l'écran, zones de sécurité comprises.
    @State private var presentedMilestone: Milestone?
    /// Le voile de lancement : visible au premier rendu, sauf s'il a déjà
    /// joué dans ce processus ou avec « Réduire les animations ».
    @State private var showsLaunchVeil = !Self.didPlayLaunchVeil && !UIAccessibility.isReduceMotionEnabled
    /// Une fois par lancement du processus, pas à chaque retour au premier
    /// plan ni à chaque nouvelle scène.
    @MainActor private static var didPlayLaunchVeil = false

    var body: some View {
        // Le fond d'écran est derrière le pager, pas dans chaque page : il
        // reste continu pendant le geste.
        TabView(selection: $page) {
            TodayView(manager: manager, initialSheet: Self.debugInitialSheet,
                      settingsDestination: Self.debugSettingsDestination,
                      isCovered: showsOnboarding || showsChallengeChooser || page != .today,
                      presentedMilestone: $presentedMilestone) {
                withAnimation(reduceMotion ? nil : Brand.uiCurve(0.45)) { page = .dashboard }
            }
            .padding(.bottom, PageDots.height)
            .tag(Page.today)
            DashboardPage(manager: manager)
                .padding(.bottom, PageDots.height)
                .tag(Page.dashboard)
        }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .gatedSensoryFeedback(.selection, trigger: page)
            // Le pager coupe ce qui dépasse de lui : il va jusqu'au bord de
            // l'écran, sous les points, pour que l'ombre de la vitre s'y
            // fonde. Chaque page laisse elle-même leur place aux points.
            .ignoresSafeArea(.container, edges: .bottom)
            .overlay(alignment: .bottom) {
                PageDots(count: Page.allCases.count,
                         selection: Binding(get: { page.rawValue },
                                            set: { page = Page(rawValue: $0) ?? .today }),
                         isOnSea: page == .today)
            }
            .background { ThemedWallpaper(style: manager.effectiveWallpaper, hasSea: page == .today, hasStars: page == .today).ignoresSafeArea() }
            // Sous la carte, rien n'est lu : ni les pages, ni les points du pager.
            .accessibilityHidden(shownMilestone != nil)
            .overlay { milestoneCard }
            // Verre : vitre sombre partout (spec § 2), quel que soit le réglage du
            // système. Feutrine : l'apparence du système.
            .themedColorScheme()
            .background { FeltSceneTrait() }
            .modifier(FeltReserveKeeper())
            // Le thème et le style de carte effectif, hérité par les feuilles ; l'accueil,
            // plein écran hors de cette vue, le reçoit de son propre modificateur.
            .modifier(CardStyleRoot())
            // Teinte de l'anneau et de l'eau (pack Soutien) ; les feuilles et l'accueil en héritent.
            .ringTheme(manager.effectiveRingTheme)
            .modifier(LaunchVeil(isShown: showsLaunchVeil))
            .fullScreenCover(isPresented: $showsOnboarding, onDismiss: openChallengesIfAsked) {
                OnboardingView(manager: manager, onFinish: {
                    OnboardingGate.noteFinished(in: .standard)
                    showsOnboarding = false
                }, onShowChallenges: { opensChallengesAfterOnboarding = true })
                .themedColorScheme()
                .modifier(CardStyleRoot())
                // L'accueil s'ouvre au-dessus du voile de l'écran : il porte
                // le sien, qui s'efface en même temps.
                .modifier(LaunchVeil(isShown: showsLaunchVeil))
            }
            .sheet(isPresented: $showsChallengeChooser) { ChallengeChooserSheet(manager: manager) }
            .alert(Text("New iCloud account. Merge your data with this account?",
                        comment: "Question when the device signs in to another iCloud account"),
                   isPresented: $asksAboutNewAccount) {
                Button(String(localized: "Merge", comment: "Button: merge local data with the new iCloud account")) {
                    Task { await AppSync.coordinator.resolveNewAccount(merge: true) }
                }
                Button(String(localized: "Keep Separate", comment: "Button: do not merge with the new iCloud account"),
                       role: .cancel) {
                    Task { await AppSync.coordinator.resolveNewAccount(merge: false) }
                }
            } message: {
                Text("Keep Separate turns iCloud sync off on this device. Your data stays here.",
                     comment: "Explanation of the new iCloud account question")
            }
            .onReceive(AppSync.coordinator.$pendingAccountQuestion.removeDuplicates()) { asksAboutNewAccount = $0 }
            .onAppear {
                let needsOnboarding = onboardingIsNeeded()
                // Premier lancement avec une synchro qui démarre : elle peut
                // apporter les réglages et le journal du Mac. On l'attend au
                // plus 3 s sous le voile (spec § 7) ; si des données arrivent,
                // l'accueil est sauté. Synchro coupée (build non signé,
                // `-HBSync off`) : décision immédiate, comme avant.
                guard needsOnboarding, Self.debugScreen != "onboarding", AppSync.coordinator.isAwaitingFirstFetch else {
                    return showOnboardingIfNeeded(needsOnboarding)
                }
                Task {
                    await AppSync.coordinator.waitForFirstFetch(timeout: .seconds(3))
                    showOnboardingIfNeeded(onboardingIsNeeded())
                }
            }
            .task { await SanteRefresh.run() }
            #if DEBUG
            .task { CardExport.runIfAsked(manager: manager) }
            #endif
            // Hors premier plan, plus aucune vibration tenue (spec Sensations § 4).
            .onChange(of: scenePhase) { _, phase in
                if phase != .active { HapticsService.shared.stopContinuous() }
            }
            .onChange(of: scenePhase) { _, phase in
                switch phase {
                case .active:
                    manager.catchUp()
                    // Les prises de l'autre appareil, au plus une fois toutes les 30 s.
                    AppSync.coordinator.requestFetchIfStale()
                    Task { await SanteRefresh.run() }
                case .background:
                    manager.flushPendingWrites()
                    BackgroundRefresh.schedule()
                default: break
                }
            }
    }

    private var shownMilestone: Milestone? { manager.showStreak ? presentedMilestone : nil }

    @ViewBuilder
    private var milestoneCard: some View {
        if let milestone = shownMilestone {
            MilestoneOverlay(milestone: milestone, shares: manager.weekShares(),
                             recall: manager.usageReason?.recall) {
                manager.milestones.markCelebrated(milestone)
                withAnimation(.easeOut(duration: 0.2)) { presentedMilestone = nil }
            }
            .id(milestone)
            .transition(.opacity)
        }
    }

    /// Pose l'accueil (sous le voile, s'il est encore là) puis lève le voile.
    private func showOnboardingIfNeeded(_ needsOnboarding: Bool) {
        noteOnboardingStart(needsOnboarding)
        if needsOnboarding && showsLaunchVeil {
            // Sous le voile, l'accueil est déjà là quand il s'efface,
            // au lieu de monter par-dessus l'écran Aujourd'hui.
            var instant = Transaction()
            instant.disablesAnimations = true
            withTransaction(instant) { showsOnboarding = true }
        } else {
            showsOnboarding = needsOnboarding
            // Accueil sauté (données venues du Mac) : rappels synchronisés
            // sur un iPhone jamais interrogé, la demande se fait ici.
            if !needsOnboarding { manager.refreshNotificationAuthorization() }
        }
        liftLaunchVeil()
    }

    /// Interrompu (app fermée avant « Terminé »), l'accueil revient au
    /// lancement suivant ; devenu inutile, il ne revient plus.
    private func noteOnboardingStart(_ needsOnboarding: Bool) {
        guard Self.debugScreen != "onboarding" else { return }
        if needsOnboarding {
            OnboardingGate.noteStarted(in: .standard)
        } else {
            OnboardingGate.forgetStart(in: .standard)
        }
    }

    /// Après « Voir les défis » : la feuille des défis, l'accueil fermé.
    private func openChallengesIfAsked() {
        guard opensChallengesAfterOnboarding else { return }
        opensChallengesAfterOnboarding = false
        showsChallengeChooser = true
    }

    /// Accueil forcé (`-HBScreen onboarding`) pour les captures, sans toucher
    /// à hasCompletedOnboarding ; sinon, seulement pour une installation vierge.
    private func onboardingIsNeeded() -> Bool {
        // Même règle que la carte « Qu'est-ce qui vous amène ? »
        // (HydrationManager+UsageReason.swift).
        Self.debugScreen == "onboarding" || !manager.onboardingIsSettled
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
    /// (domaine des arguments de UserDefaults) ouvre directement un écran (stats : la page du tableau de bord),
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
        case "settings", "appearance", "support": .settings
        case "streak": .streak
        default: .none
        }
    }

    /// `-HBPage dashboard` (ou `-HBScreen stats`) ouvre la page 2, pour les
    /// captures. Toujours Aujourd'hui en Release.
    private static var initialPage: Page {
        #if DEBUG
        if DashboardDebug.opensDashboard(arguments: ProcessInfo.processInfo.arguments) { return .dashboard }
        #endif
        return .today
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

//
//  SettingsSheet.swift
//  HydroBariOS
//
//  Réglages en listes iOS (spec § 3). Santé, objectif adaptatif, programmes
//  et défis forment une seconde section (spec Santé, `SantePage`).
//

import SwiftUI

/// Le thème réel du système. L'app force `.dark` à la racine (accueil en
/// vitre sombre) et ce choix se propage aux feuilles, y compris aux Réglages,
/// qui doivent suivre le système. L'écran n'est pas touché par ce forçage :
/// on lit son style, et la feuille le réapplique explicitement.
@MainActor
private final class SystemScheme: ObservableObject {
    @Published private(set) var scheme: ColorScheme = SystemScheme.current()

    private static func current() -> ColorScheme {
        let screen = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.screen }.first
        return screen?.traitCollection.userInterfaceStyle == .dark ? .dark : .light
    }

    func refresh() {
        let value = Self.current()
        if value != scheme { scheme = value }
    }
}

/// Suit le style du système en direct pendant que la feuille est ouverte.
/// La vue hérite du forçage sombre de la racine et la scène ne notifie pas
/// toujours (vérifié au simulateur : aucun rappel de `registerForTraitChanges`
/// quand le réglage change feuille ouverte). On garde l'observateur de trait
/// de la scène, et un sondage de 0,5 s de l'écran, seul à refléter le système,
/// couvre le reste. Le sondage vit et meurt avec la feuille.
private struct SystemStyleObserver: UIViewRepresentable {
    let onChange: @MainActor () -> Void

    func makeUIView(context: Context) -> ObserverView {
        let view = ObserverView()
        view.isHidden = true
        view.isUserInteractionEnabled = false
        view.onChange = onChange
        return view
    }

    func updateUIView(_ view: ObserverView, context: Context) { view.onChange = onChange }

    final class ObserverView: UIView {
        var onChange: @MainActor () -> Void = {}
        private var registration: (any UITraitChangeRegistration)?
        private var timer: Timer?

        private weak var registeredScene: UIWindowScene?

        override func willMove(toWindow newWindow: UIWindow?) {
            super.willMove(toWindow: newWindow)
            if newWindow == nil { tearDown() }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            tearDown()
            guard let scene = window?.windowScene else { return }
            registeredScene = scene
            registration = scene.registerForTraitChanges([UITraitUserInterfaceStyle.self]) {
                [weak self] (_: UIWindowScene, _: UITraitCollection) in
                self?.onChange()
            }
            // Mode `.common` : le sondage continue pendant le défilement du Form.
            let poll = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.onChange() }
            }
            poll.tolerance = 0.1
            RunLoop.main.add(poll, forMode: .common)
            timer = poll
        }

        /// Désinscrit réellement l'observateur de la scène (la mettre à nil
        /// ne suffit pas) et arrête le sondage.
        private func tearDown() {
            timer?.invalidate()
            timer = nil
            if let registration { registeredScene?.unregisterForTraitChanges(registration) }
            registration = nil
            registeredScene = nil
        }

        deinit { timer?.invalidate() }
    }
}

/// Pages des Réglages qu'on peut ouvrir directement (captures de recette).
enum SettingsDestination: Hashable {
    case appearance, support, hydration
}

struct SettingsSheet: View {
    @ObservedObject var manager: HydrationManager
    @State private var path: [SettingsDestination]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var system = SystemScheme()
    /// Debug `-HBSettings drinks|newDrink` (captures) : ouvre Réglages ›
    /// Boissons, et l'éditeur d'une nouvelle boisson. Toujours faux en Release.
    @State private var opensDebugDrinks = false
    /// Debug `-HBSettings data` : ouvre Réglages › Données (section iCloud).
    @State private var opensDebugData = false
    /// Le verre caché « Cul sec ! » (spec Sensations § 6.1).
    @State private var showsGlass = false
    /// Debug `-HBSettings health|adaptive|programs|challenges|coach|knowledge` : ouvre la page.
    @State private var debugSantePage: SantePage?

    init(manager: HydrationManager, initialDestination: SettingsDestination? = nil) {
        self.manager = manager
        var destination = initialDestination
        #if DEBUG
        let debug = UserDefaults.standard.string(forKey: "HBSettings")
        _opensDebugDrinks = State(initialValue: debug == "drinks" || debug == "newDrink")
        _opensDebugData = State(initialValue: debug == "data")
        // `-HBSettings appearance` : ouvre Réglages › Apparence.
        if debug == "appearance" { destination = destination ?? .appearance }
        // `-HBSettings hydration` : ouvre Réglages › Hydratation.
        if debug == "hydration" { destination = destination ?? .hydration }
        _debugSantePage = State(initialValue: debug.flatMap(SantePage.init(rawValue:)))
        #endif
        _path = State(initialValue: destination.map { [$0] } ?? [])
    }

    var body: some View {
        NavigationStack(path: $path) {
            Form {
                Section {
                    NavigationLink(value: SettingsDestination.hydration) {
                        Label { Text("Hydration", comment: "Settings tab") } icon: { Image(systemName: "drop.fill") }
                    }
                    NavigationLink { DrinksSettingsForm(manager: manager) } label: {
                        Label { Text("Drinks", comment: "Settings section and statistics card: drink types") }
                            icon: { Image(systemName: "cup.and.saucer.fill") }
                    }
                    NavigationLink { StreakSettingsForm(manager: manager) } label: {
                        Label { Text("Streak", comment: "Streak title: section, sheet or KPI label") } icon: { Image(systemName: "drop.circle") }
                    }
                    NavigationLink { RemindersSettingsForm(manager: manager) } label: {
                        Label { Text("Reminders", comment: "Settings tab") } icon: { Image(systemName: "bell.fill") }
                    }
                    NavigationLink { DaysSettingsForm(manager: manager) } label: {
                        Label { Text("Days", comment: "Settings section: days off and time off") } icon: { Image(systemName: "calendar") }
                    }
                    NavigationLink { DataSettingsForm(manager: manager) } label: {
                        Label { Text("Data", comment: "Settings section title for data export and import") }
                            icon: { Image(systemName: "externaldrive.fill") }
                    }
                    // Une seule page Apparence : thèmes, fonds et icônes du pack
                    // Soutien, et styles de cartes (gratuits, par appareil).
                    NavigationLink(value: SettingsDestination.appearance) {
                        Label { Text("Appearance", comment: "Settings section: look of the app") }
                            icon: { Image(systemName: "paintpalette.fill") }
                    }
                    NavigationLink(value: SettingsDestination.support) {
                        Label { Text("Support HydroBar", comment: "Settings section: the optional support pack") }
                            icon: { Image(systemName: "heart.fill") }
                    }
                }
                Section {
                    ForEach(SantePage.allCases) { page in
                        NavigationLink { page.destination(manager: manager) } label: { page.label }
                    }
                }
                HapticsSettingsSection()
                // Le verre caché, trouvable ici (spec Sensations § 6.1).
                Section {
                    Button { showsGlass = true } label: {
                        Label { Text("Bottoms Up!", comment: "Hidden glass easter egg (iPhone): Settings row and screen title; drink it all in one go") }
                            icon: { Image(systemName: "waterbottle.fill") }
                    }
                }
                Section {
                    LabeledContent {
                        Text(verbatim: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                    } label: {
                        Text("Version", comment: "Label for current app version")
                    }
                }
            }
            .fullScreenCover(isPresented: $showsGlass) { DrinkingGlassView(manager: manager) }
            .navigationDestination(isPresented: $opensDebugDrinks) {
                DrinksSettingsForm(manager: manager, editing: Self.debugOpensEditor ? .new : nil)
            }
            .navigationDestination(isPresented: $opensDebugData) {
                DataSettingsForm(manager: manager)
            }
            .navigationDestination(item: $debugSantePage) { page in
                page.destination(manager: manager)
            }
            .navigationDestination(for: SettingsDestination.self) { destination in
                switch destination {
                case .appearance: AppearanceSettingsForm(manager: manager)
                case .support: SupportSettingsForm(manager: manager)
                case .hydration: HydrationSettingsForm(manager: manager)
                }
            }
            .navigationTitle(Text("Settings", comment: "Title for settings view"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Settings", comment: "Title for settings view")
                        .font(BrandFonts.display(18, relativeTo: .headline))
                        .accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done", comment: "Onboarding navigation")) { dismiss() }
                }
            }
        }
        .tint(system.scheme == .dark ? Brand.waterLight : Brand.action)
        // Réapplique le thème du système (voir `SystemScheme`).
        .preferredColorScheme(system.scheme)
        .onAppear { system.refresh() }
        .background { SystemStyleObserver { system.refresh() } }
        .onChange(of: scenePhase) { _, _ in system.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            system.refresh()
        }
    }
}

private extension SettingsSheet {
    static var debugOpensEditor: Bool {
        #if DEBUG
        UserDefaults.standard.string(forKey: "HBSettings") == "newDrink"
        #else
        false
        #endif
    }
}

#Preview {
    SettingsSheet(manager: .shared)
}

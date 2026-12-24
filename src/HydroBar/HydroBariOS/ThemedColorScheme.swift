//
//  ThemedColorScheme.swift
//  HydroBariOS
//
//  L'apparence claire ou sombre de l'app selon son thème (spec 2026-12-24 § 1) :
//  le Verre est toujours sombre, la Feutrine suit le système, en direct.
//

import SwiftUI

extension View {
    /// Verre : sombre. Feutrine : l'apparence du système. À poser sur la racine
    /// et sur chaque feuille ou plein écran.
    func themedColorScheme() -> some View { modifier(ThemedColorScheme()) }

    /// Verre : cette partie de l'écran est sombre, quoi qu'il y ait autour.
    func darkUnderGlass() -> some View { modifier(DarkUnderGlass()) }

    /// Le Verre, même sous la Feutrine : les écrans qui restent ceux d'avant.
    func glassTheme() -> some View { modifier(CardStyleRoot(forced: .glass)) }

    /// Une feuille entière en Verre, avec ses pages poussées et les teintes de ses boutons.
    func glassSheet() -> some View { modifier(GlassSheet()) }

    /// Un contenu posé sur un voile sombre (la carte de jalon) garde les
    /// couleurs du Verre, même la Feutrine de jour.
    func alwaysOnDark() -> some View { environment(\.colorScheme, .dark).glassTheme() }
}

private struct GlassSheet: ViewModifier {
    @Environment(\.hasFeltSettings) private var hasFeltSettings

    func body(content: Content) -> some View {
        content.background { GlassSheetTrait(raisesContrast: hasFeltSettings) }.glassTheme()
    }
}

private struct DarkUnderGlass: ViewModifier {
    @Environment(\.isFelt) private var isFelt
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View { content.environment(\.colorScheme, isFelt ? scheme : .dark) }
}

/// Sous la Feutrine, l'apparence du système est dite en toutes lettres plutôt que
/// laissée à `nil`, pour deux raisons vues au simulateur :
/// - à `nil`, iOS choisit la barre d'état d'après le fond et la met en blanc sur
///   le ciel orange (2,2:1) ; dite claire, l'heure passe en noir ;
/// - une feuille déjà ouverte en Verre garde son sombre quand on lui rend `nil`.
///
/// Le Centre de contrôle et les réglages du système font passer la scène par
/// `.inactive` : on relit au retour. Reste le passage automatique au coucher du
/// soleil, app ouverte : une lecture toutes les 30 s suffit.
private struct ThemedColorScheme: ViewModifier {
    @Environment(\.isFelt) private var isFelt
    @Environment(\.scenePhase) private var scenePhase
    /// Partagé : l'écran et ses feuilles changent ensemble.
    @ObservedObject private var system = SystemScheme.shared

    func body(content: Content) -> some View {
        content
            .preferredColorScheme(isFelt ? system.scheme : .dark)
            .background { if isFelt { SystemStyleObserver(interval: 30) { system.refresh() } } }
            .onChange(of: isFelt, initial: true) { system.refresh() }
            .onChange(of: scenePhase) { system.refresh() }
    }
}

/// Le thème réel du système. L'app dit son apparence à la racine (`.dark` sous le
/// Verre) et ce choix se propage aux feuilles, y compris aux Réglages,
/// qui doivent suivre le système. L'écran n'est pas touché par ce forçage :
/// on lit son style, et la feuille le réapplique explicitement.
@MainActor
final class SystemScheme: ObservableObject {
    static let shared = SystemScheme()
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
/// de la scène, et un sondage de l'écran, seul à refléter le système, couvre
/// le reste : 0,5 s dans les Réglages. Le sondage vit et meurt avec la vue.
struct SystemStyleObserver: UIViewRepresentable {
    var interval: TimeInterval = 0.5
    let onChange: @MainActor () -> Void

    func makeUIView(context: Context) -> ObserverView {
        let view = ObserverView(interval: interval)
        view.isHidden = true
        view.isUserInteractionEnabled = false
        view.onChange = onChange
        return view
    }

    func updateUIView(_ view: ObserverView, context: Context) { view.onChange = onChange }

    final class ObserverView: UIView {
        var onChange: @MainActor () -> Void = {}
        private let interval: TimeInterval
        private var registration: (any UITraitChangeRegistration)?
        private var timer: Timer?

        private weak var registeredScene: UIWindowScene?

        init(interval: TimeInterval) {
            self.interval = interval
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) n'est pas utilisé") }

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
            let poll = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.onChange() }
            }
            poll.tolerance = interval / 5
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

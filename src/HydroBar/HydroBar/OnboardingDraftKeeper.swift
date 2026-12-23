//
//  OnboardingDraftKeeper.swift
//  HydroBar
//
//  Sur Mac, l'app s'utilise sans finir l'accueil : fermer sa fenêtre, ou
//  quitter l'app, garde ce que la personne a changé. Une valeur non touchée
//  n'est jamais écrite (`OnboardingDraft`).
//

import AppKit

final class OnboardingDraftKeeper: NSObject, NSWindowDelegate {
    private weak var window: NSWindow?
    private let drafting: OnboardingDraftHolder
    private let settings: any OnboardingSettings

    init(window: NSWindow, drafting: OnboardingDraftHolder, settings: any OnboardingSettings) {
        self.window = window
        self.drafting = drafting
        self.settings = settings
        super.init()
        window.delegate = self
    }

    /// Un champ en cours de frappe ne valide sa valeur qu'en perdant le focus,
    /// et SwiftUI ne la rend qu'un instant après.
    private static let commitDelay: TimeInterval = 0.1

    func windowWillClose(_ notification: Notification) {
        window?.makeFirstResponder(nil)
        // Forte exprès : la fenêtre et son contrôleur peuvent partir avant.
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.commitDelay) { self.save() }
    }

    /// L'app se termine au retour : l'attente se fait ici.
    func saveBeforeQuitting() {
        if let window, window.isVisible {
            window.makeFirstResponder(nil)
            RunLoop.main.run(until: Date(timeIntervalSinceNow: Self.commitDelay))
        }
        save()
    }

    private func save() { drafting.save(to: settings) }
}

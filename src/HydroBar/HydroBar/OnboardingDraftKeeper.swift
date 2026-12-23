//
//  OnboardingDraftKeeper.swift
//  HydroBar
//
//  Sur Mac, l'app s'utilise sans finir l'accueil : fermer sa fenêtre, passer
//  à une autre ou quitter l'app garde ce que la personne a changé. Une valeur
//  non touchée n'est jamais écrite (`OnboardingDraft`).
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

    func windowWillClose(_ notification: Notification) { save() }

    /// Écrit dès que la fenêtre passe derrière : gardé jusqu'à la fermeture, le
    /// brouillon écraserait un objectif changé depuis dans les Réglages ou sur
    /// l'iPhone. L'accueil reste ouvert, à la même étape ; il n'est pas fini.
    func windowDidResignKey(_ notification: Notification) { save() }

    func saveBeforeQuitting() { save() }

    private func save() {
        endEditing()
        drafting.save(to: settings)
    }

    /// Un champ en cours de frappe ne valide sa valeur qu'en perdant le focus,
    /// et SwiftUI n'en tient compte qu'à sa mise à jour suivante : la mise en
    /// page la fait tout de suite.
    private func endEditing() {
        // `NSText` : l'éditeur du champ. Un bouton choisi au clavier garde le focus.
        guard let window, window.firstResponder is NSText, window.makeFirstResponder(nil) else { return }
        window.contentView?.needsLayout = true
        window.contentView?.layoutSubtreeIfNeeded()
    }
}

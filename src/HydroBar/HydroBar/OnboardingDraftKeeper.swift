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

    func windowWillClose(_ notification: Notification) { saveTwice() }

    /// Écrit dès que la fenêtre passe derrière : gardé jusqu'à la fermeture, le
    /// brouillon écraserait un objectif changé depuis dans les Réglages ou sur
    /// l'iPhone. L'accueil reste ouvert, à la même étape ; il n'est pas fini.
    func windowDidResignKey(_ notification: Notification) { saveTwice() }

    /// L'app se termine au retour : l'attente se fait ici.
    func saveBeforeQuitting() {
        if endEditing() || awaitsLateCommit {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: Self.lateCommitDelay))
        }
        save()
    }

    // MARK: - Frappe en cours

    /// Le temps laissé à une validation en retard (`endEditing`).
    private static let lateCommitDelay: TimeInterval = 0.1
    /// Vrai entre les deux passages de `saveTwice`.
    private var awaitsLateCommit = false

    /// Un second passage, si un champ était en cours de frappe : la valeur
    /// arrivée entre les deux s'écrit au lieu de rester dans le brouillon.
    /// Sur un brouillon vide, il n'écrit rien.
    private func saveTwice() {
        let wasEditing = endEditing()
        save()
        guard wasEditing else { return }
        awaitsLateCommit = true
        // Forte exprès : la fenêtre et son contrôleur peuvent partir avant.
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.lateCommitDelay) {
            self.awaitsLateCommit = false
            self.save()
        }
    }

    private func save() { drafting.save(to: settings) }

    /// Un champ en cours de frappe ne valide sa valeur qu'en perdant le focus,
    /// et SwiftUI n'en tient compte qu'à sa mise à jour suivante. La mise en
    /// page la fait tout de suite sur macOS 27 ; rien ne le garantit avant,
    /// d'où le second passage. Rend vrai si un champ était en cours de frappe.
    private func endEditing() -> Bool {
        // `NSText` : l'éditeur du champ. Un bouton choisi au clavier garde le focus.
        guard let window, window.firstResponder is NSText, window.makeFirstResponder(nil) else { return false }
        window.contentView?.needsLayout = true
        window.contentView?.layoutSubtreeIfNeeded()
        return true
    }
}

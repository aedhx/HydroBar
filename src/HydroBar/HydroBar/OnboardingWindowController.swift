//
//  OnboardingWindowController.swift
//  HydroBar
//
//  Fenêtre d'accueil du Mac (roadmap F8). La vue, partagée avec l'iPhone,
//  est dans HydroBarUI/OnboardingView.swift.
//

import SwiftUI
import AppKit

final class OnboardingWindowController {
    static let shared = OnboardingWindowController()

    private static let completedKey = OnboardingGate.completedKey
    private var window: NSWindow?

    var isCompleted: Bool {
        get { UserDefaults.standard.bool(forKey: Self.completedKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.completedKey) }
    }

    /// Au premier lancement seulement. Un utilisateur de la v1 a déjà réglé son
    /// app : on ne lui impose pas l'accueil.
    func showIfNeeded() {
        guard !isCompleted else { return }
        let defaults = UserDefaults.standard
        let needed = OnboardingGate.isNeeded(
            completed: false,
            hasEvents: !HydrationManager.shared.log.events.isEmpty,
            hasStoredGoal: defaults.object(forKey: "targetMl") != nil,
            hasStoredPresets: defaults.object(forKey: "presetsMl") != nil)
        if !needed {
            isCompleted = true
            return
        }
        show()
    }

    func show() {
        if let window {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let view = OnboardingView(manager: .shared) { [weak self] in self?.finish() }
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.title = String(localized: "Welcome to HydroBar", comment: "Onboarding window title")
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        self.window = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func finish() {
        isCompleted = true
        window?.close()
        window = nil
    }
}

//
//  OnboardingWindowTests.swift
//  HydroBarTests
//
//  Fenêtre d'accueil du Mac fermée, laissée derrière, ou app quittée, sans
//  « Terminé » : les valeurs changées sont gardées, même celle encore en cours
//  de frappe, et ne reviennent pas écraser un réglage plus récent.
//

import AppKit
import SwiftUI
import Testing
@testable import HydroBar

@Suite(.serialized) @MainActor struct OnboardingWindowTests {
    /// Le champ de l'objectif, comme à l'étape 2.
    private struct GoalField: View {
        @ObservedObject var drafting: OnboardingDraftHolder
        let settings: DraftSettings

        var body: some View {
            ValidatedNumberField(value: drafting.draft.goalMl(in: settings), range: HydrationLimits.goal,
                                 format: { String(Int($0)) }, onCommit: { drafting.draft.goalMl = $0 })
                .frame(width: 200, height: 60)
        }
    }

    private struct Scene {
        let window: NSWindow
        let keeper: OnboardingDraftKeeper
        let settings: DraftSettings
    }

    /// `typed` : tapé dans le champ, sans Entrée.
    private func withWindow(typed: String?, _ body: (Scene) async throws -> Void) async throws {
        let name = "OnboardingWindowTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = DraftSettings(defaults)
        let drafting = OnboardingDraftHolder()
        let window = NSWindow(contentViewController: NSHostingController(rootView: GoalField(drafting: drafting, settings: settings)))
        window.isReleasedWhenClosed = false
        let keeper = OnboardingDraftKeeper(window: window, drafting: drafting, settings: settings)
        window.setFrameOrigin(NSPoint(x: -5000, y: -5000))
        window.orderFront(nil)
        defer { window.close() }
        try await Task.sleep(for: .milliseconds(300))
        if let typed { try await type(typed, in: window) }
        try await body(Scene(window: window, keeper: keeper, settings: settings))
    }

    private func type(_ text: String, in window: NSWindow) async throws {
        func field(in view: NSView) -> NSTextField? { (view as? NSTextField) ?? view.subviews.lazy.compactMap(field).first }
        let input = try #require(window.contentView.flatMap(field))
        window.makeFirstResponder(input)
        try await Task.sleep(for: .milliseconds(200))
        let editor = try #require(window.fieldEditor(false, for: input) as? NSTextView)
        editor.selectAll(nil)
        editor.insertText(text, replacementRange: editor.selectedRange())
        try await Task.sleep(for: .milliseconds(200))
    }

    /// Une autre fenêtre, une autre app ou une demande du système prend la main.
    private func loseKey(_ window: NSWindow) {
        NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: window)
    }

    @Test func closingKeepsWhatWasBeingTyped() async throws {
        try await withWindow(typed: "2500") { scene in
            #expect(scene.settings.writes == 0)
            scene.window.close()
            // Tout de suite : rien n'est remis à plus tard.
            #expect(scene.settings.defaultTargetMl == 2500)
            try await Task.sleep(for: .milliseconds(300))
            #expect(scene.settings.writes == 1)
        }
    }

    @Test func quittingKeepsWhatWasBeingTyped() async throws {
        try await withWindow(typed: "2500") { scene in
            // Sans attendre : l'app se termine au retour.
            scene.keeper.saveBeforeQuitting()
            #expect(scene.settings.defaultTargetMl == 2500)
        }
    }

    /// La fenêtre reste ouverte derrière ; l'objectif change dans les Réglages
    /// ou sur l'iPhone. Ni la fermeture ni la sortie ne ramènent l'ancien.
    @Test func anOldDraftNeverReplacesALaterChange() async throws {
        try await withWindow(typed: "2500") { scene in
            loseKey(scene.window)
            #expect(scene.settings.defaultTargetMl == 2500)
            scene.settings.defaultTargetMl = 3000
            scene.settings.writes = 0
            try await Task.sleep(for: .milliseconds(300))
            scene.keeper.saveBeforeQuitting()
            scene.window.close()
            try await Task.sleep(for: .milliseconds(300))
            #expect(scene.settings.defaultTargetMl == 3000)
            #expect(scene.settings.writes == 0)
        }
    }

    /// La demande d'autorisation des notifications prend aussi la main :
    /// l'accueil reste ouvert, non fini, et la saisie reprend.
    @Test func losingKeyDoesNotEndTheOnboarding() async throws {
        try await withWindow(typed: "2500") { scene in
            loseKey(scene.window)
            loseKey(scene.window)
            #expect(scene.settings.writes == 1)
            #expect(scene.window.isVisible)
            #expect(!scene.settings.defaults.bool(forKey: OnboardingGate.completedKey))
            try await type("2700", in: scene.window)
            #expect(scene.settings.defaultTargetMl == 2500)
            scene.window.close()
            #expect(scene.settings.defaultTargetMl == 2700)
        }
    }

    /// Rien touché, un objectif reçu d'iCloud entre-temps : il reste, et l'accueil n'écrit rien.
    @Test func closingUntouchedWritesNothing() async throws {
        try await withWindow(typed: nil) { scene in
            scene.settings.defaultTargetMl = 3000
            scene.settings.writes = 0
            loseKey(scene.window)
            scene.window.close()
            try await Task.sleep(for: .milliseconds(300))
            scene.keeper.saveBeforeQuitting()
            #expect(scene.settings.writes == 0)
            #expect(scene.settings.defaultTargetMl == 3000)
        }
    }

    /// Les branchements de la vraie fenêtre, que les tests n'ouvrent pas.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func theRealWindowIsWired() {
        let show = SourceCatalog.declaration("func show()", in: "HydroBar/OnboardingWindowController.swift")
        #expect(show.contains("drafting: drafting"))
        #expect(show.contains("OnboardingDraftKeeper(window: window, drafting: drafting, settings: HydrationManager.shared)"))
        let quit = SourceCatalog.declaration("func applicationWillTerminate(", in: "HydroBar/HydroBarApp.swift")
        let save = quit.range(of: "OnboardingWindowController.shared.saveBeforeQuitting()")
        let flush = quit.range(of: "flushPendingWrites()")
        // Avant l'écriture du journal, qui note l'objectif du jour.
        #expect(save != nil && flush != nil && save!.lowerBound < flush!.lowerBound)
    }
}

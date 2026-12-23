//
//  OnboardingWindowTests.swift
//  HydroBarTests
//
//  Fenêtre d'accueil du Mac fermée, ou app quittée, sans « Terminé » : les
//  valeurs changées sont gardées, même celle encore en cours de frappe.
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
        if let typed {
            func field(in view: NSView) -> NSTextField? { (view as? NSTextField) ?? view.subviews.lazy.compactMap(field).first }
            let input = try #require(window.contentView.flatMap(field))
            window.makeFirstResponder(input)
            try await Task.sleep(for: .milliseconds(200))
            let editor = try #require(window.fieldEditor(false, for: input) as? NSTextView)
            editor.selectAll(nil)
            editor.insertText(typed, replacementRange: editor.selectedRange())
            try await Task.sleep(for: .milliseconds(200))
        }
        try await body(Scene(window: window, keeper: keeper, settings: settings))
    }

    @Test func closingKeepsWhatWasBeingTyped() async throws {
        try await withWindow(typed: "2500") { scene in
            #expect(scene.settings.writes == 0)
            scene.window.close()
            try await Task.sleep(for: .milliseconds(500))
            #expect(scene.settings.defaultTargetMl == 2500)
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

    /// Rien touché, un objectif reçu d'iCloud entre-temps : il reste, et l'accueil n'écrit rien.
    @Test func closingUntouchedWritesNothing() async throws {
        try await withWindow(typed: nil) { scene in
            scene.settings.defaultTargetMl = 3000
            scene.settings.writes = 0
            scene.window.close()
            try await Task.sleep(for: .milliseconds(500))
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

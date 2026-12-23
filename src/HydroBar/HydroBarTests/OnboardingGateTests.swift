//
//  OnboardingGateTests.swift
//  HydroBarTests
//
//  Quand montrer l'accueil : au premier lancement seulement, jamais à un
//  utilisateur qui a déjà réglé l'app.
//

import Foundation
import Testing
@testable import HydroBar

@Test func aFreshInstallShowsTheOnboarding() {
    #expect(OnboardingGate.isNeeded(completed: false, hasEvents: false, hasStoredGoal: false, hasStoredPresets: false))
}

@Test func aCompletedOnboardingIsNeverShownAgain() {
    #expect(!OnboardingGate.isNeeded(completed: true, hasEvents: false, hasStoredGoal: false, hasStoredPresets: false))
}

@Test func anExistingUserSkipsTheOnboarding() {
    #expect(!OnboardingGate.isNeeded(completed: false, hasEvents: true, hasStoredGoal: false, hasStoredPresets: false))
    #expect(!OnboardingGate.isNeeded(completed: false, hasEvents: false, hasStoredGoal: true, hasStoredPresets: false))
    #expect(!OnboardingGate.isNeeded(completed: false, hasEvents: false, hasStoredGoal: false, hasStoredPresets: true))
}

/// L'accueil interrompu (spec Cartes en feutrine § 2.2) revient, même si un
/// objectif ou des touches ont été enregistrés entre-temps (Siri, une version
/// qui les écrivait à leur étape).
@Suite struct InterruptedOnboardingTests {
    private func withDefaults(_ body: (UserDefaults) -> Void) throws {
        let name = "InterruptedOnboardingTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }

    @Test func itComesBackUntilItIsFinished() throws {
        try withDefaults { defaults in
            #expect(OnboardingGate.isNeeded(in: defaults, hasEvents: false))
            OnboardingGate.noteStarted(in: defaults)
            defaults.set(2500.0, forKey: "targetMl")
            defaults.set(QuickPresetStorage.encode(QuickPresetStorage.defaults), forKey: QuickPresetStorage.key)
            #expect(OnboardingGate.isNeeded(in: defaults, hasEvents: false))
            OnboardingGate.noteFinished(in: defaults)
            #expect(!OnboardingGate.isNeeded(in: defaults, hasEvents: false))
        }
    }

    @Test func aFirstDrinkSettlesIt() throws {
        try withDefaults { defaults in
            OnboardingGate.noteStarted(in: defaults)
            defaults.set(2500.0, forKey: "targetMl")
            // Une prise venue d'un widget, de Siri ou d'iCloud.
            #expect(!OnboardingGate.isNeeded(in: defaults, hasEvents: true))
            // L'accueil sauté au lancement : un journal vidé plus tard ne le ramène pas.
            OnboardingGate.forgetStart(in: defaults)
            #expect(!OnboardingGate.isNeeded(in: defaults, hasEvents: false))
        }
    }

    /// Des réglages reçus d'iCloud, sans prise : ceux d'une app déjà réglée.
    @Test func receivedSettingsSettleIt() throws {
        try withDefaults { defaults in
            OnboardingGate.noteStarted(in: defaults)
            defaults.set(1800.0, forKey: "targetMl")
            OnboardingGate.forgetStart(in: defaults)
            #expect(!OnboardingGate.isNeeded(in: defaults, hasEvents: false))
        }
    }

    /// Un objectif enregistré par une version d'avant : personne n'a commencé d'accueil ici.
    @Test func aGoalStoredWithoutAnOnboardingStillSkipsIt() throws {
        try withDefaults { defaults in
            defaults.set(2000.0, forKey: "targetMl")
            #expect(!OnboardingGate.isNeeded(in: defaults, hasEvents: false))
        }
    }

    /// Propre à l'appareil : l'accueil interrompu ici ne concerne pas l'autre.
    @Test func theStartIsNotSynced() {
        #expect(SyncedSettings.registry[OnboardingGate.startedKey] == nil)
    }

    // Les branchements que les tests ne peuvent pas jouer, relus dans la source.

    /// Une réception oublie l'accueil commencé.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func aReceptionForgetsTheStart() {
        let reception = SourceCatalog.declaration("func remoteSettingsDidChange()", in: "HydroBarShared/HydrationManager+Sync.swift")
        #expect(reception.contains("OnboardingGate.forgetStart(in: .standard)"))
    }

    /// L'iPhone note l'accueil ouvert, l'oublie s'il est inutile, et le finit à « Terminé ».
    @Test(.enabled(if: SourceCatalog.isReadable))
    func thePhoneNotesTheStartAndTheEnd() {
        let app = "HydroBariOS/HydroBariOSApp.swift"
        #expect(SourceCatalog.declaration("func showOnboardingIfNeeded(", in: app).contains("noteOnboardingStart(needsOnboarding)"))
        let note = SourceCatalog.declaration("func noteOnboardingStart(", in: app)
        #expect(note.contains("OnboardingGate.noteStarted(in: .standard)"))
        #expect(note.contains("OnboardingGate.forgetStart(in: .standard)"))
        let cover = SourceCatalog.declaration(".fullScreenCover(isPresented: $showsOnboarding", in: app)
        #expect(cover.contains("OnboardingGate.noteFinished(in: .standard)"))
    }
}

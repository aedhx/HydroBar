//
//  OnboardingGateTests.swift
//  HydroBarTests
//
//  Quand montrer l'accueil : au premier lancement seulement, jamais à un
//  utilisateur qui a déjà réglé l'app.
//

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

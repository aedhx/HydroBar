//
//  OnboardingAlsoTests.swift
//  HydroBarTests
//
//  L'accueil à cinq étapes (spec 2026-12-21 § 2.1) et le code QR du Mac.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct OnboardingAlsoTests {
    /// Les rappels ne sont plus la dernière étape : « Suivant », quelle que soit la raison.
    @Test func remindersStepSaysNext() {
        let next = String(localized: "Next", comment: "Onboarding navigation")
        #expect(OnboardingView.nextTitle(step: OnboardingStep.reminders.rawValue, reason: nil) == next)
        #expect(OnboardingView.nextTitle(step: OnboardingStep.reminders.rawValue, reason: .habit) == next)
    }

    @Test func qrCodeEncodesTheAppStoreLinkAsASquare() throws {
        let image = try #require(QRCode.cgImage(for: AppLinks.appStore))
        #expect(image.width == image.height)
        #expect(image.width >= 21)
    }
}

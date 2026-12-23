//
//  OnboardingAlsoTests.swift
//  HydroBarTests
//
//  Les étapes de l'accueil, six sur iPhone et cinq sur Mac (specs 2026-12-21
//  § 2.1 et 2026-12-22 § 2.2), et le code QR du Mac.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct OnboardingAlsoTests {
    @Test func theLayoutStepIsFourthOnIPhoneAndAbsentOnMac() {
        #expect(OnboardingStep.phone == [.reason, .goal, .presets, .layout, .reminders, .also])
        #expect(OnboardingStep.mac == [.reason, .goal, .presets, .reminders, .also])
        // Les tests tournent sur Mac.
        #expect(OnboardingStep.current == OnboardingStep.mac)
        #expect(OnboardingStep.count == 5)
    }

    @Test func aRankOutsideTheListStaysInBounds() {
        #expect(OnboardingStep.at(3, in: OnboardingStep.phone) == .layout)
        #expect(OnboardingStep.at(3, in: OnboardingStep.mac) == .reminders)
        #expect(OnboardingStep.at(-1, in: OnboardingStep.phone) == .reason)
        #expect(OnboardingStep.at(9, in: OnboardingStep.mac) == .also)
    }

    @Test func debugStepFollowsThePlatformList() {
        #expect(OnboardingStep.debugIndex(requested: 1, in: OnboardingStep.phone) == 0)
        #expect(OnboardingStep.debugIndex(requested: 6, in: OnboardingStep.phone) == 5)
        #expect(OnboardingStep.debugIndex(requested: 7, in: OnboardingStep.phone) == nil)
        #expect(OnboardingStep.debugIndex(requested: 5, in: OnboardingStep.mac) == 4)
        #expect(OnboardingStep.debugIndex(requested: 6, in: OnboardingStep.mac) == nil)
        #expect(OnboardingStep.debugIndex(requested: 0, in: OnboardingStep.phone) == nil)
    }

    /// Seule la raison peut se passer : « Suivant » partout ailleurs.
    @Test func onlyTheFirstStepCanBeSkipped() {
        let next = String(localized: "Next", comment: "Onboarding navigation")
        for step in 1..<OnboardingStep.phone.count {
            #expect(OnboardingView.nextTitle(step: step, reason: nil) == next)
        }
        #expect(OnboardingView.nextTitle(step: 0, reason: .habit) == next)
        #expect(OnboardingView.nextTitle(step: 0, reason: nil) != next)
    }

    @Test func qrCodeEncodesTheAppStoreLinkAsASquare() throws {
        let image = try #require(QRCode.cgImage(for: AppLinks.appStore))
        #expect(image.width == image.height)
        #expect(image.width >= 21)
    }
}

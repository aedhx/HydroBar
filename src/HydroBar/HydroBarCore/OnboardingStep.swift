//
//  OnboardingStep.swift
//  HydroBar
//
//  Les étapes de l'accueil : pourquoi, objectif, touches, écran Aujourd'hui
//  (iPhone seulement, spec Cartes en feutrine § 2.2), rappels, et aussi. Six
//  sur iPhone, cinq sur Mac. L'état `step` d'OnboardingView est un rang dans
//  la liste de la plateforme.
//

import Foundation

enum OnboardingStep: CaseIterable {
    case reason, goal, presets, layout, reminders, also

    static let phone: [OnboardingStep] = allCases
    static let mac: [OnboardingStep] = allCases.filter { $0 != .layout }

    /// Les étapes de cet appareil.
    static var current: [OnboardingStep] {
        #if os(iOS)
        phone
        #else
        mac
        #endif
    }

    static var count: Int { current.count }

    /// L'étape de rang `index`, ramenée dans les bornes.
    static func at(_ index: Int, in steps: [OnboardingStep] = current) -> OnboardingStep {
        steps[min(max(index, 0), steps.count - 1)]
    }

    /// `-HBOnboardingStep N` (à partir de 1) : le rang de l'étape, `nil` hors bornes.
    static func debugIndex(requested: Int, in steps: [OnboardingStep] = current) -> Int? {
        (1...steps.count).contains(requested) ? requested - 1 : nil
    }
}

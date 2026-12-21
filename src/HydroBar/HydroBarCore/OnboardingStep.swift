//
//  OnboardingStep.swift
//  HydroBar
//
//  Les cinq étapes de l'accueil, iPhone et Mac : pourquoi, objectif, touches,
//  rappels, et aussi (spec Accueil « Et aussi » § 2.1). L'index est celui de
//  l'état `step` d'OnboardingView.
//

import Foundation

enum OnboardingStep: Int, CaseIterable {
    case reason, goal, presets, reminders, also

    static var count: Int { allCases.count }

    var isLast: Bool { self == Self.allCases.last }

    /// `-HBOnboardingStep N` (1 à `count`) : l'index de l'étape, `nil` hors bornes.
    static func debugIndex(requested: Int) -> Int? {
        (1...count).contains(requested) ? requested - 1 : nil
    }
}

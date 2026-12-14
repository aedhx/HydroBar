//
//  SantePage.swift
//  HydroBariOS
//
//  Les pages de réglages du sous-projet Santé, dans l'ordre de leur section.
//  `-HBSettings health|adaptive|programs|challenges` (Debug) en ouvre une
//  directement, pour les captures.
//

import SwiftUI

enum SantePage: String, CaseIterable, Hashable, Identifiable {
    case health
    case adaptive

    var id: String { rawValue }

    @MainActor @ViewBuilder
    var label: some View {
        switch self {
        case .health:
            Label { Text("Health", comment: "Settings section: Apple Health") } icon: { Image(systemName: "heart.fill") }
        case .adaptive:
            Label { Text("Adaptive Goal", comment: "Settings section: adaptive goal") }
                icon: { Image(systemName: "chart.line.uptrend.xyaxis") }
        }
    }

    @MainActor @ViewBuilder
    func destination(manager: HydrationManager) -> some View {
        switch self {
        case .health: HealthSettingsForm()
        case .adaptive: AdaptiveGoalSettingsForm(manager: manager)
        }
    }
}

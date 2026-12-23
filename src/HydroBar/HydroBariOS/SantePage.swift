//
//  SantePage.swift
//  HydroBariOS
//
//  Les pages de réglages du sous-projet Santé, dans l'ordre de leur section.
//  Puis « Coach » (§ A2) et « Comprendre », les fiches sourcées (spec Coach et assistant § A1).
//  `-HBSettings health|adaptive|programs|challenges|coach|knowledge` (Debug) en ouvre une
//  directement, pour les captures.
//

import SwiftUI

enum SantePage: String, CaseIterable, Hashable, Identifiable {
    case health
    case adaptive
    case programs
    case challenges
    case coach
    case knowledge

    var id: String { rawValue }

    @MainActor @ViewBuilder
    var label: some View {
        switch self {
        case .health:
            Label { Text("Health", comment: "Settings section: Apple Health") } icon: { Image(systemName: "heart.fill") }
        case .adaptive:
            Label { Text("Adaptive Goal", comment: "Settings section: adaptive goal") }
                icon: { Image(systemName: "chart.line.uptrend.xyaxis") }
        case .programs:
            Label { Text("Programs", comment: "Settings section: reminder programs") } icon: { Image(systemName: "alarm.fill") }
        case .challenges:
            Label { Text("Challenges", comment: "Settings section: calm challenges") } icon: { Image(systemName: "flag.fill") }
        case .coach:
            Label { Text("Coach", comment: "Settings section: one gentle tip at a time") } icon: { Image(systemName: "lightbulb.fill") }
        case .knowledge:
            Label { Text(verbatim: KnowledgeCardText.sectionTitle) } icon: { Image(systemName: "book.fill") }
        }
    }

    @MainActor @ViewBuilder
    func destination(manager: HydrationManager) -> some View {
        switch self {
        case .health: HealthSettingsForm()
        case .adaptive: AdaptiveGoalSettingsForm(manager: manager)
        case .programs: ProgramsSettingsForm(manager: manager)
        case .challenges: ChallengesSettingsForm(manager: manager)
        case .coach: CoachSettingsForm(manager: manager)
        case .knowledge: KnowledgeSettingsForm(manager: manager)
        }
    }
}

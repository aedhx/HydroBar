//
//  Milestones.swift
//  HydroBar
//
//  Jalons informatifs : le premier anneau fermé, puis 7, 30, 100 et 365 jours
//  réguliers (mesurés sur le record). Acquis pour toujours, jamais vendus,
//  jamais à collectionner. Pur.
//

import Foundation

enum Milestone: String, CaseIterable, Codable, Comparable {
    case firstRing, days7, days30, days100, days365

    /// Jours réguliers requis, `nil` pour le premier anneau.
    var requiredDays: Int? {
        switch self {
        case .firstRing: return nil
        case .days7: return 7
        case .days30: return 30
        case .days100: return 100
        case .days365: return 365
        }
    }

    static func < (lhs: Milestone, rhs: Milestone) -> Bool {
        (allCases.firstIndex(of: lhs) ?? 0) < (allCases.firstIndex(of: rhs) ?? 0)
    }
}

enum Milestones {
    static func reached(best: Int, hasClosedRing: Bool) -> Set<Milestone> {
        Set(Milestone.allCases.filter { milestone in
            if let days = milestone.requiredDays { return best >= days }
            return hasClosedRing
        })
    }

    /// Vrai si un jour du journal, ou aujourd'hui, a fermé l'anneau.
    static func hasClosedRing(entries: [HistoryEntry], todayAmountMl: Double, todayGoalMl: Double) -> Bool {
        GoalReach.isReached(amountMl: todayAmountMl, goalMl: todayGoalMl)
            || entries.contains { GoalReach.isReached(amountMl: $0.amountMl, goalMl: $0.targetMl) }
    }
}

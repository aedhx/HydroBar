//
//  HydrationManager+Tips.swift
//  HydroBar
//
//  L'instantané lu par les règles des astuces (TipRules, spec 2026-12-21 § 3.1).
//

import Foundation

extension HydrationManager {
    func tipFacts(defaults: UserDefaults = .standard) -> TipFacts {
        TipLedger.facts(daysOfUse: daysWithIntake,
                        goalReachedOnce: Milestones.hasClosedRing(entries: historyEntries, todayAmountMl: currentMl,
                                                                  todayGoalMl: targetMl),
                        hasChallenge: activeChallenge != nil || !challengeHistory.isEmpty,
                        in: defaults)
    }
}

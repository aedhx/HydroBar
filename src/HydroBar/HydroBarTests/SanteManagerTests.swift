//
//  SanteManagerTests.swift
//  HydroBarTests
//
//  Le manager face aux réglages Santé : un défi fini vu par un appareil en
//  retard n'efface rien (relecture finale), et le bonus du jour entre dans
//  l'objectif prévu. Le manager lit UserDefaults.standard : chaque test
//  sauvegarde puis rétablit les clés qu'il touche.
//

import Testing
import Foundation
@testable import HydroBar

@MainActor
private func withKeys(_ keys: [String], _ body: () -> Void) {
    let defaults = UserDefaults.standard
    let saved = keys.map { ($0, defaults.object(forKey: $0)) }
    defer { for (key, value) in saved { defaults.set(value, forKey: key) } }
    body()
}

@Test @MainActor func overChallengeEvaluationLeavesTheActiveChallengeUntouched() {
    withKeys([ActiveChallenge.key, ChallengeHistory.key]) {
        let now = Date()
        let start = Calendar.current.date(byAdding: .day, value: -30, to: now)!
        let raw = ActiveChallenge(id: .spread, start: start, calendar: .current).encoded()
        UserDefaults.standard.set(raw, forKey: ActiveChallenge.key)
        UserDefaults.standard.set("", forKey: ChallengeHistory.key)

        HydrationManager.shared.recordFinishedChallenge(now: now)
        HydrationManager.shared.recordFinishedChallenge(now: now)

        // Ni effacé ni réécrit : un défi démarré ailleurs ne peut pas être écrasé.
        #expect(UserDefaults.standard.string(forKey: ActiveChallenge.key) == raw)
        #expect(HydrationManager.shared.cardChallengeProgress(now: now) == nil)
    }
}

@Test @MainActor func plannedGoalCarriesTodaysBonusOnly() {
    withKeys([GoalBonusState.key]) {
        let manager = HydrationManager.shared
        let now = Date()
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: now)!
        UserDefaults.standard.set("", forKey: GoalBonusState.key)
        let base = manager.scheduledGoal(on: now)
        #expect(manager.plannedGoal(on: now) == base)

        UserDefaults.standard.set(GoalBonusState(day: IntakeLog.dayKey(for: now, calendar: .current), ml: 400).encoded(),
                                  forKey: GoalBonusState.key)
        #expect(manager.todayGoalBonusMl == 400)
        #expect(manager.plannedGoal(on: now) == GoalBonusState.adjustedGoal(base, raw: manager.goalBonusRaw, on: now, calendar: .current))
        #expect(manager.plannedGoal(on: now) > base)
        #expect(manager.plannedGoal(on: tomorrow) == manager.scheduledGoal(on: tomorrow))

        // « Retirer » ferme le jour : plus de bonus.
        UserDefaults.standard.set(GoalBonusState.closedValue(on: now, calendar: .current), forKey: GoalBonusState.key)
        #expect(manager.todayGoalBonusMl == 0)
        #expect(manager.plannedGoal(on: now) == base)
    }
}

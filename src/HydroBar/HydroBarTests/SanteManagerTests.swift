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

@Test @MainActor func challengeStartedTooLateWaitsForTomorrow() {
    withKeys([ActiveChallenge.key, ChallengeHistory.key]) {
        // Un soir sans aucune prise (2030) : après 18 h, toute prise serait
        // du soir, « Pas de rattrapage le soir » commence le lendemain.
        let calendar = Calendar.current
        let now = calendar.date(from: DateComponents(year: 2030, month: 6, day: 3, hour: 23, minute: 30))!
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))!
        UserDefaults.standard.set("", forKey: ActiveChallenge.key)
        let manager = HydrationManager.shared

        manager.startChallenge(.noEveningCatchUp, now: now)

        #expect(manager.activeChallenge == ActiveChallenge(id: .noEveningCatchUp, start: tomorrow, calendar: calendar))
        #expect(manager.cardChallengeProgress(now: now)?.phase == .scheduled)
        #expect(manager.isChallengeScheduled(now: now))
        // Prévu compte comme en cours : pas d'autre défi, rien dans l'historique.
        #expect(manager.isChallengeRunning(now: now))
        manager.startChallenge(.regularDays, now: now)
        #expect(manager.activeChallenge?.id == .noEveningCatchUp)
        let history = manager.challengeHistory
        manager.recordFinishedChallenge(now: now)
        #expect(manager.challengeHistory == history)
        // Le lendemain, c'est le jour 1.
        #expect(manager.challengeProgress(now: tomorrow.addingTimeInterval(3_600))?.dayNumber == 1)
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
        // Les widgets et la montre reçoivent les deux : le bonus s'arrête à minuit.
        let shown = manager.shownSnapshot(now: now)
        #expect(shown.targetMl == manager.clampedGoal(manager.plannedGoal(on: now)))
        #expect(shown.nextTargetMl == manager.clampedGoal(manager.scheduledGoal(on: tomorrow)))

        // « Retirer » ferme le jour : plus de bonus.
        UserDefaults.standard.set(GoalBonusState.closedValue(on: now, calendar: .current), forKey: GoalBonusState.key)
        #expect(manager.todayGoalBonusMl == 0)
        #expect(manager.plannedGoal(on: now) == base)
    }
}

@Test @MainActor func switchingChallengeReplacesTheRunningOne() {
    withKeys([ActiveChallenge.key, ChallengeHistory.key]) {
        // Page Défis : « Commencer » sur un autre défi pendant qu'un défi
        // tourne, confirmé, abandonne l'essai en cours et lance le nouveau.
        let calendar = Calendar.current
        let now = calendar.date(from: DateComponents(year: 2030, month: 6, day: 3, hour: 23, minute: 30))!
        UserDefaults.standard.set("", forKey: ActiveChallenge.key)
        let manager = HydrationManager.shared
        manager.startChallenge(.noEveningCatchUp, now: now)
        #expect(manager.isChallengeRunning(now: now))

        manager.switchChallenge(to: .regularDays, now: now)

        #expect(manager.activeChallenge == ActiveChallenge(id: .regularDays, start: calendar.startOfDay(for: now), calendar: calendar))
    }
}

/// Le manager avec un journal indisponible, sans toucher au fichier : l'état
/// est posé en mémoire, puis le journal d'avant est remis tel quel.
@MainActor
private func withUnavailableJournal(_ body: (HydrationManager) -> Void) {
    let manager = HydrationManager.shared
    let saved = manager.journal.log
    manager.journal.markUnavailable()
    defer { manager.journal.replaceLog(saved, persist: false) }
    body(manager)
}

/// Une semaine finie, journal illisible : son résultat est inconnu. Fermer le
/// bilan, recommencer ou changer de défi l'effacerait sans l'avoir rangée.
@Test @MainActor func anUnavailableJournalKeepsTheFinishedChallenge() {
    withKeys([ActiveChallenge.key, ChallengeHistory.key]) {
        let now = Date()
        let start = Calendar.current.date(byAdding: .day, value: -7, to: now)!
        let raw = ActiveChallenge(id: .spread, start: start, calendar: .current).encoded()
        UserDefaults.standard.set(raw, forKey: ActiveChallenge.key)
        UserDefaults.standard.set("", forKey: ChallengeHistory.key)
        // Journal lisible : le bilan s'affiche bien ce jour-là.
        #expect(HydrationManager.shared.cardChallengeProgress(now: now)?.phase == .summary)

        withUnavailableJournal { manager in
            #expect(manager.cardChallengeProgress(now: now) == nil)
            manager.closeChallengeSummary(now: now)
            #expect(UserDefaults.standard.string(forKey: ActiveChallenge.key) == raw)
            manager.startChallenge(.regularDays, now: now)
            #expect(UserDefaults.standard.string(forKey: ActiveChallenge.key) == raw)
            manager.switchChallenge(to: .regularDays, now: now)
            #expect(UserDefaults.standard.string(forKey: ActiveChallenge.key) == raw)
        }
    }
}

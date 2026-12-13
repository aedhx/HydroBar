//
//  GoalCelebrationTests.swift
//  HydroBarTests
//
//  Quand célébrer l'objectif atteint (AUDIT § R3-15). La décision porte sur
//  les totaux du journal, avant et après la prise : jamais sur le total
//  affiché, qui inclut un appui « Hold to Add » en cours.
//

import Testing
import Foundation
@testable import HydroBar

@Test func aDrinkThatCrossesTheGoalIsCelebrated() {
    #expect(GoalCelebration.justReached(previousTotalMl: 1_500, newTotalMl: 2_100, goalMl: 2_000))
}

@Test func reachingTheGoalExactlyIsCelebrated() {
    #expect(GoalCelebration.justReached(previousTotalMl: 1_750, newTotalMl: 2_000, goalMl: 2_000))
}

@Test func aDrinkThatStaysBelowTheGoalIsNotCelebrated() {
    #expect(!GoalCelebration.justReached(previousTotalMl: 1_000, newTotalMl: 1_250, goalMl: 2_000))
}

@Test func aDrinkAfterTheGoalWasAlreadyReachedIsNotCelebrated() {
    #expect(!GoalCelebration.justReached(previousTotalMl: 2_000, newTotalMl: 2_250, goalMl: 2_000))
}

@Test func aZeroGoalIsNeverCelebrated() {
    #expect(!GoalCelebration.justReached(previousTotalMl: 0, newTotalMl: 250, goalMl: 0))
}

/// R3-15 : un appui prolongé qui fait passer la barre est enregistré en une
/// seule prise à la fin de l'appui. Le total d'avant est celui du journal,
/// sans la quantité maintenue, que l'affichage montrait déjà pendant l'appui.
@Test func aHoldToAddThatCrossesTheGoalIsCelebrated() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    let noon = calendar.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 12))!
    let store = HydrationStore(log: IntakeLog(), persistence: nil, calendar: calendar, now: { noon })
    _ = try #require(store.add(amountMl: 1_500, goalMl: 2_000))

    // Pendant l'appui, l'affichage montrait 1 500 + 600 ; le journal, 1 500.
    let heldMl = 600.0
    let displayedDuringHold = store.todayTotal + heldMl
    let previous = store.todayTotal
    _ = try #require(store.add(amountMl: heldMl, goalMl: 2_000))

    #expect(GoalCelebration.justReached(previousTotalMl: previous, newTotalMl: store.todayTotal, goalMl: 2_000))
    // Le défaut d'origine : partir du total affiché rend la célébration impossible.
    #expect(!GoalCelebration.justReached(previousTotalMl: displayedDuringHold,
                                         newTotalMl: store.todayTotal, goalMl: 2_000))
}

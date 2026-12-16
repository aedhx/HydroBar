//
//  TodayPlatesTests.swift
//  HydroBarTests
//
//  Une seule plaque ponctuelle à la fois sur Aujourd'hui (spec Boissons
//  sous l'anneau § 4) : priorité, stabilité, relais.
//

import Testing
@testable import HydroBar

@Test func todayPlatesPriorityIsTheOrderOfTheCases() {
    // L'objectif adaptatif est lié à l'heure ; la touche suggérée peut attendre.
    // Une plaque nouvelle (rappel du « pourquoi »…) s'insère à son rang ici.
    #expect(TodayPlate.allCases == [.goalBonus, .presetSuggestion])
}

@Test func todayPlatesShowsTheFirstWaitingPlate() {
    #expect(TodayPlates.shown(current: nil, candidates: [.presetSuggestion, .goalBonus]) == .goalBonus)
    #expect(TodayPlates.shown(current: nil, candidates: [.presetSuggestion]) == .presetSuggestion)
    #expect(TodayPlates.shown(current: nil, candidates: []) == nil)
}

@Test func todayPlatesKeepsThePlateOnScreen() {
    // Une proposition de bonus arrive pendant qu'on lit la suggestion : rien
    // ne saute sous le doigt, le bonus attend.
    #expect(TodayPlates.shown(current: .presetSuggestion, candidates: [.goalBonus, .presetSuggestion])
            == .presetSuggestion)
    #expect(TodayPlates.shown(current: .goalBonus, candidates: [.goalBonus, .presetSuggestion]) == .goalBonus)
}

@Test func todayPlatesNextInLineTakesOver() {
    // La plaque montrée est acceptée, refusée ou périmée : la suivante prend sa place.
    #expect(TodayPlates.shown(current: .goalBonus, candidates: [.presetSuggestion]) == .presetSuggestion)
    #expect(TodayPlates.shown(current: .presetSuggestion, candidates: [.goalBonus]) == .goalBonus)
    #expect(TodayPlates.shown(current: .goalBonus, candidates: []) == nil)
}

@Test func todayPlatesAwaitingFreshWindowReappliesPriority() {
    // Tant que la fenêtre de retour est ouverte, la plaque à l'écran ne retient
    // pas la priorité : un bonus tardif prend la place de la suggestion.
    #expect(TodayPlates.shown(current: .presetSuggestion, candidates: [.goalBonus, .presetSuggestion],
                              awaitingFresh: true) == .goalBonus)
    #expect(TodayPlates.shown(current: .presetSuggestion, candidates: [.goalBonus, .presetSuggestion],
                              awaitingFresh: false) == .presetSuggestion)
}

@Test func todayPlatesWindowClosesWhenThisReturnsRefreshEnds() {
    var window = TodayPlateWindow()
    // Une actualisation déjà en cours à l'ouverture finit : ce n'est pas la nôtre.
    let idle = window.refreshChanged(isRefreshing: false)
    let started = window.refreshChanged(isRefreshing: true)
    #expect(!idle)
    #expect(!started)
    let closes = window.refreshChanged(isRefreshing: false)
    #expect(closes)
    #expect(TodayPlateWindow.cap > TodayPlateWindow.grace)
}

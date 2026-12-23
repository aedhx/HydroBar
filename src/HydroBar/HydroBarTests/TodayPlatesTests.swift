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
    // L'objectif adaptatif est lié à l'heure, le coach aussi, juste après lui ;
    // le rappel du « pourquoi » ne vient qu'une fois ; la touche suggérée peut attendre ; la mention
    // Soutien passe en dernier. Une plaque nouvelle s'insère à son rang ici.
    #expect(TodayPlate.allCases == [.goalBonus, .coach, .usageReason, .presetSuggestion, .supportNudge])
}

@Test func todayPlatesReasonAndSupportWaitTheirTurn() {
    // Le rappel du « pourquoi » passe après le bonus et avant la suggestion ;
    // la mention Soutien attend que toutes les autres soient traitées.
    #expect(TodayPlates.shown(current: nil, candidates: [.usageReason, .goalBonus]) == .goalBonus)
    #expect(TodayPlates.shown(current: nil, candidates: [.presetSuggestion, .usageReason]) == .usageReason)
    #expect(TodayPlates.shown(current: nil, candidates: [.supportNudge, .presetSuggestion]) == .presetSuggestion)
    #expect(TodayPlates.shown(current: nil, candidates: [.supportNudge]) == .supportNudge)
}

@Test func todayPlatesCoachComesAfterTheBonusOnly() {
    #expect(TodayPlates.shown(current: nil, candidates: [.coach, .goalBonus]) == .goalBonus)
    #expect(TodayPlates.shown(current: nil, candidates: [.supportNudge, .presetSuggestion, .usageReason, .coach]) == .coach)
    // Le conseil accepté laisse sa place à « En faire une habitude ? », pas à une autre plaque.
    #expect(TodayPlates.shown(current: .coach, candidates: [.coach, .goalBonus]) == .coach)
    // Une note de sécurité le fait taire.
    #expect(TodayPlates.shown(current: .coach, candidates: [.coach], safetyNoteShown: true) == nil)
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

@Test func todayPlatesWaitBehindASafetyNote() {
    // « Doucement » ou « Objectif largement dépassé » est à l'écran : ni plaque
    // nouvelle, ni plaque déjà montrée, même à un retour.
    #expect(TodayPlates.shown(current: nil, candidates: [.goalBonus], safetyNoteShown: true) == nil)
    #expect(TodayPlates.shown(current: .presetSuggestion, candidates: [.presetSuggestion], safetyNoteShown: true) == nil)
    #expect(TodayPlates.shown(current: nil, candidates: [.goalBonus], awaitingFresh: true, safetyNoteShown: true) == nil)
    // La note fermée, la plus prioritaire revient.
    #expect(TodayPlates.shown(current: nil, candidates: [.presetSuggestion, .goalBonus]) == .goalBonus)
}

@Test func todayTipsWaitBehindAPlateOrASafetyNote() {
    #expect(TodayPlates.holdsTips(shown: .goalBonus, safetyNoteShown: false))
    #expect(TodayPlates.holdsTips(shown: nil, safetyNoteShown: true))
    #expect(!TodayPlates.holdsTips(shown: nil, safetyNoteShown: false))
}

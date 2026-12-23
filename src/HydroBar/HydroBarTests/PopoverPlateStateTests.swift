//
//  PopoverPlateStateTests.swift
//  HydroBarTests
//
//  L'unique emplacement des plaques du popover Mac : le conseil du coach
//  avant la touche suggérée, jamais les deux, et rien sous un second clic.
//

import Foundation
import Testing
@testable import HydroBar

private let dip = CoachAdvice(detail: .dip(startHour: 14, endHour: 17), amountMl: 200)
private let coffee = CoachAdvice(detail: .coffee, amountMl: nil)
private let now = Date(timeIntervalSince1970: 1_800_000_000)
private let glass = IntakeEvent(date: now, amountMl: 200)

@Suite struct PopoverPlateStateTests {
    private func opened(_ advice: CoachAdvice?, preset: Bool = false, isHeld: Bool = false) -> PopoverPlateState {
        var state = PopoverPlateState()
        state.reopened()
        state.update(advice: advice, todayEvents: [], canOfferCue: true, hasPresetSuggestion: preset, isHeld: isHeld)
        return state
    }

    private func refresh(_ state: inout PopoverPlateState, _ advice: CoachAdvice? = nil, events: [IntakeEvent] = [],
                         preset: Bool = true, isHeld: Bool = false) {
        state.update(advice: advice, todayEvents: events, canOfferCue: true, hasPresetSuggestion: preset, isHeld: isHeld)
    }

    @Test func theAdviceComesBeforeTheSuggestedKey() {
        #expect(opened(dip, preset: true).content == .coach(.advice(dip)))
        #expect(opened(nil, preset: true).content == .presetSuggestion)
    }

    /// Sans plaque, aucun contenu : la vue n'a rien à poser, ni vide ni marge.
    @Test func nothingToSayMeansNoCard() {
        #expect(PopoverPlateState().content == nil)
        #expect(opened(nil).content == nil)
    }

    /// Note de sécurité ou jalon à l'écran : une plaque suffit.
    @Test func everythingWaitsForTheNote() {
        var state = opened(dip, preset: true, isHeld: true)
        #expect(state.content == nil)
        refresh(&state, dip)
        #expect(state.content == .coach(.advice(dip)))
    }

    /// Popover ouvert, la plaque lue garde sa place ; à la réouverture, la priorité reprend.
    @Test func thePlateOnScreenStays() {
        var state = opened(nil, preset: true)
        refresh(&state, dip)
        #expect(state.content == .presetSuggestion)
        state.reopened()
        refresh(&state, dip)
        #expect(state.content == .coach(.advice(dip)))
    }

    @Test func anExpiredAdviceLeaves() {
        var state = opened(dip)
        refresh(&state, nil, preset: false)
        #expect(state.content == nil)
    }

    @Test func anAcceptedDipOffersTheCue() {
        var state = opened(dip, preset: true)
        state.accepted(dip, event: glass, canOfferCue: true, at: now)
        #expect(state.content == .coach(.cueOffer))
        refresh(&state, coffee, events: [glass])
        #expect(state.content == .coach(.cueOffer))
        #expect(state.coach.offeredDrinkDate == glass.date)
        // Le verre annulé emporte la proposition, et rien ne la remplace.
        refresh(&state, coffee, events: [])
        #expect(state.content == nil)
    }

    /// Un double clic sur « Compris » ou ✕ ne doit pas tomber sur « Remplacer 25 cl ».
    @Test func nothingTakesThePlaceOfAnAnsweredAdvice() {
        var accepted = opened(coffee, preset: true), dismissed = opened(dip, preset: true), declined = opened(dip, preset: true)
        accepted.accepted(coffee, event: nil, canOfferCue: true, at: now)
        dismissed.dismissed()
        declined.accepted(dip, event: glass, canOfferCue: true, at: now)
        declined.closeCueOffer()
        for var state in [accepted, dismissed, declined] {
            #expect(state.content == nil)
            refresh(&state, coffee, events: [glass])
            #expect(state.content == nil)
            state.reopened()
            refresh(&state)
            #expect(state.content == .presetSuggestion)
        }
    }

    /// Popover fermé avant de répondre : « En faire une habitude ? » attend la prochaine ouverture.
    @Test func theOfferSurvivesAReopening() {
        var state = opened(dip)
        state.accepted(dip, event: glass, canOfferCue: true, at: now)
        state.reopened()
        refresh(&state, coffee, events: [glass])
        #expect(state.content == .coach(.cueOffer))
    }
}

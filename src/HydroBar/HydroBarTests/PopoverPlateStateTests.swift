//
//  PopoverPlateStateTests.swift
//  HydroBarTests
//
//  L'unique emplacement des plaques du popover Mac : le conseil du coach
//  avant la touche suggérée, jamais les deux, et rien ne bouge sous le
//  pointeur ni sous un second clic.
//

import Foundation
import Testing
@testable import HydroBar

private let dip = CoachAdvice(detail: .dip(startHour: 14, endHour: 17), amountMl: 200)
private let coffee = CoachAdvice(detail: .coffee, amountMl: nil)
private let offer = PresetOffer(preset: .water(330), replaced: .water(500), index: 2)
private let now = Date(timeIntervalSince1970: 1_800_000_000)
private let glass = IntakeEvent(date: now, amountMl: 200)

@Suite struct PopoverPlateStateTests {
    private func opened(_ advice: CoachAdvice?, preset: Bool = false, isHeld: Bool = false, isLogOpen: Bool = false) -> PopoverPlateState {
        var state = PopoverPlateState()
        state.opened()
        refresh(&state, advice, preset: preset, isHeld: isHeld, isLogOpen: isLogOpen)
        return state
    }

    private func refresh(_ state: inout PopoverPlateState, _ advice: CoachAdvice? = nil, events: [IntakeEvent] = [],
                         preset: Bool = true, isHeld: Bool = false, isLogOpen: Bool = false) {
        state.update(advice: advice, todayEvents: events, canOfferCue: true, suggestion: preset ? offer : nil,
                     around: .init(isHeld: isHeld, isLogOpen: isLogOpen))
    }

    @Test func theAdviceComesBeforeTheSuggestedKey() {
        #expect(opened(dip, preset: true).content == .coach(.advice(dip)))
        #expect(opened(nil, preset: true).content == .presetSuggestion(offer))
    }

    /// Sans plaque, aucun contenu : la vue n'a rien à poser, ni vide ni marge.
    @Test func nothingToSayMeansNoCard() {
        #expect(PopoverPlateState().content == nil)
        #expect(opened(nil).content == nil)
        #expect(opened(nil, isLogOpen: true).vacated == nil)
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
        #expect(state.content == .presetSuggestion(offer))
        state.opened()
        refresh(&state, dip)
        #expect(state.content == .coach(.advice(dip)))
    }

    @Test func anExpiredAdviceLeaves() {
        var state = opened(dip)
        refresh(&state, nil, preset: false)
        #expect(state.content == nil)
        // Journal replié : rien dessous à ne pas bouger.
        #expect(state.vacated == nil)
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
            state.opened()
            refresh(&state)
            #expect(state.content == .presetSuggestion(offer))
        }
    }

    /// « Boire » touché quand le conseil n'est plus permis : rien n'est noté,
    /// et le second clic ne tombe pas sur la touche suggérée.
    @Test func nothingTakesThePlaceOfARefusedAdvice() {
        var state = opened(dip, preset: true)
        state.refused()
        for _ in 0..<2 {
            refresh(&state, nil)
            #expect(state.content == nil && state.vacated == nil)
        }
        state.opened()
        refresh(&state, nil)
        #expect(state.content == .presetSuggestion(offer))
    }

    /// Journal ouvert : elle part d'elle-même, sa place reste.
    @Test func aRefusedAdviceKeepsItsPlaceUnderAnOpenLog() {
        var state = opened(dip, preset: true, isLogOpen: true)
        state.refused()
        refresh(&state, nil, isLogOpen: true)
        #expect(state.content == nil)
        #expect(state.vacated == .coach(.advice(dip)))
        refresh(&state, nil)
        #expect(state.content == nil && state.vacated == nil)
    }

    /// Le second clic sur « Boire » est refusé lui aussi : la question reste.
    @Test func aRefusalAfterAnAcceptedDipKeepsTheCueOffer() {
        for isLogOpen in [false, true] {
            var state = opened(dip, preset: true, isLogOpen: isLogOpen)
            state.accepted(dip, event: glass, canOfferCue: true, at: now)
            state.refused()
            refresh(&state, nil, events: [glass], isLogOpen: isLogOpen)
            #expect(state.content == .coach(.cueOffer))
        }
    }

    /// Popover fermé avant de répondre : « En faire une habitude ? » attend la prochaine ouverture.
    @Test func theOfferSurvivesAReopening() {
        var state = opened(dip)
        state.accepted(dip, event: glass, canOfferCue: true, at: now)
        state.closed()
        state.opened()
        refresh(&state, coffee, events: [glass])
        #expect(state.content == .coach(.cueOffer))
    }

    // MARK: Popover fermé

    @Test func aClosedPopoverReadsNothing() {
        var state = opened(nil)
        #expect(state.isOpen)
        state.closed()
        #expect(!state.isOpen)
        let before = state
        refresh(&state, dip)
        #expect(state == before)
        var never = PopoverPlateState()
        refresh(&never, dip)
        #expect(never == PopoverPlateState())
    }

    // MARK: Journal ouvert : rien ne bouge sous le pointeur

    /// Elle part d'elle-même : sa place reste, vide, et rien d'autre ne la prend.
    @Test func aPlateThatLeavesKeepsItsPlaceUnderAnOpenLog() {
        var state = opened(dip, preset: true, isLogOpen: true)
        #expect(state.content == .coach(.advice(dip)))
        for _ in 0..<2 {
            refresh(&state, nil, isLogOpen: true)
            #expect(state.content == nil)
            #expect(state.vacated == .coach(.advice(dip)))
        }
        // Ni elle ni une autre ne revient avant la réouverture.
        refresh(&state, dip, isLogOpen: true)
        #expect(state.content == nil && state.vacated != nil)
        state.opened()
        refresh(&state, dip, isLogOpen: true)
        #expect(state.content == .coach(.advice(dip)))
        #expect(state.vacated == nil)
    }

    @Test func foldingTheLogOrClosingGivesThePlaceBack() {
        var folded = opened(dip, isLogOpen: true), closed = folded
        refresh(&folded, nil, preset: false, isLogOpen: true)
        refresh(&closed, nil, preset: false, isLogOpen: true)
        #expect(folded.vacated != nil && closed.vacated != nil)
        refresh(&folded, nil, preset: false)
        #expect(folded.vacated == nil)
        closed.closed()
        #expect(closed.vacated == nil)
    }

    /// Un geste sur la plaque la retire pour de bon.
    @Test func anAnsweredPlateLeavesNoGap() {
        var dismissed = opened(dip, isLogOpen: true), accepted = opened(coffee, isLogOpen: true)
        dismissed.dismissed()
        accepted.accepted(coffee, event: nil, canOfferCue: true, at: now)
        for var state in [dismissed, accepted] {
            refresh(&state, nil, isLogOpen: true)
            #expect(state.content == nil && state.vacated == nil)
        }
    }

    /// Le verre retiré depuis le journal emporte la proposition, pas sa place.
    @Test func removingTheGlassInTheLogMovesNothing() {
        var state = opened(dip, isLogOpen: true)
        state.accepted(dip, event: glass, canOfferCue: true, at: now)
        refresh(&state, nil, events: [glass], isLogOpen: true)
        #expect(state.content == .coach(.cueOffer))
        refresh(&state, nil, events: [], isLogOpen: true)
        #expect(state.content == nil)
        #expect(state.vacated == .coach(.cueOffer))
    }

    @Test func aPlateWaitsForTheNextOpeningWhileTheLogIsOpen() {
        var state = opened(nil, isLogOpen: true)
        refresh(&state, dip, isLogOpen: true)
        #expect(state.content == nil && state.vacated == nil)
        // Replier le journal ne la fait pas arriver non plus.
        for _ in 0..<2 {
            refresh(&state, dip)
            #expect(state.content == nil && state.vacated == nil)
        }
        state.opened()
        refresh(&state, dip, isLogOpen: true)
        #expect(state.content == .coach(.advice(dip)))
    }

    /// Une plaque partie sous le journal ouvert, une autre qui attendait : même règle.
    @Test func foldingTheLogDoesNotBringTheNextPlateIn() {
        var state = opened(dip, preset: true, isLogOpen: true)
        refresh(&state, nil, isLogOpen: true)
        refresh(&state, nil)
        #expect(state.content == nil && state.vacated == nil)
        state.opened()
        refresh(&state, nil)
        #expect(state.content == .presetSuggestion(offer))
    }

    /// Rien n'attendait : un conseil qui naît journal replié se montre.
    @Test func afterFoldingANewAdviceMayArrive() {
        var state = opened(nil, isLogOpen: true)
        refresh(&state, nil, preset: false, isLogOpen: true)
        refresh(&state, nil, preset: false)
        refresh(&state, dip, preset: false)
        #expect(state.content == .coach(.advice(dip)))
    }

    /// La note fermée ne fait pas arriver la plaque au-dessus du journal ouvert.
    @Test func aNoteThatClosesDoesNotBringAPlateIn() {
        var state = opened(dip, isHeld: true, isLogOpen: true)
        refresh(&state, dip, isLogOpen: true)
        #expect(state.content == nil)
    }

    /// Un conseil qui en remplace un autre est une plaque qui part et une qui arrive.
    @Test func anotherAdviceDoesNotTakeThePlaceEither() {
        var state = opened(dip, isLogOpen: true)
        refresh(&state, coffee, preset: false, isLogOpen: true)
        #expect(state.content == nil)
        #expect(state.vacated == .coach(.advice(dip)))
        // La même, avec une autre quantité, reste.
        var same = opened(dip, isLogOpen: true)
        let more = CoachAdvice(detail: dip.detail, amountMl: 250)
        refresh(&same, more, isLogOpen: true)
        #expect(same.content == .coach(.advice(more)))
    }

    // MARK: La touche suggérée

    @Test func theOfferIsValidWhileTheKeysAreTheSame() {
        let keys: [QuickPreset] = [.water(200), .water(250), .water(500)]
        #expect(offer.isValid(in: keys))
        #expect(!offer.isValid(in: [.water(200), .water(250)]))
        #expect(!offer.isValid(in: [.water(200), .water(250), .water(750)]))
        #expect(!offer.isValid(in: [.water(330), .water(250), .water(500)]))
    }
}

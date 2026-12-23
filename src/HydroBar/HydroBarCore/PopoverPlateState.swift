//
//  PopoverPlateState.swift
//  HydroBar
//
//  L'unique emplacement des plaques du popover Mac (spec Coach § A2) : le
//  conseil du coach, sinon la touche suggérée, jamais les deux. La priorité
//  est celle de l'iPhone (`TodayPlates`). Pur.
//

import Foundation

struct PopoverPlateState: Equatable {
    enum Content: Equatable {
        case coach(CoachPlateState.Content)
        case presetSuggestion
    }

    private(set) var coach = CoachPlateState()
    private var shown: TodayPlate?
    /// Une fois le coach servi, l'emplacement reste vide jusqu'à la prochaine
    /// ouverture : un second clic ne tombe jamais sur une autre plaque.
    private var isAnswered = false

    init() {}

    var content: Content? {
        switch shown {
        case .coach: coach.content.map(Content.coach)
        case .presetSuggestion: .presetSuggestion
        default: nil
        }
    }

    /// Le popover s'ouvre : la priorité reprend.
    mutating func reopened() {
        shown = nil
        isAnswered = false
    }

    /// - Parameter isHeld: une note de sécurité ou un jalon est à l'écran, tout attend.
    mutating func update(advice: CoachAdvice?, todayEvents: [IntakeEvent], canOfferCue: Bool,
                         hasPresetSuggestion: Bool, isHeld: Bool) {
        coach.update(advice: advice, todayEvents: todayEvents, canOfferCue: canOfferCue)
        var candidates: Set<TodayPlate> = []
        if coach.content == .cueOffer || (coach.content != nil && !isAnswered) { candidates.insert(.coach) }
        if hasPresetSuggestion, !isAnswered { candidates.insert(.presetSuggestion) }
        shown = TodayPlates.shown(current: shown, candidates: candidates, safetyNoteShown: isHeld)
    }

    mutating func accepted(_ advice: CoachAdvice, event: IntakeEvent?, canOfferCue: Bool, at now: Date) {
        coach.accepted(advice, event: event, canOfferCue: canOfferCue, at: now)
        isAnswered = true
    }

    mutating func dismissed() {
        isAnswered = true
        shown = nil
    }

    mutating func closeCueOffer() {
        coach.closeCueOffer()
        dismissed()
    }
}

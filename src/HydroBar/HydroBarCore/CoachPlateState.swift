//
//  CoachPlateState.swift
//  HydroBar
//
//  Ce que montre la plaque du coach (iPhone, puis carte du Mac) : le conseil
//  du moment, ou « En faire une habitude ? » juste après un creux accepté,
//  une seule fois par conseil accepté. Pur.
//

import Foundation

struct CoachPlateState: Equatable {
    enum Content: Equatable {
        case advice(CoachAdvice)
        /// « En faire une habitude ? » : ouvre l'éditeur du déclic.
        case cueOffer
    }

    private var advice: CoachAdvice?
    /// La prise du creux accepté : annulée ou d'un autre jour, la proposition tombe.
    private var offeredFor: UUID?

    init() {}

    /// La proposition passe d'abord : elle suit un geste que la personne vient de faire.
    var content: Content? {
        offeredFor != nil ? .cueOffer : advice.map(Content.advice)
    }

    /// Au retour sur l'écran, à chaque changement du journal, à chaque minute.
    mutating func update(advice: CoachAdvice?, todayEvents: [IntakeEvent], canOfferCue: Bool) {
        self.advice = advice
        if !canOfferCue || !todayEvents.contains(where: { $0.id == offeredFor }) { offeredFor = nil }
    }

    /// `event` : la prise notée. `nil` pour le café, ou si le journal l'a refusée.
    mutating func accepted(_ advice: CoachAdvice, event: IntakeEvent?, canOfferCue: Bool) {
        self.advice = nil
        if advice.kind == .dip, canOfferCue, let event { offeredFor = event.id }
    }

    /// Refusée ou ouverte : la proposition ne revient pas.
    mutating func closeCueOffer() { offeredFor = nil }
}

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
    private struct Offer: Equatable {
        /// La prise du creux accepté : annulée ou d'un autre jour, la proposition tombe.
        let drinkID: UUID
        let drinkDate: Date
        let shownAt: Date
    }

    /// Le second toucher d'un double toucher sur « Boire » tombe sur « Choisir un moment ».
    static let doubleTapDelay: TimeInterval = 0.6
    private var offer: Offer?
    /// Un geste a répondu : la place reste vide jusqu'au prochain retour sur
    /// l'écran, un second toucher ne tombe jamais sur une autre plaque.
    private var isAnswered = false

    init() {}

    /// La proposition passe d'abord : elle suit un geste que la personne vient de faire.
    var content: Content? {
        offer != nil ? .cueOffer : isAnswered ? nil : advice.map(Content.advice)
    }

    /// Les plaques qui peuvent venir, `others` étant celles des autres sources.
    func candidates(among others: Set<TodayPlate>) -> Set<TodayPlate> {
        let own: Set<TodayPlate> = content == nil ? [] : [.coach]
        return isAnswered ? own : others.union(own)
    }

    /// Un retour sur l'écran : rien n'est plus sous le doigt.
    mutating func opened() { isAnswered = false }

    /// Au retour sur l'écran, à chaque changement du journal, à chaque minute.
    mutating func update(advice: CoachAdvice?, todayEvents: [IntakeEvent], canOfferCue: Bool) {
        self.advice = advice
        if !canOfferCue || !todayEvents.contains(where: { $0.id == offer?.drinkID }) { offer = nil }
    }

    /// `event` : la prise notée. `nil` pour le café, ou si le journal l'a refusée.
    mutating func accepted(_ advice: CoachAdvice, event: IntakeEvent?, canOfferCue: Bool, at now: Date) {
        self.advice = nil
        isAnswered = true
        if advice.kind == .dip, canOfferCue, let event {
            offer = Offer(drinkID: event.id, drinkDate: event.date, shownAt: now)
        }
    }

    /// L'heure du verre accepté : l'éditeur du déclic en part.
    var offeredDrinkDate: Date? { offer?.drinkDate }

    /// Faux un court instant après l'apparition de la proposition.
    func acceptsCueTap(at now: Date) -> Bool {
        guard let offer else { return false }
        return !(0..<Self.doubleTapDelay).contains(now.timeIntervalSince(offer.shownAt))
    }

    /// Refusée ou ouverte : la proposition ne revient pas.
    mutating func closeCueOffer() {
        offer = nil
        isAnswered = true
    }

    /// ✕ sur un conseil, ou « Boire » touché quand il n'est plus permis. Une
    /// proposition déjà là reste.
    mutating func dismissed() { isAnswered = true }
}

//
//  PopoverPlateState.swift
//  HydroBar
//
//  L'unique emplacement des plaques du popover Mac (spec Coach § A2) : le
//  conseil du coach, sinon la touche suggérée, jamais les deux. La priorité
//  est celle de l'iPhone (`TodayPlates`). Pur.
//

import Foundation

/// La touche suggérée, lue une fois : la plaque la garde telle quelle.
struct PresetOffer: Equatable {
    let preset: QuickPreset
    let replaced: QuickPreset
    let index: Int

    /// Les touches n'ont pas changé depuis la lecture.
    func isValid(in presets: [QuickPreset]) -> Bool {
        presets.indices.contains(index) && presets[index] == replaced && !presets.contains(preset)
    }
}

struct PopoverPlateState: Equatable {
    enum Content: Equatable {
        case coach(CoachPlateState.Content)
        case presetSuggestion(PresetOffer)
    }

    /// Ce qui entoure la plaque dans le popover.
    struct Surroundings {
        /// Une note de sécurité ou un jalon est à l'écran : tout attend.
        let isHeld: Bool
        /// Le journal est déplié dessous : rien n'arrive avant la prochaine
        /// ouverture, et ce qui part laisse sa place.
        let isLogOpen: Bool
    }

    private(set) var coach = CoachPlateState()
    private(set) var suggestion: PresetOffer?
    /// Popover fermé, rien ne se lit ni ne se calcule.
    private(set) var isOpen = false
    /// La plaque partie d'elle-même, journal ouvert : sa place reste, vide,
    /// jusqu'à la fermeture du popover ou du journal.
    private(set) var vacated: Content?
    private var shown: TodayPlate?
    /// Une plaque servie d'un geste, l'emplacement reste vide jusqu'à la
    /// prochaine ouverture : un second clic ne tombe jamais sur une autre.
    private var isAnswered = false
    /// Une plaque attendait sous le journal ouvert : replié, il ne la fait pas
    /// venir non plus.
    private var isWaiting = false
    /// Pas encore lue depuis l'ouverture : rien n'est sous le pointeur.
    private var isFresh = true

    init() {}

    var content: Content? {
        switch shown {
        case .coach: coach.content.map(Content.coach)
        case .presetSuggestion: suggestion.map(Content.presetSuggestion)
        default: nil
        }
    }

    /// Le popover s'ouvre : la priorité reprend. Revenir des statistiques ou de
    /// l'éditeur n'est pas une ouverture.
    mutating func opened() {
        isOpen = true
        isFresh = true
        isAnswered = false
        isWaiting = false
        coach.opened()
        shown = nil
        vacated = nil
    }

    mutating func closed() {
        isOpen = false
        vacated = nil
    }

    mutating func update(advice: CoachAdvice?, todayEvents: [IntakeEvent], canOfferCue: Bool,
                         suggestion: PresetOffer?, around: Surroundings) {
        guard isOpen else { return }
        let before = content
        coach.update(advice: advice, todayEvents: todayEvents, canOfferCue: canOfferCue)
        self.suggestion = suggestion
        var candidates: Set<TodayPlate> = []
        if coach.content == .cueOffer || (coach.content != nil && !isAnswered) { candidates.insert(.coach) }
        if suggestion != nil, !isAnswered { candidates.insert(.presetSuggestion) }
        let next = TodayPlates.shown(current: shown, candidates: candidates, safetyNoteShown: around.isHeld)
        let stays = next == shown

        defer { isFresh = false }
        guard around.isLogOpen, !isFresh else {
            shown = isWaiting ? nil : next
            vacated = nil
            return
        }
        guard let before else {
            shown = nil
            isWaiting = next != nil
            return
        }
        // Un conseil qui en remplace un autre est aussi une plaque qui part.
        if !stays || content.map({ !Self.isSamePlate($0, before) }) ?? true {
            shown = nil
            vacated = before
            isWaiting = next != nil
        }
    }

    private static func isSamePlate(_ one: Content, _ other: Content) -> Bool {
        switch (one, other) {
        case (.coach(.advice(let one)), .coach(.advice(let other))): one.kind == other.kind
        case (.coach(.cueOffer), .coach(.cueOffer)), (.presetSuggestion, .presetSuggestion): true
        default: false
        }
    }

    mutating func accepted(_ advice: CoachAdvice, event: IntakeEvent?, canOfferCue: Bool, at now: Date) {
        coach.accepted(advice, event: event, canOfferCue: canOfferCue, at: now)
        isAnswered = true
    }

    /// Le conseil n'était plus permis au moment du clic : rien n'est noté. La
    /// lecture qui suit retire la plaque, et rien ne prend sa place.
    mutating func refused() { isAnswered = true }

    mutating func dismissed() {
        isAnswered = true
        shown = nil
    }

    mutating func closeCueOffer() {
        coach.closeCueOffer()
        dismissed()
    }
}

//
//  GoalBonusGate.swift
//  HydroBar
//
//  Qui peut voir une proposition, à cet instant (spec Santé § 4.2). Pure,
//  pour être testée : lecture seule, profil médical, deux dernières heures
//  actives et « Retirer » du jour ferment tout, sur chaque appareil.
//

import Foundation

extension GoalBonus {
    /// Tout ce qui décide d'une proposition à un instant donné.
    struct Inputs {
        var now: Date
        var window: ActiveWindow
        var isReadOnly: Bool
        var workouts: [Workout]
        var temperatureMaxC: Double?
        var settings: Settings
        /// La valeur synchronisée `goalBonus` : bonus accepté et fermeture du jour.
        var bonusRaw: String
        var decisions: GoalBonusDecisions
    }

    /// Les propositions sont-elles ouvertes à cet instant ? Le seul endroit
    /// qui décide : lecture seule, profil médical, hors de la plage de
    /// proposition (deux dernières heures actives comprises) et « Retirer »
    /// du jour ferment tout. La plaque, la notification et leurs actions
    /// (Ajouter, Non merci) passent par ici.
    static func isOpen(_ inputs: Inputs, calendar: Calendar) -> Bool {
        !inputs.isReadOnly && !inputs.settings.suggestionsOff
            && isProposalTime(now: inputs.now, window: inputs.window)
            && !GoalBonusState.isClosed(in: inputs.bonusRaw, on: inputs.now, calendar: calendar)
    }

    /// La proposition à afficher maintenant, ou `nil`.
    static func currentProposal(_ inputs: Inputs, calendar: Calendar) -> Item? {
        guard isOpen(inputs, calendar: calendar) else { return nil }
        let now = inputs.now
        let items = compute(workouts: inputs.workouts, temperatureMaxC: inputs.temperatureMaxC, settings: inputs.settings)
        return proposals(from: items,
                         acceptedMl: GoalBonusState.ml(in: inputs.bonusRaw, on: now, calendar: calendar),
                         decisions: inputs.decisions,
                         isClosed: false).first
    }
}

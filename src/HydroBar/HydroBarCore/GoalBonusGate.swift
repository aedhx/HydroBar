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

    /// La proposition à afficher maintenant, ou `nil`.
    static func currentProposal(_ inputs: Inputs, calendar: Calendar) -> Item? {
        let now = inputs.now
        guard !inputs.isReadOnly, !inputs.settings.isMedical,
              isProposalTime(now: now, window: inputs.window)
        else { return nil }
        let items = compute(workouts: inputs.workouts, temperatureMaxC: inputs.temperatureMaxC, settings: inputs.settings)
        return proposals(from: items,
                         acceptedMl: GoalBonusState.ml(in: inputs.bonusRaw, on: now, calendar: calendar),
                         decisions: inputs.decisions,
                         isClosed: GoalBonusState.isClosed(in: inputs.bonusRaw, on: now, calendar: calendar)).first
    }
}

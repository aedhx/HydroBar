//
//  WorkoutReminder.swift
//  HydroBar
//
//  La notification « Après le sport » (spec Santé § 5.3) : « Belle séance de
//  45 min · buvez 40 cl », avec l'action « Ajouter 40 cl à l'objectif du
//  jour » si le bonus Sport est actif. Ni dans les deux dernières heures
//  actives, ni hors des heures actives. Profil médical : le rappel de boire
//  part, sans bonus. Le texte ne dit jamais « tout de suite » : iOS ne
//  garantit pas l'heure de la livraison en arrière-plan.
//
//  L'action de la notification passe par les mêmes gardes qu'une proposition
//  à l'écran (`canAccept`) : une notification touchée après « Retirer »,
//  après l'heure limite ou en profil médical n'ajoute rien.
//

import Foundation

enum WorkoutReminder {
    struct Content: Equatable {
        let body: String
        /// Bonus proposé en action, `nil` sans bonus.
        let bonus: GoalBonus.Item?
    }

    /// L'état à relire au moment du toucher.
    struct AcceptState {
        var now: Date
        var window: ActiveWindow
        var isReadOnly: Bool
        var isMedical: Bool
        var sportBonusOn: Bool
        /// La valeur synchronisée `goalBonus` (bonus accepté et fermeture du jour).
        var bonusRaw: String
        var decisions: GoalBonusDecisions
    }

    /// Commence par le préfixe des rappels : le ménage des rappels livrés le
    /// range avec les autres.
    static let identifierPrefix = "\(ReminderSchedule.identifierPrefix)_WORKOUT_"
    static let bonusAction = "ADD_GOAL_BONUS"
    static let bonusCategoryPrefix = "WORKOUT_BONUS_"
    static let bonusKeyInfo = "bonusKey"
    static let bonusMlInfo = "bonusMl"
    static let seenLimit = 50
    /// Montants possibles d'un bonus (multiples de 50 ml jusqu'au plafond) :
    /// une catégorie par montant, dont l'action porte le montant dans son titre.
    static let bonusAmounts: [Double] = Array(stride(from: GoalBonus.stepMl, through: GoalBonus.capMl, by: GoalBonus.stepMl))

    static func categoryIdentifier(bonusMl: Double) -> String {
        bonusCategoryPrefix + String(Int(bonusMl))
    }

    /// Ce qui décide du bonus proposé avec le rappel.
    struct BonusState {
        var sportOn: Bool
        var isMedical: Bool
        var acceptedMl: Double
        var decisions: GoalBonusDecisions
        /// « Retirer » a fermé les propositions du jour.
        var isClosed = false
    }

    /// `nil` si la séance n'est pas éligible ou si l'heure ne s'y prête pas.
    static func content(for workout: GoalBonus.Workout, now: Date, window: ActiveWindow, bonus state: BonusState,
                        format: (Double) -> String) -> Content? {
        guard let amount = GoalBonus.amountMl(for: workout), GoalBonus.isProposalTime(now: now, window: window) else {
            return nil
        }
        var bonus: GoalBonus.Item?
        if state.sportOn {
            let items = GoalBonus.compute(workouts: [workout], temperatureMaxC: nil,
                                          settings: GoalBonus.Settings(sport: true, heat: false, isMedical: state.isMedical))
            bonus = GoalBonus.proposals(from: items, acceptedMl: state.acceptedMl, decisions: state.decisions,
                                        isClosed: state.isClosed).first
        }
        let body = String(format: String(localized: "Nice %@ workout · drink %@.",
                                         comment: "After-workout reminder; first %@ is a duration (45 min), second an amount"),
                          GoalBonus.durationText(minutes: workout.minutes), format(amount))
        return Content(body: body, bonus: bonus)
    }

    /// L'action « Ajouter … à l'objectif du jour » est-elle encore permise ?
    /// Les mêmes gardes qu'une proposition à l'écran, relues au moment du
    /// toucher : lecture seule, profil médical, Sport éteint, hors de la
    /// plage de proposition, « Retirer » du jour, choix déjà fait. Une clé ou
    /// un montant qui ne vient pas d'une de nos notifications est refusé.
    static func canAccept(key: String, amountMl: Double, _ state: AcceptState, calendar: Calendar) -> Bool {
        key.hasPrefix("workout:") && bonusAmounts.contains(amountMl)
            && !state.isReadOnly && !state.isMedical && state.sportBonusOn
            && GoalBonus.isProposalTime(now: state.now, window: state.window)
            && !GoalBonusState.isClosed(in: state.bonusRaw, on: state.now, calendar: calendar)
            && !state.decisions.keys.contains(key)
    }

    /// Registre des séances déjà vues : une séance ne donne qu'une notification.
    static func remember(_ id: String, in seen: [String]) -> [String] {
        guard !seen.contains(id) else { return seen }
        return Array((seen + [id]).suffix(seenLimit))
    }
}

//
//  WorkoutReminder.swift
//  HydroBar
//
//  La notification « Après le sport » (spec Santé § 5.3) : « Belle séance de
//  45 min · buvez 40 cl », avec l'action « Ajouter 40 cl à l'objectif du
//  jour » si le bonus Sport est actif. Ni dans les deux dernières heures
//  actives, ni hors des heures actives. Profil médical : le rappel de boire
//  part, sans quantité ni bonus. Le texte ne dit jamais « tout de suite » : iOS ne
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

    /// Commence par le préfixe des rappels : le ménage des rappels livrés le
    /// range avec les autres.
    static let identifierPrefix = "\(ReminderSchedule.identifierPrefix)_WORKOUT_"
    static let bonusAction = "ADD_GOAL_BONUS"
    static let dismissAction = "DISMISS_GOAL_BONUS"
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

    /// `nil` si la séance n'est pas éligible ou si l'heure ne s'y prête pas.
    /// Le bonus vient de la même porte que la plaque (`GoalBonus.currentProposal`) :
    /// sans bonus (Sport éteint, médical, lecture seule, « Retirer »), le rappel
    /// de boire part quand même.
    static func content(for workout: GoalBonus.Workout, _ inputs: GoalBonus.Inputs, calendar: Calendar,
                        format: (Double) -> String) -> Content? {
        guard let amount = GoalBonus.amountMl(for: workout),
              GoalBonus.isProposalTime(now: inputs.now, window: inputs.window)
        else { return nil }
        var own = inputs
        own.workouts = [workout]
        own.temperatureMaxC = nil
        own.settings.heat = false
        let bonus = GoalBonus.currentProposal(own, calendar: calendar)
        let duration = GoalBonus.durationText(minutes: workout.minutes)
        // La quantité d'un suivi médical vient du médecin, jamais d'ici. Même
        // texte quand un autre appareil a coupé les propositions.
        guard !inputs.settings.suggestionsOff else {
            return Content(body: String(format: String(localized: "Nice %@ workout · remember to drink.",
                                                       comment: "After-workout reminder without an amount; %@ is a duration (45 min)"),
                                        duration), bonus: nil)
        }
        let body = String(format: String(localized: "Nice %@ workout · drink %@.",
                                         comment: "After-workout reminder; first %@ is a duration (45 min), second an amount"),
                          duration, format(amount))
        return Content(body: body, bonus: bonus)
    }

    /// L'action « Ajouter … à l'objectif du jour » est-elle encore permise ?
    /// La porte commune (`GoalBonus.isOpen`), relue au toucher, plus Sport
    /// allumé, un choix pas encore fait, et une clé et un montant qui viennent
    /// bien d'une de nos notifications. `issuedAt` : la date de la notification ;
    /// celle d'hier ne vaut rien aujourd'hui.
    static func canAccept(key: String, amountMl: Double, issuedAt: Date, _ inputs: GoalBonus.Inputs,
                          calendar: Calendar) -> Bool {
        bonusAmounts.contains(amountMl) && inputs.settings.sport
            && canDismiss(key: key, issuedAt: issuedAt, inputs, calendar: calendar)
    }

    /// « Non merci » : mêmes conditions que l'ajout, sans le montant ni Sport.
    static func canDismiss(key: String, issuedAt: Date, _ inputs: GoalBonus.Inputs, calendar: Calendar) -> Bool {
        key.hasPrefix("workout:") && calendar.isDate(issuedAt, inSameDayAs: inputs.now)
            && GoalBonus.isOpen(inputs, calendar: calendar) && !inputs.decisions.keys.contains(key)
    }

    /// « Ajouter » refusé parce que le journal ne s'écrit pas : la notification
    /// a disparu avec le toucher, il faut donc le dire. La plaque
    /// d'Aujourd'hui propose encore l'ajout.
    static func refusalText(_ refusal: JournalRefusal) -> String {
        switch refusal {
        case .unavailable:
            return String(localized: "Today's goal was not changed: HydroBar can't read your log right now. Open HydroBar to try again.",
                          comment: "Notification after tapping Add to Today's Goal while the log cannot be read")
        case .newerVersion:
            return String(localized: "This data comes from a newer version of HydroBar. Update HydroBar on this device to keep logging.",
                          comment: "Notice when the intake log was written by a newer version")
        }
    }

    /// Registre des séances déjà vues : une séance ne donne qu'une notification.
    static func remember(_ id: String, in seen: [String]) -> [String] {
        guard !seen.contains(id) else { return seen }
        return Array((seen + [id]).suffix(seenLimit))
    }
}

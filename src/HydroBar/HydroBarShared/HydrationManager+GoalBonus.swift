//
//  HydrationManager+GoalBonus.swift
//  HydroBar
//
//  Objectif adaptatif côté manager (spec Santé § 4.3) : le bonus accepté du
//  jour (réglage synchronisé `goalBonus`), les choix du jour (locaux) et le
//  profil médical. Le calcul des propositions est dans le Core ; les
//  sources (Santé, météo) sont sur iPhone seulement.
//

import Foundation
import UserNotifications

extension HydrationManager {

    var goalBonusRaw: String { UserDefaults.standard.string(forKey: GoalBonusState.key) ?? "" }

    func goalBonusMl(on date: Date) -> Double {
        GoalBonusState.ml(in: goalBonusRaw, on: date, calendar: .current)
    }

    /// Le bonus accepté aujourd'hui, 0 sans bonus.
    var todayGoalBonusMl: Double { goalBonusMl(on: Date()) }

    /// « Je suis un avis médical », choisi sur cet appareil : seul cas où l'app
    /// parle du médecin.
    var isMedicalProfile: Bool { UsageReasonGate.isMedical(defaults: .standard) }

    /// Ni calcul, ni proposition : avis médical, ou coupé depuis un autre appareil.
    /// Seul point de décision du lien « D'où vient ce chiffre ? » des réglages.
    var goalSuggestionsAreOff: Bool { UsageReasonGate.suggestionsAreOff(defaults: .standard) }

    /// Coupé depuis un autre appareil : le dire ici, sans la raison.
    var showsSuggestionsOffNote: Bool { goalSuggestionsAreOff && !isMedicalProfile }

    /// La plage active d'aujourd'hui en dates (repli 8 h – 22 h).
    func todayActiveWindow(_ now: Date = Date()) -> ActiveWindow {
        let rules = dayRules(on: now)
        return ActiveWindow.resolved(on: now, startHour: rules.startHour, endHour: rules.endHour, calendar: .current)
    }

    func goalBonusDecisions(now: Date = Date()) -> GoalBonusDecisions {
        GoalBonusDecisions.load(UserDefaults.standard.string(forKey: GoalBonusDecisions.key), on: now, calendar: .current)
    }

    /// « Retirer » a fermé les propositions du jour (valeur synchronisée).
    func isGoalBonusClosed(now: Date = Date()) -> Bool {
        GoalBonusState.isClosed(in: goalBonusRaw, on: now, calendar: .current)
    }

    /// Ce qui décide d'une proposition à cet instant, tel que l'appareil le
    /// voit : la plaque, l'ajout et la notification passent tous par là.
    func goalBonusInputs(workouts: [GoalBonus.Workout] = [], temperatureMaxC: Double? = nil,
                         now: Date = Date()) -> GoalBonus.Inputs {
        let defaults = UserDefaults.standard
        let settings = GoalBonus.Settings(sport: defaults.bool(forKey: DeviceOnlyKeys.adaptiveSport),
                                          heat: defaults.bool(forKey: DeviceOnlyKeys.adaptiveHeat),
                                          suggestionsOff: goalSuggestionsAreOff)
        return GoalBonus.Inputs(now: now, window: todayActiveWindow(now), isReadOnly: isLogReadOnly,
                                workouts: workouts, temperatureMaxC: temperatureMaxC, settings: settings,
                                bonusRaw: goalBonusRaw, decisions: goalBonusDecisions(now: now))
    }

    /// « Ajouter » : le montant rejoint le bonus du jour (plafonné) et
    /// l'objectif du jour est noté dans le journal (`goalDidChange`). Refusé
    /// quand les propositions sont fermées (`GoalBonus.isOpen`).
    func acceptGoalBonus(key: String, amountMl: Double, now: Date = Date()) {
        var decisions = goalBonusDecisions(now: now)
        guard GoalBonus.isOpen(goalBonusInputs(now: now), calendar: .current),
              !decisions.keys.contains(key), amountMl > 0 else { return }
        decisions.insert(key)
        UserDefaults.standard.set(decisions.encoded(), forKey: GoalBonusDecisions.key)
        objectWillChange.send()
        UserDefaults.standard.set(GoalBonusState.adding(amountMl, to: goalBonusRaw, on: now, calendar: .current),
                                  forKey: GoalBonusState.key)
        goalDidChange()
    }

    #if os(iOS)
    /// « Ajouter … à l'objectif du jour » depuis la notification « Après le
    /// sport » : la porte commune relue au toucher, puis `acceptGoalBonus`.
    /// L'appelant a rattrapé le retard (`prepareForOutsideAction`) ; si le
    /// journal refuse encore les écritures, une notification le dit.
    @discardableResult
    func acceptWorkoutBonusFromNotification(key: String, amountMl: Double, issuedAt: Date, now: Date = Date()) -> Bool {
        if let refusal = journal.refusal {
            tellBonusWasRefused(refusal)
            return false
        }
        guard WorkoutReminder.canAccept(key: key, amountMl: amountMl, issuedAt: issuedAt, goalBonusInputs(now: now), calendar: .current)
        else { return false }
        acceptGoalBonus(key: key, amountMl: amountMl, now: now)
        return true
    }

    private func tellBonusWasRefused(_ refusal: JournalRefusal) {
        let content = UNMutableNotificationContent()
        content.title = "HydroBar"
        content.body = WorkoutReminder.refusalText(refusal)
        let request = UNNotificationRequest(identifier: "GOAL_BONUS_REFUSED", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    /// « Non merci » depuis la notification : l'item est écarté pour la journée.
    @discardableResult
    func dismissWorkoutBonusFromNotification(key: String, issuedAt: Date, now: Date = Date()) -> Bool {
        guard WorkoutReminder.canDismiss(key: key, issuedAt: issuedAt, goalBonusInputs(now: now), calendar: .current)
        else { return false }
        dismissGoalBonus(key: key, now: now)
        return true
    }
    #endif

    /// « Non merci » : l'item est écarté pour la journée.
    func dismissGoalBonus(key: String, now: Date = Date()) {
        var decisions = goalBonusDecisions(now: now)
        decisions.insert(key)
        objectWillChange.send()
        UserDefaults.standard.set(decisions.encoded(), forKey: GoalBonusDecisions.key)
    }

    /// « Retirer » : le bonus revient à 0 et plus rien n'est proposé ce jour-là.
    func removeTodayGoalBonus(now: Date = Date()) {
        objectWillChange.send()
        UserDefaults.standard.set(GoalBonusState.closedValue(on: now, calendar: .current), forKey: GoalBonusState.key)
        goalDidChange()
        #if os(iOS)
        clearWorkoutBonusNotifications()
        #endif
    }

    #if os(iOS)
    /// Une notification « Après le sport » restée à l'écran ne propose plus
    /// rien une fois les propositions du jour fermées : on la retire.
    private func clearWorkoutBonusNotifications() {
        let center = UNUserNotificationCenter.current()
        center.getDeliveredNotifications { delivered in
            // Seulement celles qui portent l'action Ajouter : les rappels de boire seuls restent.
            let ids = delivered.map(\.request)
                .filter { $0.identifier.hasPrefix(WorkoutReminder.identifierPrefix)
                    && $0.content.categoryIdentifier.hasPrefix(WorkoutReminder.bonusCategoryPrefix) }
                .map(\.identifier)
            center.removeDeliveredNotifications(withIdentifiers: ids)
        }
    }
    #endif
}

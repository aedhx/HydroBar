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

extension HydrationManager {

    var goalBonusRaw: String { UserDefaults.standard.string(forKey: GoalBonusState.key) ?? "" }

    func goalBonusMl(on date: Date) -> Double {
        GoalBonusState.ml(in: goalBonusRaw, on: date, calendar: .current)
    }

    /// Le bonus accepté aujourd'hui, 0 sans bonus.
    var todayGoalBonusMl: Double { goalBonusMl(on: Date()) }

    /// Raison d'utilisation « médical » : ni calcul, ni proposition.
    var isMedicalProfile: Bool { UsageReasonGate.isMedical(defaults: .standard) }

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

    /// « Ajouter » : le montant rejoint le bonus du jour (plafonné) et
    /// l'objectif du jour est noté dans le journal (`goalDidChange`).
    func acceptGoalBonus(key: String, amountMl: Double, now: Date = Date()) {
        var decisions = goalBonusDecisions(now: now)
        guard !isLogReadOnly, !isMedicalProfile, !isGoalBonusClosed(now: now), !decisions.keys.contains(key), amountMl > 0 else { return }
        decisions.insert(key)
        UserDefaults.standard.set(decisions.encoded(), forKey: GoalBonusDecisions.key)
        objectWillChange.send()
        UserDefaults.standard.set(GoalBonusState.adding(amountMl, to: goalBonusRaw, on: now, calendar: .current),
                                  forKey: GoalBonusState.key)
        goalDidChange()
    }

    /// « Ajouter … à l'objectif du jour » depuis la notification « Après le
    /// sport » : mêmes gardes qu'une proposition à l'écran, relues au toucher
    /// (« Retirer », heure limite, profil médical, lecture seule, Sport), puis
    /// le chemin commun `acceptGoalBonus`.
    @discardableResult
    func acceptWorkoutBonusFromNotification(key: String, amountMl: Double, now: Date = Date()) -> Bool {
        let state = WorkoutReminder.AcceptState(
            now: now, window: todayActiveWindow(now), isReadOnly: isLogReadOnly, isMedical: isMedicalProfile,
            sportBonusOn: UserDefaults.standard.bool(forKey: DeviceOnlyKeys.adaptiveSport),
            bonusRaw: goalBonusRaw, decisions: goalBonusDecisions(now: now))
        guard WorkoutReminder.canAccept(key: key, amountMl: amountMl, state, calendar: .current) else { return false }
        acceptGoalBonus(key: key, amountMl: amountMl, now: now)
        return true
    }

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
    }
}

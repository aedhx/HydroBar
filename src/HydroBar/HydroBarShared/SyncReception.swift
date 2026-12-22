//
//  SyncReception.swift
//  HydroBar
//
//  Ce que fait une réception (spec § 5.4), séparé de `HydrationManager` pour
//  être testé avec un vrai journal sans faire tourner le manager de l'app.
//

import Foundation

/// L'hôte d'une réception : le journal, les réglages et les effets d'une
/// prise. `HydrationManager` en est l'implémentation de l'app.
protocol SyncReceptionHost: AnyObject {
    var journal: HydrationStore { get }
    var settingsSync: SettingsSyncStore { get }
    var targetMl: Double { get }
    /// Dernière prise, d'où partent les rappels.
    var lastDrinkDate: Date? { get set }
    @discardableResult func rollOverIfNewDay() -> Bool
    /// Relit les `@AppStorage` synchronisés (`SyncedStorage.reload`), le
    /// journal reçu étant déjà appliqué, pas encore publié.
    func reloadSyncedStorage()
    func publishJournal()
    /// Bu sur l'autre appareil : la pastille et le rappel affiché ici tombent.
    func reminderAnsweredElsewhere()
    func scheduleNotifications()
    func celebrateIfGoalJustReached(previousTotal: Double)
    /// Marque l'objectif de `day` comme déjà fêté, ici et sur l'anneau.
    func skipGoalCelebration(on day: Date)
    func syncToAppGroup()
}

enum SyncReception {
    /// Une réception : comme une prise locale pour l'anneau, le journal, le
    /// widget, l'allure, les rappels et la fête de l'objectif ; sans retour
    /// haptique, sans son, sans pile d'annulation et sans `intakeAdded`.
    ///
    /// Lot de la première synchro (`isInitialSync`) : un import en bloc. Un
    /// objectif qu'il fait franchir l'a été ailleurs, parfois des heures
    /// plus tôt ; on ne le fête pas après coup.
    static func apply(_ outcome: SyncMerge.Outcome, to host: some SyncReceptionHost, now: Date = Date()) {
        let journal = host.journal
        guard !journal.isReadOnly else { return }
        host.rollOverIfNewDay()
        let previousTotal = journal.todayTotal
        let previousGoal = host.targetMl

        // Le journal avant les réglages : une contenance reçue juge la gourde en
        // cours finie ou non avec les prises du même lot, sous l'ancienne
        // contenance (`bottleCapacityDidChange`). Rien n'est publié avant la fin.
        if outcome.logChanged {
            journal.applyRemote(outcome.log)
        }
        var settingsChanged = false
        // Chaque réglage reçu est écrit ; il suffit d'un seul pour tout relire.
        for update in outcome.settings where host.settingsSync.applyRemote(update) {
            settingsChanged = true
        }
        // Tout de suite : la suite (objectif, rappels, fête) lit les valeurs reçues.
        if settingsChanged { host.reloadSyncedStorage() }
        // Objectif reçu (par défaut, par jour de semaine ou plan des jours) :
        // la journée se juge contre lui, comme après un réglage local. Si
        // l'autre appareil a déjà envoyé l'objectif du jour, rien à noter.
        let goal = host.targetMl
        if settingsChanged, goal != previousGoal, journal.log.goal(on: now, calendar: journal.calendar) != goal {
            journal.setTodayGoal(goal)
        }
        let celebrates = !outcome.isInitialSync
        if !celebrates, GoalCelebration.justReached(previousTotalMl: previousTotal,
                                                    newTotalMl: journal.todayTotal, goalMl: goal) {
            // Avant que l'anneau ne bouge : la fête de l'iPhone suit le total.
            host.skipGoalCelebration(on: now)
        }
        host.publishJournal()

        // Les rappels partent de la dernière prise, d'où qu'elle vienne.
        if let latest = outcome.latestIntakeDate(notAfter: now),
           host.lastDrinkDate.map({ latest > $0 }) ?? true {
            host.lastDrinkDate = latest
        }
        if outcome.addsIntake(sameDayAs: now, calendar: journal.calendar) {
            host.reminderAnsweredElsewhere()
        }
        host.scheduleNotifications()
        if celebrates {
            host.celebrateIfGoalJustReached(previousTotal: previousTotal)
        }
        host.syncToAppGroup()
    }
}

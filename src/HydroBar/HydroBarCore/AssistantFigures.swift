//
//  AssistantFigures.swift
//  HydroBarCore
//
//  Les chiffres des réponses fixes, tirés du journal : ceux que l'app montre
//  déjà ailleurs, mis en forme dans l'unité de la personne.
//

import Foundation

struct AssistantFigures: Equatable, Sendable {
    let today, goal, remaining, yesterday: String
    /// Comme l'anneau (`GoalReach`) : le reste, arrondi, ne suffit pas à le dire.
    let goalIsReached: Bool
    /// Les 7 derniers jours, aujourd'hui compris, et non la semaine du
    /// calendrier : la phrase affichée le dit.
    let weekTotal: String
    /// Celle du tableau de bord sur 7 jours (`DashboardTotals.averageDailyMl`),
    /// et non `HydrationStats.weekSummary`, qui divise toujours par 7.
    let dailyAverage: String
    /// « Sur N jours » : `DashboardTotals.eligibleDays`, à dire avec la moyenne.
    /// Les jours passés sans prise comptent, dès la première prise du journal ;
    /// aujourd'hui, seulement s'il a une prise. À 0 : « rien noté sur cette
    /// période », jamais une moyenne de zéro.
    let averageDays: Int
    let streakDays: Int
    /// Aujourd'hui, estimée ; nil : aucune boisson caféinée notée.
    let caffeineMg: Int?
}

extension AssistantFigures {
    /// - Parameter goalMl: l'objectif d'aujourd'hui.
    init(log: IntakeLog, now: Date, calendar: Calendar, goalMl: Double, streakDays: Int, unit: AppUnit, locale: Locale) {
        func text(_ ml: Double) -> String { unit.format(ml: ml, locale: locale) }
        let week = Dashboard.snapshot(log: log, query: DashboardQuery(period: .week), now: now, calendar: calendar, defaultGoalMl: goalMl)
        let events = log.events(on: now, calendar: calendar)
        let todayMl = events.totalHydratedMl
        self.init(today: text(todayMl), goal: text(goalMl), remaining: text(max(goalMl - todayMl, 0)),
                  yesterday: text(week.allDays.dropLast().last?.hydratedMl ?? 0),
                  goalIsReached: GoalReach.isReached(amountMl: todayMl, goalMl: goalMl),
                  weekTotal: text(week.totals.totalMl), dailyAverage: text(week.totals.averageDailyMl),
                  // Sept jours vides après une vieille prise : le tableau de bord dit « 0 sur 6 jours ».
                  averageDays: week.totals.trackedDays == 0 ? 0 : week.totals.eligibleDays,
                  streakDays: streakDays,
                  caffeineMg: Caffeine.estimate(events: events, custom: log.customDrinks).map { Int($0.mg) })
    }
}

extension DrinkPhraseParser.Proposal {
    /// Le temps de lire la carte et de toucher « Ajouter ».
    private static let readingTime: TimeInterval = 5 * 60

    /// Bue à l'instant, et non plus tôt : la prise prend alors l'heure du toucher.
    /// - Parameter askedAt: l'instant de la question. Une autre heure a été dite,
    ///   ou corrigée sur la carte : elle est gardée. nil : pas connu.
    func isNow(_ now: Date, askedAt: Date? = nil, calendar: Calendar) -> Bool {
        date == askedAt ?? date && now.timeIntervalSince(date) < Self.readingTime && calendar.isDate(date, inSameDayAs: now)
    }
}

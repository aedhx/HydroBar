//
//  HydrationManager+Days.swift
//  HydroBar
//
//  Jours travaillés et jours off : lecture du plan et règles effectives de
//  chaque journée. Le modèle est dans DayPlan.swift.
//

import Foundation

extension HydrationManager {

    var dayPlan: DayPlan {
        get {
            if let cache = dayPlanCache, cache.raw == dayPlanRaw { return cache.plan }
            let plan = DayPlan.decode(dayPlanRaw)
            dayPlanCache = (dayPlanRaw, plan)
            return plan
        }
        set {
            objectWillChange.send()
            archiveElapsedLeave(replacedBy: newValue)
            var plan = newValue
            plan.pruneOverrides(before: Date(), calendar: .current)
            dayPlanRaw = plan.encoded()
            // L'objectif, la plage active et les rappels du jour peuvent changer.
            goalDidChange()
        }
    }

    /// Avant d'écrire un nouveau plan : si les congés actuels (plan activé)
    /// ont déjà des jours écoulés que le nouveau plan ne couvre plus (congés
    /// terminés, remplacés ou plan désactivé), ces jours passent en pause
    /// archivée. La série les lisait dans le plan ; sans cela ils deviendraient
    /// des jours manqués.
    private func archiveElapsedLeave(replacedBy newPlan: DayPlan) {
        let old = dayPlan
        guard old.enabled, let start = old.leaveStart, let end = old.leaveEnd, start <= end else { return }
        let calendar = Calendar.current
        let today = Date()
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: today))
        else { return }
        let elapsedEnd = min(end, IntakeLog.dayKey(for: yesterday, calendar: calendar))
        guard start <= elapsedEnd else { return }
        if newPlan.enabled, let newStart = newPlan.leaveStart, let newEnd = newPlan.leaveEnd,
           newStart <= start, elapsedEnd <= newEnd { return }
        let store = StreakPauseStore()
        let existing = store.load()
        let archived = StreakPauses.archivingLeave(start: start, end: end, existing: existing,
                                                   today: today, calendar: calendar)
        if archived != existing { store.save(archived) }
    }

    var focusDayKind: DayKind? { DayKind(rawValue: focusDayKindRaw) }

    /// Appelée par le filtre de Concentration, `nil` à sa désactivation.
    func setFocusDayKind(_ kind: DayKind?) {
        guard focusDayKind != kind else { return }
        objectWillChange.send()
        focusDayKindRaw = kind?.rawValue ?? ""
        goalDidChange()
    }

    private var workSettings: DayPlan.WorkSettings {
        DayPlan.WorkSettings(startHour: activeHoursStart, endHour: activeHoursEnd,
                             intervalMinutes: reminderIntervalMinutes)
    }

    func dayRules(on date: Date) -> DayRules {
        let calendar = Calendar.current
        // La Concentration ne vaut que pour la journée en cours.
        let focus = calendar.isDate(date, inSameDayAs: Date()) ? focusDayKind : nil
        return dayPlan.rules(on: date, calendar: calendar, work: workSettings, focusKind: focus)
    }

    var todayRules: DayRules { dayRules(on: Date()) }

    var todayKind: DayKind { todayRules.kind }

    /// Le type d'aujourd'hui vient d'une Concentration : un choix ponctuel
    /// n'y changerait rien tant qu'elle est active.
    var todayKindSetByFocus: Bool { dayPlan.enabled && focusDayKind != nil }

    func setTodayKind(_ kind: DayKind) {
        var plan = dayPlan
        plan.setKind(kind, on: Date(), calendar: .current)
        dayPlan = plan
    }

    /// Objectif prévu pour une journée, bonus accepté du jour compris (spec
    /// Santé § 4.3). Un bonus d'un autre jour ne compte pas.
    func plannedGoal(on date: Date) -> Double {
        GoalBonusState.adjustedGoal(scheduledGoal(on: date), raw: goalBonusRaw, on: date, calendar: .current)
    }

    /// Objectif prévu sans bonus : celui des jours off s'il est fixé, sinon
    /// l'objectif du jour de la semaine, sinon l'objectif par défaut.
    func scheduledGoal(on date: Date) -> Double {
        if dayRules(on: date).kind == .off, let offGoal = dayPlan.offGoalMl {
            return offGoal
        }
        return weekdayGoals.goal(on: date, calendar: .current, default: defaultTargetMl)
    }

    /// Les objectifs des 7 jours suivants, pour les widgets : ils passent
    /// minuit sans l'app, parfois plusieurs fois.
    func goalsAhead(from now: Date) -> [String: Double] {
        let calendar = Calendar.current
        let days = (1...7).compactMap { calendar.date(byAdding: .day, value: $0, to: now) }
        return Dictionary(days.map { (DayKey.string(for: $0, calendar: calendar), clampedGoal(plannedGoal(on: $0))) }) { first, _ in first }
    }

    /// Règles de chaque journée pour le planificateur de rappels, figées au
    /// moment de la planification : il les lit pour chaque date candidate.
    func dayRulesProvider(now: Date) -> ((Date) -> DayRules)? {
        let plan = dayPlan
        guard plan.enabled else { return nil }
        let work = workSettings
        let focus = focusDayKind
        let calendar = Calendar.current
        return { date in
            plan.rules(on: date, calendar: calendar, work: work,
                       focusKind: calendar.isDate(date, inSameDayAs: now) ? focus : nil)
        }
    }
}

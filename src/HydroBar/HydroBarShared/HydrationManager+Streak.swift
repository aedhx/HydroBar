//
//  HydrationManager+Streak.swift
//  HydroBar
//
//  La série calme côté app : recalcul, pauses, jalons, instantané du widget
//  et note de sécurité. La logique vit dans Core (StreakEngine, StreakPauses,
//  Milestones, IntakeSafety) ; ce fichier ne fait que la brancher.
//

import Foundation

extension HydrationManager {
    static let safetyDismissedKey = "safetyNoteDismissedDay"

    var streakPauses: [StreakPause] {
        StreakPauseStore().load()
    }

    /// Les congés du plan des jours, s'il est activé.
    var declaredLeave: ClosedRange<String>? {
        let plan = dayPlan
        guard plan.enabled, let start = plan.leaveStart, let end = plan.leaveEnd, start <= end else { return nil }
        return start...end
    }

    /// Recalcule la série et les jalons. Appelée par `refreshDerivedState()`.
    func refreshStreak(now: Date = Date()) {
        let calendar = Calendar.current
        let status = StreakEngine.status(entries: historyEntries, pauses: streakPauses, leave: declaredLeave,
                                         today: now, todayAmountMl: currentMl, todayGoalMl: targetMl,
                                         calendar: calendar)
        if status != streakStatus { streakStatus = status }
        let ring = Milestones.hasClosedRing(entries: historyEntries, todayAmountMl: currentMl,
                                            todayGoalMl: targetMl)
        milestones.update(reached: Milestones.reached(best: status.best, hasClosedRing: ring),
                          hasData: !historyEntries.isEmpty || currentMl > 0)
    }

    /// Les parts d'objectif des 7 derniers jours, pour les vagues d'une carte de jalon.
    func weekShares() -> [Double] {
        FeltWaves.shares(history: historyEntries, today: todayForStats, calendar: .current)
    }

    func setShowStreak(_ visible: Bool) {
        showStreak = visible
        syncToAppGroup()
    }

    @discardableResult
    func declarePause(reason: StreakPause.Reason, start: StreakPauses.Start, days: Int) -> Bool {
        let store = StreakPauseStore()
        switch StreakPauses.declare(reason: reason, start: start, days: days, existing: store.load(),
                                    today: Date(), calendar: .current) {
        case .success(let pauses):
            store.save(pauses)
            refreshStreak()
            syncToAppGroup()
            #if os(iOS)
            // Une pause fait taire le bilan programmé.
            scheduleNotifications()
            #endif
            return true
        case .failure:
            return false
        }
    }

    func resumeStreak() {
        let store = StreakPauseStore()
        store.save(StreakPauses.resume(store.load(), today: Date(), calendar: .current))
        refreshStreak()
        syncToAppGroup()
        #if os(iOS)
        scheduleNotifications()
        #endif
    }

    /// Ce que le widget affiche ; `nil` si la série est masquée ou vide.
    var streakSnapshot: StreakSnapshot? {
        guard showStreak, streakStatus.current > 0 || streakStatus.today == .paused else { return nil }
        return StreakSnapshot(current: streakStatus.current,
                              todayRegular: streakStatus.today == .regular,
                              paused: streakStatus.today == .paused,
                              computedOn: Date())
    }

    // MARK: - Plafond de sécurité

    /// Note calme du jour, sauf si l'utilisateur l'a fermée aujourd'hui.
    var safetyNote: SafetyNote? {
        let key = IntakeLog.dayKey(for: Date(), calendar: .current)
        guard UserDefaults.standard.string(forKey: Self.safetyDismissedKey) != key else { return nil }
        return IntakeSafety.note(todayEvents: todayEvents, totalMl: currentMl, goalMl: targetMl, now: Date())
    }

    func dismissSafetyNote() {
        objectWillChange.send()
        UserDefaults.standard.set(IntakeLog.dayKey(for: Date(), calendar: .current),
                                  forKey: Self.safetyDismissedKey)
    }
}

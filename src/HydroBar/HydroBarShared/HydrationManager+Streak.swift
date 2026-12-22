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

    /// Recalcule la série et les jalons. Appelée par `refreshDerivedState()`.
    func refreshStreak(now: Date = Date()) {
        let calendar = Calendar.current
        let plan = dayPlan
        var leave: ClosedRange<String>?
        if plan.enabled, let start = plan.leaveStart, let end = plan.leaveEnd, start <= end {
            leave = start...end
        }
        let status = StreakEngine.status(entries: historyEntries, pauses: streakPauses, leave: leave,
                                         today: now, todayAmountMl: currentMl, todayGoalMl: targetMl,
                                         calendar: calendar)
        if status != streakStatus { streakStatus = status }
        let ring = Milestones.hasClosedRing(entries: historyEntries, todayAmountMl: currentMl,
                                            todayGoalMl: targetMl)
        milestones.update(reached: Milestones.reached(best: status.best, hasClosedRing: ring),
                          hasData: !historyEntries.isEmpty || currentMl > 0)
    }

    func setShowStreak(_ visible: Bool) {
        showStreak = visible
        syncToAppGroup()
        #if os(iOS)
        // Le bilan programmé peut citer la série.
        scheduleNotifications()
        #endif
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
    }

    /// Ce que le widget affiche ; `nil` si la série est masquée ou vide.
    var streakSnapshot: StreakSnapshot? {
        guard showStreak, streakStatus.current > 0 || streakStatus.today == .paused else { return nil }
        return StreakSnapshot(current: streakStatus.current,
                              todayRegular: streakStatus.today == .regular,
                              paused: streakStatus.today == .paused)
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

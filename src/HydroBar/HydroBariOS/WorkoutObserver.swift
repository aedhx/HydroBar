//
//  WorkoutObserver.swift
//  HydroBariOS
//
//  Les entraînements de Santé (spec Santé § 3.4, 5.3). Seules les séances
//  terminées aujourd'hui comptent, réduites à leur type et leur durée ;
//  aucune n'est stockée ni synchronisée. Une `HKObserverQuery` avec
//  livraison immédiate en arrière-plan réveille l'app à la fin d'une séance ;
//  une requête ancrée lit alors les nouvelles séances (ancre gardée sur
//  l'appareil). Lues seulement si Sport ou « Après le sport » est actif.
//

import HealthKit
import UserNotifications

@MainActor
final class WorkoutObserver {
    static let shared = WorkoutObserver()

    private let defaults = UserDefaults.standard
    private var observerQuery: HKObserverQuery?

    var isNeeded: Bool {
        defaults.bool(forKey: DeviceOnlyKeys.adaptiveSport) || defaults.bool(forKey: DeviceOnlyKeys.programWorkout)
    }

    // MARK: - Séances du jour

    /// Séances terminées aujourd'hui, de la plus ancienne à la plus récente.
    func todayWorkouts(now: Date = Date()) async -> [GoalBonus.Workout] {
        guard HealthAccess.isAvailable else { return [] }
        let start = Calendar.current.startOfDay(for: now)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: now, options: [.strictEndDate])
        let descriptor = HKSampleQueryDescriptor(predicates: [.workout(predicate)],
                                                 sortDescriptors: [SortDescriptor(\.endDate)])
        guard let workouts = try? await descriptor.result(for: HealthAccess.store) else { return [] }
        return workouts.map(Self.bonusWorkout)
    }

    static func bonusWorkout(_ workout: HKWorkout) -> GoalBonus.Workout {
        let type = workout.workoutActivityType
        return GoalBonus.Workout(id: workout.uuid.uuidString,
                                 kind: type == .walking || type == .hiking ? .walking : .other,
                                 minutes: Int(workout.duration / 60))
    }

    // MARK: - Observation

    /// Au lancement (y compris un lancement en arrière-plan par Santé) et
    /// quand Sport ou « Après le sport » change.
    func updateObservation() {
        guard HealthAccess.isAvailable else { return }
        if isNeeded { start() } else { stop() }
    }

    private func start() {
        guard observerQuery == nil else { return }
        let query = HKObserverQuery(sampleType: HKObjectType.workoutType(), predicate: nil) { @Sendable _, completion, error in
            Task { @MainActor in
                if error == nil { await WorkoutObserver.shared.workoutsDidChange() }
                completion()
            }
        }
        HealthAccess.store.execute(query)
        observerQuery = query
        Task {
            try? await HealthAccess.store.enableBackgroundDelivery(for: HKObjectType.workoutType(), frequency: .immediate)
        }
    }

    private func stop() {
        guard let query = observerQuery else { return }
        HealthAccess.store.stop(query)
        observerQuery = nil
        Task { try? await HealthAccess.store.disableBackgroundDelivery(for: HKObjectType.workoutType()) }
    }

    /// Nouvelles séances depuis l'ancre. Au premier passage, l'historique
    /// existant fixe l'ancre sans rien notifier.
    func workoutsDidChange(now: Date = Date()) async {
        guard HealthAccess.isAvailable else { return }
        let anchor = loadAnchor()
        let today = HKQuery.predicateForSamples(withStart: Calendar.current.startOfDay(for: now), end: nil, options: [])
        let descriptor = HKAnchoredObjectQueryDescriptor(predicates: [.workout(today)], anchor: anchor)
        guard let result = try? await descriptor.result(for: HealthAccess.store) else { return }
        saveAnchor(result.newAnchor)
        if anchor != nil {
            for workout in result.addedSamples { notifyIfEligible(workout, now: now) }
        }
        await GoalBonusCenter.shared.refresh(now: now)
    }

    // MARK: - « Après le sport »

    private func notifyIfEligible(_ workout: HKWorkout, now: Date) {
        let manager = HydrationManager.shared
        let id = workout.uuid.uuidString
        let seen = defaults.stringArray(forKey: DeviceOnlyKeys.workoutSeenIDs) ?? []
        guard !seen.contains(id) else { return }
        defaults.set(WorkoutReminder.remember(id, in: seen), forKey: DeviceOnlyKeys.workoutSeenIDs)
        // Un rappel comme les autres : coupé avec les rappels, en mode
        // silencieux et pendant une pause.
        guard manager.workoutProgramEnabled, manager.remindersActive, !manager.isQuietMode,
              manager.remindersSnoozedUntil == nil,
              Calendar.current.isDate(workout.endDate, inSameDayAs: now),
              let content = WorkoutReminder.content(for: Self.bonusWorkout(workout), now: now,
                                                    window: manager.todayActiveWindow(now),
                                                    bonus: bonusState(now: now),
                                                    format: manager.displayValue(for:))
        else { return }

        let notification = UNMutableNotificationContent()
        notification.title = "HydroBar"
        notification.body = content.body
        notification.sound = .default
        notification.threadIdentifier = HydrationManager.NotificationID.thread
        if let bonus = content.bonus, WorkoutReminder.bonusAmounts.contains(bonus.amountMl) {
            notification.categoryIdentifier = WorkoutReminder.categoryIdentifier(bonusMl: bonus.amountMl)
            notification.userInfo = [WorkoutReminder.bonusKeyInfo: bonus.id, WorkoutReminder.bonusMlInfo: bonus.amountMl]
        } else {
            // Toujours les touches rapides.
            notification.categoryIdentifier = manager.reminderCategory
        }
        let request = UNNotificationRequest(identifier: WorkoutReminder.identifierPrefix + id,
                                            content: notification, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    private func bonusState(now: Date) -> WorkoutReminder.BonusState {
        let manager = HydrationManager.shared
        return WorkoutReminder.BonusState(sportOn: defaults.bool(forKey: DeviceOnlyKeys.adaptiveSport) && !manager.isLogReadOnly,
                                          isMedical: manager.isMedicalProfile, acceptedMl: manager.todayGoalBonusMl,
                                          decisions: manager.goalBonusDecisions(now: now),
                                          isClosed: manager.isGoalBonusClosed(now: now))
    }

    private func loadAnchor() -> HKQueryAnchor? {
        guard let data = defaults.data(forKey: DeviceOnlyKeys.workoutAnchor) else { return nil }
        return try? NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: data)
    }

    private func saveAnchor(_ anchor: HKQueryAnchor) {
        guard let data = try? NSKeyedArchiver.archivedData(withRootObject: anchor, requiringSecureCoding: true) else { return }
        defaults.set(data, forKey: DeviceOnlyKeys.workoutAnchor)
    }
}

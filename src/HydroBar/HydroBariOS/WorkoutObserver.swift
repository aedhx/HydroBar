//
//  WorkoutObserver.swift
//  HydroBariOS
//
//  Les entraînements de Santé (spec Santé § 3.4) : seules les séances
//  terminées aujourd'hui comptent, réduites à leur type et leur durée.
//  Aucune n'est stockée ni synchronisée.
//

import HealthKit

@MainActor
final class WorkoutObserver {
    static let shared = WorkoutObserver()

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
}

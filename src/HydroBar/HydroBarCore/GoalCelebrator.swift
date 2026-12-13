//
//  GoalCelebrator.swift
//  HydroBar
//
//  Décide quand jouer la fête de l'objectif sur iPhone : une seule fois par
//  jour, au franchissement. `burstID` s'incrémente à chaque fête ; la vue
//  l'observe pour lancer la gerbe et le retour haptique.
//

import Foundation
import Combine

final class GoalCelebrator: ObservableObject {
    @Published private(set) var burstID = 0

    private let defaults: UserDefaults
    private let calendar: Calendar

    init(defaults: UserDefaults = .standard, calendar: Calendar = .current) {
        self.defaults = defaults
        self.calendar = calendar
    }

    func totalChanged(from old: Double, to new: Double, goalMl: Double, now: Date) {
        let today = DailyCelebration.dayKey(for: now, calendar: calendar)
        guard DailyCelebration.shouldCelebrate(
            previousTotalMl: old, newTotalMl: new, goalMl: goalMl,
            lastCelebratedDay: defaults.string(forKey: DailyCelebration.storageKey), today: today
        ) else { return }
        defaults.set(today, forKey: DailyCelebration.storageKey)
        burstID += 1
    }
}

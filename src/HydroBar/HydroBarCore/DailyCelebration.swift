//
//  DailyCelebration.swift
//  HydroBar
//
//  La fête de l'objectif sur iPhone (gerbe de gouttelettes, retour haptique)
//  se joue une fois par jour, quand une prise franchit l'objectif. Le jour
//  déjà célébré est mémorisé sous forme de clé « aaaa-mm-jj ».
//

import Foundation

enum DailyCelebration {
    static let storageKey = "lastCelebratedDay"

    static func dayKey(for date: Date, calendar: Calendar) -> String {
        DayKey.string(for: date, calendar: calendar)
    }

    static func shouldCelebrate(previousTotalMl: Double, newTotalMl: Double, goalMl: Double,
                                lastCelebratedDay: String?, today: String) -> Bool {
        lastCelebratedDay != today
            && GoalCelebration.justReached(previousTotalMl: previousTotalMl, newTotalMl: newTotalMl, goalMl: goalMl)
    }
}

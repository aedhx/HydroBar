//
//  WatchFace.swift
//  HydroBarCore
//
//  Ce que la complication montre d'un instantané. Le système compte les
//  rechargements demandés hors de l'écran : seul un changement visible en
//  demande un.
//

import Foundation

struct WatchFace: Equatable {
    private let totalMl: Double
    private let targetMl: Double
    /// Celui de l'entrée de minuit, dessinée d'avance.
    private let nextTargetMl: Double
    private let unit: String
    /// Sans l'heure du calcul, qui change à chaque état.
    private let streak: StreakSnapshot?
    private let ringTheme: String?

    /// Au millilitre près : le total de l'iPhone et celui de la montre
    /// n'additionnent pas les prises dans le même ordre.
    init(_ snapshot: HydrationSnapshot, at date: Date, calendar: Calendar) {
        totalMl = snapshot.currentMl.rounded()
        targetMl = snapshot.targetMl.rounded()
        nextTargetMl = WatchGlance.nextGoalMl(of: snapshot, after: date, calendar: calendar).rounded()
        unit = snapshot.unit
        streak = snapshot.streak.map { StreakSnapshot(current: $0.current, todayRegular: $0.todayRegular, paused: $0.paused) }
        ringTheme = snapshot.ringTheme
    }
}

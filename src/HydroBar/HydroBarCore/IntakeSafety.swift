//
//  IntakeSafety.swift
//  HydroBar
//
//  Le plafond de sécurité (spec § 6). Boire trop vite ou bien au-delà de
//  l'objectif n'est jamais célébré : une note calme rappelle de boire selon
//  sa soif. Les seuils sont des valeurs de départ, à faire valider par un
//  clinicien. Pur.
//

import Foundation

enum SafetyNote: String, Equatable {
    /// Plus d'un litre sur les 60 dernières minutes.
    case fastIntake
    /// Plus de 150 % de l'objectif du jour.
    case wellAboveGoal
}

enum IntakeSafety {
    static let window: TimeInterval = 3_600
    static let fastThresholdMl = 1_000.0
    static let aboveGoalFactor = 1.5

    static func note(todayEvents: [IntakeEvent], totalMl: Double, goalMl: Double, now: Date) -> SafetyNote? {
        // Le volume bu, toutes boissons confondues (pas la part comptée) :
        // c'est la quantité de liquide qui compte ici.
        let recent = todayEvents
            .filter { !$0.isAggregate && $0.date > now.addingTimeInterval(-window) && $0.date <= now }
            .totalVolumeMl
        if recent > fastThresholdMl { return .fastIntake }
        if goalMl > 0 && totalMl > goalMl * aboveGoalFactor { return .wellAboveGoal }
        return nil
    }
}

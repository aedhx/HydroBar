//
//  HapticPatterns.swift
//  HydroBar
//
//  Le catalogue des motifs de l'iPhone (spec Sensations § 5). Valeurs de
//  départ, à affiner lors de la recette sur appareil.
//

import Foundation

enum HapticPatterns {
    // MARK: Versement

    /// En deçà et au-delà, le versement ne change plus.
    static let pourMinMl = 150.0
    static let pourMaxMl = 1_000.0
    /// Cadence des « glou » du versement.
    static let glugInterval = 0.18

    /// 0 pour un petit verre (≤ 150 ml), 1 pour un litre ou plus.
    private static func pourFraction(_ volumeMl: Double) -> Double {
        guard volumeMl.isFinite else { return 0 }
        return min(max((volumeMl - pourMinMl) / (pourMaxMl - pourMinMl), 0), 1)
    }

    /// Durée du versement : 0,4 s à 1,2 s selon le volume.
    static func pourDuration(volumeMl: Double) -> Double {
        0.4 + 0.8 * pourFraction(volumeMl)
    }

    /// L'eau qui coule : un continu doux, des « glou », un tap final.
    static func pour(volumeMl: Double) -> HapticPattern {
        let fraction = pourFraction(volumeMl)
        let duration = pourDuration(volumeMl: volumeMl)
        var events = [HapticEvent.continuous(at: 0, duration: duration, intensity: 0.25 + 0.2 * fraction, sharpness: 0.2)]
        var time = glugInterval / 2
        while time < duration - 0.05 {
            events.append(.transient(at: time, intensity: 0.35 + 0.25 * fraction, sharpness: 0.35))
            time += glugInterval
        }
        events.append(.transient(at: duration, intensity: 0.6, sharpness: 0.5))
        return HapticPattern(name: "pour", events: events)
    }

    /// Force du continu de « Maintenir pour ajouter » : de 0,1 à 0,6 quand
    /// la quantité tenue va de 0 au remplissage complet du bouton.
    static func holdIntensity(holdTotalMl: Double) -> Double {
        guard holdTotalMl.isFinite else { return 0.1 }
        return 0.1 + 0.5 * min(max(holdTotalMl / HoldToAdd.fullFillMl, 0), 1)
    }

    // MARK: Moments forts

    /// Objectif atteint : une montée, puis trois tapes claires.
    static let goalReached = HapticPattern(
        name: "goalReached",
        events: [
            .continuous(at: 0, duration: 0.5, intensity: 0.7, sharpness: 0.4),
            .transient(at: 0.6, intensity: 0.8, sharpness: 0.8),
            .transient(at: 0.75, intensity: 0.9, sharpness: 0.8),
            .transient(at: 0.9, intensity: 1, sharpness: 0.8),
        ],
        intensityCurve: [HapticCurvePoint(time: 0, value: 0), HapticCurvePoint(time: 0.5, value: 1)])

    /// Condition du jour d'un défi remplie : une double tape.
    static let challengeDay = HapticPattern(
        name: "challengeDay",
        events: [.transient(at: 0, intensity: 0.7, sharpness: 0.6),
                 .transient(at: 0.12, intensity: 0.7, sharpness: 0.6)])

    /// « Annuler » : trois taps qui descendent.
    static let undo = HapticPattern(
        name: "undo",
        events: [.transient(at: 0, intensity: 0.6, sharpness: 0.5),
                 .transient(at: 0.07, intensity: 0.45, sharpness: 0.4),
                 .transient(at: 0.14, intensity: 0.3, sharpness: 0.3)])

    /// « Réinitialiser ma journée » : un coup, puis la vidange qui s'éteint.
    static let reset = HapticPattern(
        name: "reset",
        events: [.transient(at: 0, intensity: 0.8, sharpness: 0.4),
                 .continuous(at: 0.05, duration: 0.6, intensity: 0.7, sharpness: 0.15)],
        intensityCurve: [HapticCurvePoint(time: 0.05, value: 1), HapticCurvePoint(time: 0.65, value: 0)])

    // MARK: Le verre

    /// Une gorgée, plus forte quand ça coule vite (`flow` 0…1 et au-delà).
    static func glassGulp(flow: Double) -> HapticPattern {
        let strength = flow.isFinite ? min(max(flow, 0), 1) : 0
        return HapticPattern(name: "glassGulp",
                             events: [.transient(at: 0, intensity: 0.4 + 0.3 * strength, sharpness: 0.3)])
    }

    /// Intervalle entre deux gorgées : 0,45 s à débit faible, 0,18 s au maximum.
    static func gulpInterval(flow: Double) -> Double {
        let strength = flow.isFinite ? min(max(flow, 0), 1) : 0
        return 0.45 - 0.27 * strength
    }

    /// Verre vide : l'objectif atteint en plus court.
    static let glassEmpty = HapticPattern(
        name: "glassEmpty",
        events: [.continuous(at: 0, duration: 0.3, intensity: 0.7, sharpness: 0.4),
                 .transient(at: 0.4, intensity: 0.9, sharpness: 0.8),
                 .transient(at: 0.55, intensity: 1, sharpness: 0.8)],
        intensityCurve: [HapticCurvePoint(time: 0, value: 0), HapticCurvePoint(time: 0.3, value: 1)])

    /// Ouverture du verre par l'appui long sur l'anneau.
    static let ringLongPress = HapticPattern(
        name: "ringLongPress", events: [.transient(at: 0, intensity: 0.6, sharpness: 0.6)])

    // MARK: L'eau dans la main

    /// Un « toc » sourd quand la vague frappe le bord (`strength` 0…1).
    static func waterKnock(strength: Double) -> HapticPattern {
        let value = strength.isFinite ? min(max(strength, 0), 1) : 0
        return HapticPattern(name: "waterKnock",
                             events: [.transient(at: 0, intensity: 0.2 + 0.4 * value, sharpness: 0.25)])
    }

    /// Tous les motifs, avec des paramètres représentatifs (tests).
    static var all: [HapticPattern] {
        [pour(volumeMl: 150), pour(volumeMl: 500), pour(volumeMl: 1_000), goalReached, challengeDay, undo,
         reset, glassGulp(flow: 0), glassGulp(flow: 1), glassEmpty, ringLongPress,
         waterKnock(strength: 0), waterKnock(strength: 1)]
    }
}

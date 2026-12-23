//
//  RingFill.swift
//  HydroBar
//
//  Ce que l'anneau d'eau de l'iPhone dessine pour une progression donnée
//  (total du jour / objectif) : l'arc, sur deux tours au plus comme sur le
//  site, et la hauteur de l'eau dans le trou, plafonnée à plein.
//

import Foundation

enum RingFill {
    /// Fractions des deux tours de l'arc, chacune dans [0, 1].
    static func arcFractions(progress: Double) -> (first: Double, second: Double) {
        let value = sanitized(progress)
        return (min(value, 1), min(max(value - 1, 0), 1))
    }

    /// Hauteur de l'eau dans le trou de l'anneau : 0 vide, 1 plein.
    static func waterLevel(progress: Double) -> Double {
        min(sanitized(progress), 1)
    }

    private static func sanitized(_ progress: Double) -> Double {
        progress.isFinite ? max(progress, 0) : 0
    }
}

// MARK: - Complication de la montre

/// Ce que montre la complication (spec Apple Watch § 5) : quel état, jusqu'à
/// quand, et ses textes. Dans ce fichier faute de mieux : son extension ne
/// compile de Core que quelques fichiers, et `AppGroupStore.swift` est plein.
enum WatchGlance {
    /// Identifiant de WidgetKit : la complication se déclare avec, l'app la recharge avec.
    static let kind = "HydroBarWatchWidget"

    /// Avant le premier déverrouillage de la montre, l'état ne se lit pas, et
    /// rien ne prévient quand il redevient lisible.
    private static let retryDelay: TimeInterval = 15 * 60

    struct Moment {
        let date: Date
        /// `nil` : aucun état lisible, une goutte sans chiffre.
        let snapshot: HydrationSnapshot?
    }

    struct Plan {
        let moments: [Moment]
        let nextReading: Date
    }

    /// Maintenant, puis minuit, comme les widgets : `asOf` remet le jour à zéro.
    static func plan(for snapshot: HydrationSnapshot?, now: Date, calendar: Calendar) -> Plan {
        guard let snapshot else {
            return Plan(moments: [Moment(date: now, snapshot: nil)], nextReading: now.addingTimeInterval(retryDelay))
        }
        let midnight = midnight(after: now, calendar: calendar)
        return Plan(moments: [now, midnight].map { Moment(date: $0, snapshot: snapshot.asOf($0, calendar: calendar)) },
                    nextReading: midnight)
    }

    /// Quand la pile intelligente peut la remonter : tant que l'objectif du
    /// jour n'est pas atteint. `nil` : rien à signaler.
    static func relevance(of snapshot: HydrationSnapshot?, now: Date, calendar: Calendar) -> DateInterval? {
        guard let today = snapshot?.asOf(now, calendar: calendar), !GoalReach.isReached(ratio: today.rawProgress) else { return nil }
        return DateInterval(start: now, end: midnight(after: now, calendar: calendar))
    }

    private static func midnight(after now: Date, calendar: Calendar) -> Date {
        calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now.addingTimeInterval(86_400)
    }

    // MARK: - Textes

    /// « 120 / 200 cl » : l'unité une seule fois, faute de place.
    static func total(_ snapshot: HydrationSnapshot, locale: Locale = .current) -> String {
        let unit = snapshot.displayUnit
        return "\(unit.formattedNumber(ml: snapshot.currentMl, locale: locale)) / \(unit.format(ml: snapshot.targetMl, locale: locale))"
    }

    /// « 1,5 litre », pour VoiceOver : le nombre de l'écran, l'unité en toutes lettres.
    static func spoken(ml: Double, unit: AppUnit, locale: Locale = .current) -> String {
        let value = unit.fromMl(ml)
        let number = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(unit.fractionDigits(for: value)))
        return Measurement(value: value, unit: unit.volume)
            .formatted(.measurement(width: .wide, usage: .asProvided, numberFormatStyle: number).locale(locale))
    }
}

private extension AppUnit {
    var volume: UnitVolume {
        switch self {
        case .ml:    return .milliliters
        case .cl:    return .centiliters
        case .liter: return .liters
        case .oz:    return .fluidOunces
        case .ozUK:  return .imperialFluidOunces
        }
    }
}

extension HydrationSnapshot {
    /// Unité inconnue : centilitres, comme les widgets.
    var displayUnit: AppUnit { AppUnit(rawValue: unit) ?? .cl }
}

extension AppGroupStore {
    /// L'instantané enregistré. `nil` : jamais écrit, ou illisible ; `read()`
    /// rend alors les chiffres d'exemple.
    static func written(in defaults: UserDefaults = defaults) -> HydrationSnapshot? {
        defaults.data(forKey: Key.snapshot).flatMap { try? JSONDecoder().decode(HydrationSnapshot.self, from: $0) }
    }
}

//
//  WatchGlance.swift
//  HydroBarCore
//
//  Ce que montre la complication de la montre (spec Apple Watch § 5) : quel
//  état, jusqu'à quand, et ses textes. Pur. Compilé aussi par l'extension de
//  la montre, qui ne prend de Core que quelques fichiers.
//

import Foundation

enum WatchGlance {
    /// Identifiant de WidgetKit : la complication se déclare avec, l'app la recharge avec.
    static let kind = "HydroBarWatchWidget"

    struct Moment {
        let date: Date
        /// `nil` : aucun état lisible, une goutte sans chiffre.
        let snapshot: HydrationSnapshot?
    }

    struct Plan {
        let moments: [Moment]
        let nextReading: Date
    }

    /// Ce que l'app de la montre a laissé dans l'App Group.
    enum Reading {
        case state(HydrationSnapshot)
        /// Écrit, mais illisible : montre pas encore déverrouillée depuis son démarrage.
        case unreadable
        /// L'iPhone n'a encore rien envoyé.
        case nothing

        var snapshot: HydrationSnapshot? {
            guard case .state(let snapshot) = self else { return nil }
            return snapshot
        }
    }

    /// Maintenant, puis minuit, comme les widgets : `asOf` change de jour.
    /// Sans état, une goutte, relue plus tard : souvent quand le déverrouillage
    /// la rendra lisible, ce dont rien ne prévient ; rarement quand il n'y a
    /// rien, l'app recharge alors elle-même la complication.
    static func plan(for reading: Reading, now: Date, calendar: Calendar) -> Plan {
        switch reading {
        case .state(let snapshot):
            let midnight = midnight(after: now, calendar: calendar)
            return Plan(moments: [now, midnight].map { Moment(date: $0, snapshot: snapshot.asOf($0, calendar: calendar)) },
                        nextReading: midnight)
        case .unreadable:
            return Plan(moments: [Moment(date: now, snapshot: nil)], nextReading: now.addingTimeInterval(15 * 60))
        case .nothing:
            return Plan(moments: [Moment(date: now, snapshot: nil)], nextReading: now.addingTimeInterval(60 * 60))
        }
    }

    /// Quand la pile intelligente peut la remonter : aujourd'hui tant que
    /// l'objectif n'est pas atteint, et demain, que l'app ait tourné ou non.
    static func relevance(of snapshot: HydrationSnapshot?, now: Date, calendar: Calendar) -> [DateInterval] {
        guard let today = snapshot?.asOf(now, calendar: calendar) else { return [] }
        let midnight = midnight(after: now, calendar: calendar)
        let tomorrow = DateInterval(start: midnight, end: self.midnight(after: midnight, calendar: calendar))
        return GoalReach.isReached(ratio: today.rawProgress) ? [tomorrow] : [DateInterval(start: now, end: midnight), tomorrow]
    }

    /// L'objectif que montrera l'entrée de minuit.
    static func nextGoalMl(of snapshot: HydrationSnapshot, after date: Date, calendar: Calendar) -> Double {
        snapshot.asOf(midnight(after: date, calendar: calendar), calendar: calendar).targetMl
    }

    private static func midnight(after date: Date, calendar: Calendar) -> Date {
        calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date)) ?? date.addingTimeInterval(86_400)
    }

    // MARK: - Textes

    /// « 120 / 200 cl » : l'unité une seule fois, faute de place.
    static func total(_ snapshot: HydrationSnapshot, locale: Locale = .current) -> String {
        let unit = snapshot.displayUnit
        return "\(unit.formattedNumber(ml: snapshot.currentMl, locale: locale)) / \(unit.format(ml: snapshot.targetMl, locale: locale))"
    }

    /// Le texte courbe du coin, du plus complet au plus court : « 145 cl », le
    /// nombre seul, le pourcentage. La montre montre le premier qui tient :
    /// coupé, un nombre se lirait comme un autre.
    static func corner(_ snapshot: HydrationSnapshot, locale: Locale = .current) -> [String] {
        let unit = snapshot.displayUnit
        return [unit.format(ml: snapshot.currentMl, locale: locale), unit.formattedNumber(ml: snapshot.currentMl, locale: locale),
                "\(ProgressPercent.whole(snapshot.rawProgress))%"]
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
    /// `read()` rend les chiffres d'exemple quand rien ne se lit ; ici, on le dit.
    /// - Parameter file: où le système range ces réglages.
    static func reading(in defaults: UserDefaults = defaults, file: URL? = settingsFile) -> WatchGlance.Reading {
        guard let data = defaults.data(forKey: Key.snapshot) else {
            return file.map { FileManager.default.fileExists(atPath: $0.path) } == true ? .unreadable : .nothing
        }
        return (try? JSONDecoder().decode(HydrationSnapshot.self, from: data)).map { .state($0) } ?? .unreadable
    }

    private static var settingsFile: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: suiteName)?
            .appendingPathComponent("Library/Preferences/\(suiteName).plist")
    }
}

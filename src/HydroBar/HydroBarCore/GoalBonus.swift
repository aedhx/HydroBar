//
//  GoalBonus.swift
//  HydroBar
//
//  Objectif adaptatif (spec Santé § 4.1) : ce que le sport et la chaleur du
//  jour proposent d'ajouter à l'objectif. Pur : les séances et la
//  température arrivent de l'iPhone (HealthKit, WeatherKit), jamais d'ici.
//  Rien ne s'applique sans geste : ce calcul ne fait que proposer.
//

import Foundation

enum GoalBonus {
    /// Une séance terminée aujourd'hui, réduite à ce dont le calcul a besoin.
    struct Workout: Equatable {
        enum Kind: Equatable, Hashable {
            /// Marche et randonnée : seuil et débit plus bas.
            case walking
            case other
        }

        let id: String
        let kind: Kind
        let minutes: Int
    }

    struct Settings: Equatable {
        var sport: Bool
        var heat: Bool
        /// Avis médical, ou coupé depuis un autre appareil
        /// (`UsageReasonGate.suggestionsAreOff`) : ni calcul ni proposition.
        var suggestionsOff: Bool
    }

    enum Source: Equatable, Hashable {
        case workout(id: String, kind: Workout.Kind, minutes: Int)
        case heat(celsius: Int)

        /// Clé stable dans la journée : une séance, ou la chaleur, ne donne
        /// qu'un item, accepté ou écarté une seule fois.
        var key: String {
            switch self {
            case .workout(let id, _, _): "workout:\(id)"
            case .heat: "heat"
            }
        }
    }

    struct Item: Equatable, Identifiable {
        let source: Source
        let amountMl: Double
        var id: String { source.key }
    }

    /// Plafond du jour, toutes sources confondues, acceptées et proposées.
    static let capMl: Double = 1_000
    static let stepMl: Double = 50
    static let walkingMinimumMinutes = 45
    static let walkingMlPerHour: Double = 250
    static let sportMinimumMinutes = 20
    static let sportMlPerHour: Double = 500
    static let warmCelsius = 28
    static let hotCelsius = 32
    static let warmBonusMl: Double = 250
    static let hotBonusMl: Double = 500
    /// Pas de proposition dans les deux dernières heures actives : on ne
    /// pousse jamais à rattraper le soir.
    static let quietEnd: TimeInterval = 2 * 3_600

    // MARK: - Calcul

    /// Items du jour, chaleur d'abord (connue dès le matin), puis les
    /// séances dans l'ordre reçu (de la plus ancienne à la plus récente).
    static func compute(workouts: [Workout], temperatureMaxC: Double?, settings: Settings) -> [Item] {
        guard !settings.suggestionsOff else { return [] }
        var items: [Item] = []
        if settings.heat, let temperatureMaxC, let item = heatItem(celsius: temperatureMaxC) {
            items.append(item)
        }
        if settings.sport {
            var seen: Set<String> = []
            for workout in workouts where seen.insert(workout.id).inserted {
                guard let amount = amountMl(for: workout) else { continue }
                items.append(Item(source: .workout(id: workout.id, kind: workout.kind, minutes: workout.minutes),
                                  amountMl: amount))
            }
        }
        return items
    }

    /// Montant d'une séance, arrondi aux 50 ml les plus proches ; `nil` sous
    /// le seuil.
    static func amountMl(for workout: Workout) -> Double? {
        let walking = workout.kind == .walking
        guard workout.minutes >= (walking ? walkingMinimumMinutes : sportMinimumMinutes) else { return nil }
        let raw = Double(workout.minutes) / 60 * (walking ? walkingMlPerHour : sportMlPerHour)
        let rounded = (raw / stepMl).rounded() * stepMl
        return rounded > 0 ? min(rounded, capMl) : nil
    }

    /// La maximale prévue, arrondie au degré comme à l'affichage.
    private static func heatItem(celsius: Double) -> Item? {
        guard celsius.isFinite else { return nil }
        let degrees = Int(celsius.rounded())
        let amount: Double
        if degrees >= hotCelsius {
            amount = hotBonusMl
        } else if degrees >= warmCelsius {
            amount = warmBonusMl
        } else {
            return nil
        }
        return Item(source: .heat(celsius: degrees), amountMl: amount)
    }

    // MARK: - Proposition

    /// Items encore à proposer : ni acceptés ni écartés, réduits pour que
    /// le bonus accepté plus les propositions ne dépassent pas le plafond.
    /// `isClosed` : « Retirer » a fermé les propositions du jour.
    static func proposals(from items: [Item], acceptedMl: Double, decisions: GoalBonusDecisions,
                          isClosed: Bool = false) -> [Item] {
        guard !isClosed else { return [] }
        var room = max(capMl - acceptedMl, 0)
        var result: [Item] = []
        for item in items where !decisions.keys.contains(item.id) {
            let amount = min(item.amountMl, room)
            guard amount > 0 else { continue }
            result.append(Item(source: item.source, amountMl: amount))
            room -= amount
        }
        return result
    }

    /// Une proposition (plaque ou notification) n'a lieu qu'entre le début
    /// des heures actives et deux heures avant leur fin.
    static func isProposalTime(now: Date, window: ActiveWindow) -> Bool {
        now >= window.start && now < window.end.addingTimeInterval(-quietEnd)
    }

    // MARK: - Textes

    /// « 45 min », « 1 h 15 min » selon la langue.
    static func durationText(minutes: Int) -> String {
        Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }

    /// « 31 °C » en français, « 31°C » en anglais (ou en °F selon la région).
    static func temperatureText(celsius: Double) -> String {
        Measurement(value: celsius, unit: UnitTemperature.celsius)
            .formatted(.measurement(width: .abbreviated, usage: .weather,
                                    numberFormatStyle: .number.precision(.fractionLength(0))))
    }

    /// Titre de la plaque : « Séance de 45 min » ou « Jusqu'à 31 °C ».
    static func title(for item: Item) -> String {
        switch item.source {
        case .workout(_, _, let minutes):
            return String(format: String(localized: "%@ workout",
                                         comment: "Goal bonus plate title; %@ is a duration (45 min)"),
                          durationText(minutes: minutes))
        case .heat(let celsius):
            return String(format: String(localized: "Up to %@",
                                         comment: "Goal bonus plate title; %@ is the day's highest temperature"),
                          temperatureText(celsius: Double(celsius)))
        }
    }

    /// « Ajouter 40 cl à l'objectif d'aujourd'hui ? »
    static func question(for item: Item, format: (Double) -> String) -> String {
        String(format: String(localized: "Add %@ to your goal today?",
                              comment: "Goal bonus plate question; %@ is an amount"),
               format(item.amountMl))
    }

    /// « Ajouter 40 cl » : le bouton de la plaque.
    static func actionTitle(for item: Item, format: (Double) -> String) -> String {
        String(format: String(localized: "Add %@", comment: "Context menu item; %@ is an amount"),
               format(item.amountMl))
    }
}

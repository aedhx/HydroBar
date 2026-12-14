//
//  DrinkBreakdown.swift
//  HydroBar
//
//  Répartition des boissons pour la carte « Boissons » des statistiques
//  (spec § 3.5), et journal de démonstration de `-HBDrinks demo`. Pur.
//

import Foundation

enum DrinkBreakdown {
    struct Slice: Equatable, Identifiable {
        let drinkID: String
        /// Part comptée de cette boisson sur la période.
        let hydratedMl: Double
        /// Fraction du total de la période, de 0 à 1.
        let share: Double

        var id: String { drinkID }
    }

    static let windowDays = 30

    /// Part comptée par boisson sur les `days` derniers jours, aujourd'hui
    /// compris, de la plus grande à la plus petite. Vide si aucune boisson
    /// autre que l'eau n'a été bue : la carte ne s'affiche pas.
    static func slices(events: [IntakeEvent], days: Int = windowDays, now: Date, calendar: Calendar) -> [Slice] {
        guard let start = calendar.date(byAdding: .day, value: -(days - 1), to: calendar.startOfDay(for: now))
        else { return [] }
        return slices(of: events.filter { $0.date >= start && $0.date <= now })
    }

    /// Répartition de prises déjà choisies (période et filtres du tableau de
    /// bord). Vide si seule l'eau apparaît.
    static func slices(of window: [IntakeEvent]) -> [Slice] {
        guard window.contains(where: { $0.drinkID != nil }) else { return [] }
        let byDrink = Dictionary(grouping: window) { $0.drinkID ?? DrinkCatalog.waterID }.mapValues(\.totalHydratedMl)
        let total = byDrink.values.reduce(0, +)
        guard total > 0 else { return [] }
        return byDrink
            .map { Slice(drinkID: $0.key, hydratedMl: $0.value, share: $0.value / total) }
            .sorted { ($0.hydratedMl, $1.drinkID) > ($1.hydratedMl, $0.drinkID) }
    }
}

enum DrinkDemo {
    /// Une boisson perso de démonstration, d'identifiant fixe.
    static let kombucha = DrinkKind(id: "6D1F0C2E-0000-4000-8000-000000000001", name: "Kombucha",
                                    symbol: "leaf.fill", tint: DrinkPalette.violet, factor: 0.9,
                                    archived: false, modifiedAt: Date(timeIntervalSince1970: 0))

    /// Quatorze jours de prises variées, jamais dans le futur, objectif 2 L.
    /// Aujourd'hui, les prises se répartissent entre minuit et maintenant :
    /// une capture prise tôt le matin montre quand même un journal du jour.
    static func log(now: Date, calendar: Calendar) -> IntakeLog {
        let drinks: [String: DrinkKind] = Dictionary(uniqueKeysWithValues:
            DrinkCatalog.builtIns.map { ($0.id, $0) } + [(kombucha.id, kombucha)])
        let plan: [(hour: Int, ml: Double, drinkID: String)] = [
            (8, 250, "coffee"), (10, 500, "water"), (12, 330, "sparkling"), (15, 250, "tea"),
            (17, 330, "juice"), (19, 300, kombucha.id), (21, 250, "water"),
        ]
        var log = IntakeLog(customDrinks: [kombucha])
        let today = calendar.startOfDay(for: now)
        for back in 0..<14 {
            guard let day = calendar.date(byAdding: .day, value: -back, to: today) else { continue }
            for (index, item) in plan.enumerated() where (back + index) % 5 != 0 {
                let elapsed = now.timeIntervalSince(today) * Double(index + 1) / Double(plan.count + 1)
                guard let date = back == 0 ? today.addingTimeInterval(elapsed)
                                           : calendar.date(byAdding: .hour, value: item.hour, to: day),
                      date <= now, let drink = drinks[item.drinkID]
                else { continue }
                log.add(HydrationStore.makeEvent(amountMl: item.ml, date: date, drink: drink))
            }
            log.setGoal(2000, on: day, calendar: calendar, setAt: DayGoal.unknownDate)
        }
        return log
    }

    /// Un an de prises (`-HBDrinks year`), pour les captures des longues
    /// périodes : 4 à 8 prises par jour, boissons variées, un jour sur onze
    /// sans prise, objectif 2 L (1,8 L il y a plus de quatre mois).
    static func yearLog(now: Date, calendar: Calendar) -> IntakeLog {
        let drinks: [String: DrinkKind] = Dictionary(uniqueKeysWithValues:
            DrinkCatalog.builtIns.map { ($0.id, $0) } + [(kombucha.id, kombucha)])
        let rotation = ["water", "coffee", "water", "tea", "sparkling", "water", "juice", kombucha.id]
        let amounts: [Double] = [250, 330, 500]
        var log = IntakeLog(customDrinks: [kombucha])
        let today = calendar.startOfDay(for: now)
        for back in 0..<365 {
            guard let day = calendar.date(byAdding: .day, value: -back, to: today) else { continue }
            log.setGoal(back > 120 ? 1800 : 2000, on: day, calendar: calendar, setAt: DayGoal.unknownDate)
            guard back % 11 != 5 else { continue }
            let count = 4 + (back * 7 + back / 30) % 5
            for slot in 0..<count {
                guard let date = calendar.date(byAdding: .hour, value: 7 + slot * 2, to: day), date <= now,
                      let drink = drinks[rotation[(back + slot) % rotation.count]]
                else { continue }
                log.add(HydrationStore.makeEvent(amountMl: amounts[(back * 3 + slot) % amounts.count],
                                                 date: date, drink: drink))
            }
        }
        return log
    }
}

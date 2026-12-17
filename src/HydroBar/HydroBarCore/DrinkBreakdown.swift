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

// MARK: - Pourcentages et carte de partage « Ce mois-ci »

extension DrinkBreakdown {
    /// Une part de la ligne des boissons : une boisson, ou « autres » (`nil`).
    struct SharePart: Equatable {
        let drinkID: String?
        /// Pourcentage arrondi ; les parts d'une ligne somment à 100. 0 : une
        /// trace, affichée « < 1 % ».
        let percent: Int
    }

    static let shareLimit = 3

    /// Les pourcentages entiers des parts, arrondis au plus fort reste : ils
    /// somment toujours à 100 (à égalité, le reste va dans l'ordre). La
    /// carte « Boissons » et la ligne de partage lisent ce même calcul.
    static func percents(of slices: [Slice]) -> [Int] {
        let exact = slices.map { $0.share * 100 }
        var percents = exact.map { Int($0.rounded(.down)) }
        let missing = 100 - percents.reduce(0, +)
        let byRemainder = exact.indices.sorted { lhs, rhs in
            let (left, right) = (exact[lhs] - Double(percents[lhs]), exact[rhs] - Double(percents[rhs]))
            return left == right ? lhs < rhs : left > right
        }
        for index in byRemainder.prefix(max(missing, 0)) { percents[index] += 1 }
        return percents
    }

    /// « 15 % », ou « < 1 % » pour une boisson bue mais arrondie à 0.
    static func percentText(_ percent: Int) -> String {
        // Le style entier : 15 se lit « 15 % », sans décimale parasite.
        guard percent == 0 else { return percent.formatted(.percent) }
        return String(format: String(localized: "Less than %@",
                                     comment: "A drink share rounded to 0, shown as less than 1% (format <1%)"),
                      1.formatted(.percent))
    }

    /// Les prises du mois de `month`, réparties comme la carte « Boissons ».
    /// `events` triées par date (comme le journal) : le mois se borne par
    /// recherche dichotomique, sans parcourir tout l'historique.
    static func slices(month: Date, events: [IntakeEvent], calendar: Calendar) -> [Slice] {
        guard let interval = calendar.dateInterval(of: .month, for: month) else { return [] }
        let first = Dashboard.firstIndex(in: events, notBefore: interval.start)
        let end = Dashboard.firstIndex(in: events, notBefore: interval.end)
        return first < end ? slices(of: Array(events[first..<end])) : []
    }

    /// « Eau 80 % · Café 15 % · Thé 5 % » : les `limit` premières boissons,
    /// puis « autres » s'il en reste. Mêmes pourcentages que la carte
    /// « Boissons » (`percents(of:)`), « autres » en faisant la somme : la
    /// ligne fait toujours 100. Vide sans autre boisson que l'eau (même règle
    /// que la carte).
    static func shareParts(_ slices: [Slice], limit: Int = shareLimit) -> [SharePart] {
        guard slices.contains(where: { $0.drinkID != DrinkCatalog.waterID }) else { return [] }
        let percents = percents(of: slices)
        var parts = zip(slices.prefix(limit), percents).map { SharePart(drinkID: $0.0.drinkID, percent: $0.1) }
        if slices.count > limit {
            parts.append(SharePart(drinkID: nil, percent: percents.dropFirst(limit).reduce(0, +)))
        }
        return parts
    }
}

enum DrinkDemo {
    /// Une boisson perso de démonstration, d'identifiant fixe. Caféinée (thé
    /// fermenté) : Réglages › Boissons montre un trait sur une perso, et
    /// l'aller-retour `CKRecord` des tests couvre le champ `traits`.
    static let kombucha = DrinkKind(id: "6D1F0C2E-0000-4000-8000-000000000001", name: "Kombucha",
                                    symbol: "leaf.fill", tint: DrinkPalette.violet, factor: 0.9,
                                    archived: false, modifiedAt: Date(timeIntervalSince1970: 0),
                                    traits: .caffeinated)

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

    /// Objectif et touches des captures : 2 L et 200/500/750 ml, ou 64 oz et
    /// 8/16/24 oz (valeurs rondes dans l'unité, comme le Mac).
    static func shotsGoalMl(unit: AppUnit) -> Double {
        unit == .oz || unit == .ozUK ? 64 * unit.millilitersPerUnit : 2000
    }

    static func shotsPresets(unit: AppUnit) -> [QuickPreset] {
        let volumes: [Double] = unit == .oz || unit == .ozUK
            ? [8, 16, 24].map { $0 * unit.millilitersPerUnit } : [200, 500, 750]
        return volumes.map(QuickPreset.water)
    }

    /// `-HBDrinks shots` : journal des captures App Store. Les deux semaines
    /// de `log`, mais aujourd'hui compte 5 à 7 prises « rondes » dans l'unité
    /// (200 ml ou 10 oz de café, etc.), toutes avant `now` (la dernière, 25 min
    /// avant), et un total un peu en avance sur l'allure de 8 h à 22 h : jamais
    /// de « de retard » ni d'heure dans le futur.
    static func shotsLog(now: Date, calendar: Calendar, unit: AppUnit) -> IntakeLog {
        let inOz = unit == .oz || unit == .ozUK
        let oz = unit.millilitersPerUnit
        // (boisson, quantité bue) : 250/500 ml ou 8/10/16 oz, dans l'ordre du jour.
        let plan: [(id: String, ml: Double)] = inOz
            ? [("coffee", 10 * oz), ("water", 16 * oz), ("tea", 10 * oz), ("soup", 10 * oz),
               ("water", 8 * oz), ("juice", 10 * oz), ("water", 4 * oz)]
            : [("coffee", 250), ("water", 500), ("tea", 300), ("soup", 300), ("water", 250), ("juice", 250), ("water", 250)]
        let goal = shotsGoalMl(unit: unit)
        let drinks = Dictionary(uniqueKeysWithValues: DrinkCatalog.builtIns.map { ($0.id, $0) })
        let base = Self.log(now: now, calendar: calendar)
        let today = calendar.startOfDay(for: now)
        // Aujourd'hui : on repart de zéro, puis on prend les premières prises
        // jusqu'à passer l'allure attendue de 8 points (au moins 5, au plus 7).
        var log = IntakeLog(events: base.events.filter { $0.date < today }, dailyGoals: base.dailyGoals,
                            customDrinks: base.customDrinks)
        let expected = HydrationPace.expectedFraction(at: now, startHour: HydrationPace.defaultStartHour,
                                                      endHour: HydrationPace.defaultEndHour, calendar: calendar) ?? 0
        let wanted = min(0.95, max(0.6, expected + 0.08)) * goal
        var count = 0, total = 0.0
        for item in plan {
            count += 1
            total += item.ml * (drinks[item.id]?.factor ?? 1)
            if count >= 5, total >= wanted { break }
        }
        let first = max(today.addingTimeInterval(7.5 * 3600), today.addingTimeInterval(60))
        let span = max(now.addingTimeInterval(-25 * 60).timeIntervalSince(first), 60)
        for (index, item) in plan.prefix(count).enumerated() {
            guard let drink = drinks[item.id] else { continue }
            let date = first.addingTimeInterval(span * Double(index) / Double(max(count - 1, 1)))
            log.add(HydrationStore.makeEvent(amountMl: item.ml, date: min(date, now), drink: drink))
        }
        log.setGoal(goal, on: today, calendar: calendar, setAt: DayGoal.unknownDate)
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

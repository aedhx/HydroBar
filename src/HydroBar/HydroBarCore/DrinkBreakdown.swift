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

    /// `-HBDrinks shots` : journal des captures App Store. L'année de `yearLog`,
    /// pour que la série, le record, les jalons, le tableau de bord et les
    /// widgets racontent la même histoire d'une image à l'autre, mais
    /// aujourd'hui compte toujours le même total, 75 % de l'objectif (150 cl /
    /// 1 500 ml, ou 48 oz sur 64 oz), en prises « rondes » dans l'unité.
    /// `anchor` (`-HBDrinksAt HH:mm`, sinon `now`) est l'heure affichée par la
    /// barre d'état : la dernière prise est 25 min avant, la première à 7 h 30
    /// au plus tôt, les autres réparties entre les deux ; rien n'est dans le
    /// futur, et les heures ne dépendent pas de la langue.
    static func shotsLog(now: Date, anchor: Date, calendar: Calendar, unit: AppUnit) -> IntakeLog {
        let inOz = unit == .oz || unit == .ozUK
        let oz = unit.millilitersPerUnit
        // (boisson, quantité bue), dans l'ordre du jour. Part comptée : café 0,8,
        // thé et soupe 0,9, jus 0,8, eau 1 : 1 500 ml ou 48 oz au total.
        let plan: [(id: String, ml: Double)] = inOz
            ? [("coffee", 10 * oz), ("water", 14 * oz), ("tea", 10 * oz), ("soup", 10 * oz), ("juice", 10 * oz)]
            : [("coffee", 250), ("water", 500), ("tea", 300), ("soup", 200), ("juice", 250), ("water", 150)]
        let goal = shotsGoalMl(unit: unit)
        let drinks = Dictionary(uniqueKeysWithValues: DrinkCatalog.builtIns.map { ($0.id, $0) })
        let base = yearLog(now: now, calendar: calendar, goalMl: goal)
        let today = calendar.startOfDay(for: now)
        var log = IntakeLog(events: base.events.filter { $0.date < today }, dailyGoals: base.dailyGoals,
                            customDrinks: base.customDrinks)
        let first = max(today.addingTimeInterval(7.5 * 3600), today.addingTimeInterval(60))
        let span = max(anchor.addingTimeInterval(-25 * 60).timeIntervalSince(first), 60)
        for (index, item) in plan.enumerated() {
            guard let drink = drinks[item.id] else { continue }
            let date = first.addingTimeInterval(span * Double(index) / Double(plan.count - 1))
            log.add(HydrationStore.makeEvent(amountMl: item.ml, date: min(date, now), drink: drink))
        }
        return log
    }

    /// « Maintenant » tel que l'app l'affiche : avec `-HBDrinks shots` et une
    /// ancre valide (`-HBDrinksAt HH:mm`), l'ancre, jamais après maintenant,
    /// comme le journal ; sinon maintenant. Le repère de l'anneau, « Dans les
    /// temps » et l'heure du formulaire de boisson oubliée suivent ainsi
    /// l'heure de la barre d'état, et non l'heure réelle de la prise de vue.
    static func displayedNow(mode: String?, anchorArgument: String?, now: Date, calendar: Calendar) -> Date {
        guard mode == "shots", let anchor = anchor(arguments: anchorArgument, now: now, calendar: calendar)
        else { return now }
        return min(anchor, now)
    }

    /// `-HBDrinksAt HH:mm` : l'heure d'aujourd'hui, ou `nil`.
    static func anchor(arguments: String?, now: Date, calendar: Calendar) -> Date? {
        guard let parts = arguments?.split(separator: ":").compactMap({ Int($0) }), parts.count == 2
        else { return nil }
        return calendar.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: now)
    }

    /// Les six jours avant aujourd'hui, en part de l'objectif, du plus ancien au
    /// plus récent. Les images dessinées de la fiche montrent les mêmes chiffres :
    /// src/marketing/demo.json, que `DrinkShotsSeedTests` compare à ce journal.
    static let shotsWeek: [Double] = [1.05, 0.9, 1.1, 0.7, 1.02, 1.15]

    /// Les absences, en jours avant aujourd'hui : trois jours vides de suite au
    /// moins, deux jours de grâce ne suffisent pas. Aucune depuis 31 jours : le
    /// mois en cours est entier quel que soit le jour des captures. La série en
    /// cours compte donc 31 jours, le record 47.
    private static let absences: [ClosedRange<Int>] = [
        31...33, 81...83, 108...110, 150...153, 195...197, 240...246, 284...286, 330...333,
    ]

    /// La part de l'objectif bue ce jour-là : `nil` un jour d'absence, sinon
    /// toujours plus de la moitié (un jour régulier).
    private static func share(back: Int) -> Double? {
        guard !absences.contains(where: { $0.contains(back) }) else { return nil }
        if (1...shotsWeek.count).contains(back) { return shotsWeek[shotsWeek.count - back] }
        let cycle = [1.05, 0.82, 1.12, 0.7, 1.02, 0.9, 1.2, 0.66, 1.04, 0.95, 1.1]
        // Les 30 derniers jours, entiers, face aux 30 précédents, qui portent une absence :
        // « + 8 % vs période précédente ».
        let month = [0.06, 0.07, -0.05, 0.03, -0.02]
        return cycle[(back * 7 + back / 30) % cycle.count] + month[back / 30 % month.count]
    }

    /// Un an de prises (`-HBDrinks year`), pour les captures des longues
    /// périodes : boissons variées, quelques absences, et le même objectif
    /// toute l'année. L'eau complète chaque jour jusqu'à sa part (`share`).
    static func yearLog(now: Date, calendar: Calendar, goalMl: Double = 2000) -> IntakeLog {
        let drinks: [String: DrinkKind] = Dictionary(uniqueKeysWithValues:
            DrinkCatalog.builtIns.map { ($0.id, $0) } + [(kombucha.id, kombucha)])
        let extras: [(id: String, ml: Double)] = [
            ("tea", 250), ("sparkling", 330), ("juice", 250), (kombucha.id, 300), ("soup", 250),
        ]
        var log = IntakeLog(customDrinks: [kombucha])
        let today = calendar.startOfDay(for: now)
        for back in 0..<365 {
            guard let day = calendar.date(byAdding: .day, value: -back, to: today) else { continue }
            log.setGoal(goalMl, on: day, calendar: calendar, setAt: DayGoal.unknownDate)
            guard let share = share(back: back) else { continue }
            var rest = share * goalMl
            func drink(_ id: String, _ ml: Double, at hour: Int) {
                guard let kind = drinks[id] else { return }
                rest -= ml * kind.factor
                guard let date = calendar.date(byAdding: .hour, value: hour, to: day), date <= now else { return }
                log.add(HydrationStore.makeEvent(amountMl: ml, date: date, drink: kind))
            }
            drink("coffee", 250, at: 8)
            let extra = extras[back % extras.count]
            drink(extra.id, extra.ml, at: 15 + back % 3)
            let glasses = max(2, Int((rest / 400).rounded(.up)))
            let glass = rest / Double(glasses)
            // De 10 h à 21 h, à écarts réguliers : ni verre passé minuit, ni « plus long creux »
            // au tableau de bord.
            for slot in 0..<glasses {
                drink(DrinkCatalog.waterID, glass, at: 10 + slot * 10 / (glasses - 1) + (back + slot) % 2)
            }
        }
        return log
    }
}

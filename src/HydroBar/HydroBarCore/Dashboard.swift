//
//  Dashboard.swift
//  HydroBar
//
//  Le calcul du tableau de bord (sous-projet 3, spec § 3.2 et § 3.3), le même
//  sur iPhone et sur Mac. Les prises sont parcourues une seule fois, rangées
//  par jour, et tout le reste en découle. Toutes les sommes sont en part
//  comptée. Pur : le journal, la requête, l'heure et le calendrier sont des
//  paramètres.
//

import Foundation

/// Un jour de la période.
struct DashboardDay: Equatable, Identifiable {
    /// Début de la journée.
    let date: Date
    /// Part comptée des prises retenues par le filtre de boissons.
    let hydratedMl: Double
    /// Volume bu de ces mêmes prises.
    let volumeMl: Double
    /// Objectif de l'époque (`IntakeLog.goal(on:)`), sinon l'objectif par défaut.
    let goalMl: Double
    let intakeCount: Int
    /// Retenu par le filtre de jours. Un jour exclu reste dans `allDays` :
    /// le calendrier l'estompe au lieu de le retirer.
    let isIncluded: Bool

    var reachedGoal: Bool { GoalReach.isReached(amountMl: hydratedMl, goalMl: goalMl) }
    var id: Date { date }
}

/// Une barre du graphique Volume : un jour, une semaine ou un mois.
struct DashboardBucket: Equatable, Identifiable {
    /// Début du jour, de la semaine (selon `firstWeekday`) ou du mois.
    let start: Date
    /// Moyenne quotidienne comptée sur les jours retenus et écoulés du groupe.
    let averageMl: Double
    /// Objectif moyen de ces jours.
    let goalMl: Double
    /// Jours retenus et écoulés (un aujourd'hui vide n'en fait pas partie).
    let dayCount: Int
    /// Groupe coupé par le début de la période, ou groupe en cours.
    let isPartial: Bool

    var id: Date { start }
}

struct DashboardTotals: Equatable {
    /// Moyenne sur les jours retenus écoulés. Aujourd'hui n'y entre qu'avec
    /// au moins une prise : une matinée vide ne fait pas baisser la moyenne.
    let averageDailyMl: Double
    let totalMl: Double
    /// Jours retenus avec au moins une prise.
    let trackedDays: Int
    /// Jours où l'objectif est atteint, parmi `eligibleDays`.
    let goalDays: Int
    /// Jours qui comptent dans la moyenne.
    let eligibleDays: Int
    /// Objectif moyen de ces jours : la ligne pointillée du graphique.
    let averageGoalMl: Double
}

struct DashboardComparison: Equatable {
    let previousAverageDailyMl: Double
    /// Écart de la moyenne quotidienne avec la période précédente (même
    /// longueur, mêmes filtres), en pour cent arrondi ; `nil` si celle-ci
    /// n'a aucune prise retenue.
    let averageDailyDeltaPercent: Int?
}

struct DashboardSnapshot: Equatable {
    let query: DashboardQuery
    /// Début du premier jour de la période.
    let periodStart: Date
    /// Début d'aujourd'hui, dernier jour de la période.
    let today: Date
    /// Tous les jours de la période, exclus compris, du plus ancien au plus récent.
    let allDays: [DashboardDay]
    /// Les jours retenus par le filtre de jours.
    let days: [DashboardDay]
    let buckets: [DashboardBucket]
    let totals: DashboardTotals
    let comparison: DashboardComparison
    let hourly: HydrationStats.HourlyPattern
    let drinks: [DrinkBreakdown.Slice]
    /// Boissons bues dans la période, filtres ignorés (`water` pour l'eau) :
    /// une boisson archivée reste filtrable tant qu'elle y apparaît.
    let presentDrinkIDs: Set<String>

    /// Faux dès qu'un filtre de boisson est actif : « seulement le café »
    /// n'a pas d'objectif à atteindre.
    var goalMetricsAvailable: Bool { !query.hasDrinkFilter }

    /// Rien de retenu sur la période : les cartes laissent place à l'état vide.
    var isEmpty: Bool { totals.trackedDays == 0 }

    /// La barre qui contient `date`, s'il y en a une (un jour exclu n'en a pas).
    func bucket(at date: Date, calendar: Calendar) -> DashboardBucket? {
        guard let start = calendar.dateInterval(of: query.period.granularity.component, for: date)?.start
        else { return nil }
        return buckets.first { $0.start == start }
    }

    /// Axe X de la carte Volume : toute la période, du début du groupe qui
    /// contient son premier jour à la fin du groupe d'aujourd'hui. Les jours
    /// d'avant la première prise n'ont pas de barre mais gardent leur place,
    /// comme dans le Calendrier.
    func volumeDomain(calendar: Calendar) -> ClosedRange<Date> {
        let component = query.period.granularity.component
        let start = calendar.dateInterval(of: component, for: periodStart)?.start ?? periodStart
        let end = calendar.dateInterval(of: component, for: today)?.end
            ?? calendar.date(byAdding: .day, value: 1, to: today) ?? today
        return start...max(end, start)
    }
}

enum Dashboard {

    static func snapshot(log: IntakeLog, query: DashboardQuery, now: Date, calendar: Calendar,
                         defaultGoalMl: Double) -> DashboardSnapshot {
        let length = query.period.dayCount
        let today = calendar.startOfDay(for: now)
        // Débuts des 2 × length jours (période précédente, puis période
        // courante), puis celui de demain. Le calendrier fait les additions :
        // un jour de changement d'heure dure 23 ou 25 heures.
        let starts = (-(2 * length - 1)...1).map { offset in
            calendar.date(byAdding: .day, value: offset, to: today) ?? today
        }
        let included = starts.dropLast().map { query.includesWeekday(calendar.component(.weekday, from: $0)) }

        // Un seul passage sur les prises, triées par date.
        var perDay = Array(repeating: [IntakeEvent](), count: 2 * length)
        var present = Set<String>()
        var hourly = HydrationStats.HourlyAccumulator()
        let events = log.events
        var index = firstIndex(in: events, notBefore: starts[0])
        var position = 0
        while index < events.count, events[index].date <= now, events[index].date < starts[2 * length] {
            let event = events[index]
            index += 1
            while event.date >= starts[position + 1] { position += 1 }
            let drinkID = event.drinkID ?? DrinkCatalog.waterID
            let isCurrent = position >= length
            if isCurrent { present.insert(drinkID) }
            guard included[position], query.includesDrink(drinkID) else { continue }
            perDay[position].append(event)
            // L'heure se moyenne sur les jours complets, comme avant.
            if isCurrent, starts[position] < today {
                hourly.add(event, dayStart: starts[position], calendar: calendar)
            }
        }

        let allDays = (length..<2 * length).map { offset in
            DashboardDay(date: starts[offset],
                         hydratedMl: perDay[offset].totalHydratedMl,
                         volumeMl: perDay[offset].totalVolumeMl,
                         goalMl: log.goal(on: starts[offset], calendar: calendar) ?? defaultGoalMl,
                         intakeCount: perDay[offset].count,
                         isIncluded: included[offset])
        }
        // Les jours d'avant la première prise ne comptent pas (ni moyenne,
        // ni objectif, ni comparaison) : ils restent dans `allDays`, vides.
        let since = events.first.map { calendar.startOfDay(for: $0.date) } ?? .distantPast
        let days = allDays.filter(\.isIncluded)
        let totals = makeTotals(of: days, today: today, since: since, defaultGoalMl: defaultGoalMl)

        // Période précédente : tous ses jours sont écoulés.
        let previous = (0..<length).filter { included[$0] && starts[$0] >= since }
        let previousAverage = previous.isEmpty ? 0
            : previous.map { perDay[$0].totalHydratedMl }.reduce(0, +) / Double(previous.count)
        let previousHasIntake = previous.contains { !perDay[$0].isEmpty }
        let delta = previousHasIntake && previousAverage > 0
            ? Int(((totals.averageDailyMl - previousAverage) / previousAverage * 100).rounded())
            : nil

        return DashboardSnapshot(
            query: query,
            periodStart: starts[length],
            today: today,
            allDays: allDays,
            days: days,
            buckets: makeBuckets(of: days, granularity: query.period.granularity,
                                 periodStart: starts[length], today: today, since: since, calendar: calendar),
            totals: totals,
            comparison: DashboardComparison(previousAverageDailyMl: previousAverage,
                                            averageDailyDeltaPercent: delta),
            hourly: hourly.pattern,
            drinks: DrinkBreakdown.slices(of: (length..<2 * length).flatMap { perDay[$0] }),
            presentDrinkIDs: present)
    }

    /// Première prise datée de `date` ou après. Les prises sont triées :
    /// recherche dichotomique.
    static func firstIndex(in events: [IntakeEvent], notBefore date: Date) -> Int {
        var low = 0
        var high = events.count
        while low < high {
            let middle = (low + high) / 2
            if events[middle].date < date {
                low = middle + 1
            } else {
                high = middle
            }
        }
        return low
    }

    // MARK: - Détails

    /// Jours qui comptent dans les moyennes : à partir de la première prise du
    /// journal, écoulés, et aujourd'hui seulement s'il a au moins une prise.
    private static func countedDays(_ days: [DashboardDay], today: Date, since: Date) -> [DashboardDay] {
        days.filter { $0.date >= since && ($0.date < today || $0.intakeCount > 0) }
    }

    private static func meanGoal(_ days: [DashboardDay]) -> Double? {
        days.isEmpty ? nil : days.map(\.goalMl).reduce(0, +) / Double(days.count)
    }

    private static func makeTotals(of days: [DashboardDay], today: Date, since: Date,
                                   defaultGoalMl: Double) -> DashboardTotals {
        let counted = countedDays(days, today: today, since: since)
        let countedTotal = counted.map(\.hydratedMl).reduce(0, +)
        return DashboardTotals(
            averageDailyMl: counted.isEmpty ? 0 : countedTotal / Double(counted.count),
            totalMl: days.map(\.hydratedMl).reduce(0, +),
            trackedDays: days.filter { $0.intakeCount > 0 }.count,
            goalDays: counted.filter(\.reachedGoal).count,
            eligibleDays: counted.count,
            averageGoalMl: meanGoal(counted) ?? meanGoal(days) ?? defaultGoalMl)
    }

    private static func makeBuckets(of days: [DashboardDay], granularity: DashboardPeriod.Granularity,
                                    periodStart: Date, today: Date, since: Date,
                                    calendar: Calendar) -> [DashboardBucket] {
        if granularity == .day {
            return days.map { day in
                DashboardBucket(start: day.date, averageMl: day.hydratedMl, goalMl: day.goalMl,
                                dayCount: countedDays([day], today: today, since: since).count, isPartial: day.date == today)
            }
        }
        var result: [DashboardBucket] = []
        var group: [DashboardDay] = []
        var interval: DateInterval?
        func flush() {
            guard let interval, !group.isEmpty else { return }
            let counted = countedDays(group, today: today, since: since)
            result.append(DashboardBucket(
                start: interval.start,
                averageMl: counted.isEmpty ? 0 : counted.map(\.hydratedMl).reduce(0, +) / Double(counted.count),
                goalMl: meanGoal(counted) ?? meanGoal(group) ?? 0,
                dayCount: counted.count,
                isPartial: interval.start < periodStart || interval.end > today))
        }
        for day in days {
            if let current = interval, day.date < current.end {
                group.append(day)
                continue
            }
            flush()
            interval = calendar.dateInterval(of: granularity.component, for: day.date)
            group = [day]
        }
        flush()
        return result
    }
}

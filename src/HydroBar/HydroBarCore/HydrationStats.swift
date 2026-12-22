//
//  HydrationStats.swift
//  HydroBar
//
//  Calculs des statistiques, sans état : l'historique, la journée en cours et
//  le calendrier sont passés en paramètres. Ils vivaient dans HydrationManager,
//  qui lit Date(), UserDefaults et le disque en dur — donc impossibles à tester
//  (cf. AUDIT_TECHNIQUE.md § P3-1).
//

import Foundation

enum HydrationStats {

    /// Journée en cours. Elle fait foi plutôt que l'entrée d'historique du jour,
    /// dont l'écriture est différée et peut avoir un temps de retard.
    struct Today {
        let date: Date
        let amountMl: Double
        let targetMl: Double
    }

    /// Total des `days` derniers jours, aujourd'hui inclus. Un jour absent de
    /// l'historique compte pour zéro.
    static func total(lastDays days: Int,
                      history: [HistoryEntry],
                      today: Today,
                      calendar: Calendar = .current) -> Double {
        guard days > 0 else { return 0 }
        let start = calendar.startOfDay(for: today.date)
        var total = today.amountMl
        for offset in 1..<days {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: start) else { continue }
            total += entry(on: day, in: history, calendar: calendar)?.amountMl ?? 0
        }
        return total
    }

    // MARK: - Par heure (rendu possible par le journal, F5)

    /// Moyenne par heure (24 valeurs) et nombre de jours qui l'ont nourrie.
    struct HourlyPattern: Equatable {
        let averages: [Double]
        let dayCount: Int

        static let empty = HourlyPattern(averages: Array(repeating: 0, count: 24), dayCount: 0)
    }

    /// Accumule les prises heure par heure. La moyenne se fait sur les jours
    /// où au moins une prise réelle a été notée : un jour sans l'app
    /// (vacances, Mac éteint) ne doit pas faire croire que l'on boit moins à
    /// toutes les heures. Les totaux repris de la v1, sans heure réelle, sont
    /// ignorés. Partagé par `hourlyAverages` et le tableau de bord.
    struct HourlyAccumulator {
        private var sums = Array(repeating: 0.0, count: 24)
        private var activeDays = Set<Date>()

        mutating func add(_ event: IntakeEvent, dayStart: Date, calendar: Calendar) {
            guard !event.isAggregate else { return }
            sums[calendar.component(.hour, from: event.date)] += event.hydratedMl
            activeDays.insert(dayStart)
        }

        var pattern: HourlyPattern {
            guard !activeDays.isEmpty else { return HourlyPattern(averages: sums, dayCount: 0) }
            let count = Double(activeDays.count)
            return HourlyPattern(averages: sums.map { $0 / count }, dayCount: activeDays.count)
        }
    }

    /// Quantité moyenne bue à chaque heure, sur les `days` jours complets qui
    /// précèdent `today`.
    static func hourlyAverages(events: [IntakeEvent],
                               days: Int,
                               today: Date,
                               calendar: Calendar = .current) -> HourlyPattern {
        let todayStart = calendar.startOfDay(for: today)
        guard days > 0, let windowStart = calendar.date(byAdding: .day, value: -days, to: todayStart) else {
            return .empty
        }
        var accumulator = HourlyAccumulator()
        for event in events where event.date >= windowStart && event.date < todayStart {
            accumulator.add(event, dayStart: calendar.startOfDay(for: event.date), calendar: calendar)
        }
        return accumulator.pattern
    }

    /// Plus longue suite d'heures creuses dans la plage active, au moins deux
    /// heures : celles où l'on boit moins d'un quart de la moyenne horaire de la
    /// plage. `nil` sans données ou sans creux marqué.
    ///
    /// - Returns: heure de début et heure de fin (exclue).
    static func quietestStretch(averages: [Double], activeStartHour: Int, activeEndHour: Int) -> (start: Int, end: Int)? {
        guard averages.count == 24,
              (0..<24).contains(activeStartHour), (1...24).contains(activeEndHour),
              activeStartHour < activeEndHour
        else { return nil }

        let hours = Array(activeStartHour..<activeEndHour)
        let mean = hours.map { averages[$0] }.reduce(0, +) / Double(hours.count)
        guard mean > 0 else { return nil }
        let threshold = mean / 4

        var best: (start: Int, end: Int)?
        var runStart: Int?
        for hour in hours + [activeEndHour] {
            let isQuiet = hour < activeEndHour && averages[hour] < threshold
            if isQuiet {
                if runStart == nil { runStart = hour }
            } else if let start = runStart {
                if hour - start >= 2, hour - start > (best.map { $0.end - $0.start } ?? 0) {
                    best = (start, hour)
                }
                runStart = nil
            }
        }
        return best
    }

    // MARK: - Bilan de la semaine

    struct WeekSummary: Equatable {
        /// Jours où l'objectif a été atteint, sur les 7 derniers.
        let goalDays: Int
        /// Moyenne quotidienne sur 7 jours, jours sans prise inclus.
        let averageMl: Double
    }

    static func weekSummary(history: [HistoryEntry], today: Today, calendar: Calendar = .current) -> WeekSummary {
        let start = calendar.startOfDay(for: today.date)
        var goalDays = (today.targetMl > 0 && today.amountMl >= today.targetMl) ? 1 : 0
        for offset in 1..<7 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: start),
                  let entry = entry(on: day, in: history, calendar: calendar)
            else { continue }
            if entry.targetMl > 0, entry.amountMl >= entry.targetMl { goalDays += 1 }
        }
        let total = self.total(lastDays: 7, history: history, today: today, calendar: calendar)
        return WeekSummary(goalDays: goalDays, averageMl: total / 7)
    }

    /// Le bilan part le dernier jour de la semaine **de la locale** (dimanche en
    /// France, samedi aux États-Unis), à partir de `hour`, une fois par semaine.
    ///
    /// - Returns: la clé de la semaine si le bilan est dû, sinon `nil`.
    static func weeklySummaryKeyIfDue(now: Date, hour: Int, lastSentKey: String,
                                      calendar: Calendar = .current) -> String? {
        let lastWeekday = (calendar.firstWeekday + 5) % 7 + 1
        guard calendar.component(.weekday, from: now) == lastWeekday,
              calendar.component(.hour, from: now) >= hour
        else { return nil }
        // La semaine est désignée par son dernier jour, en clé grégorienne.
        let key = DayKey.string(for: now, calendar: calendar)
        // Ancienne forme (année du calendrier de l'utilisateur et numéro de
        // semaine) : un bilan envoyé avant la mise à jour ne repart pas.
        let parts = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)
        let legacyKey = String(format: "%04d-W%02d", parts.yearForWeekOfYear ?? 0, parts.weekOfYear ?? 0)
        return key == lastSentKey || legacyKey == lastSentKey ? nil : key
    }

    /// Prochain bilan : le dernier jour de la semaine de la locale, à l'heure
    /// que `hour` donne pour ce jour-là. Toujours postérieur à `now`.
    static func nextWeeklySummary(now: Date, calendar: Calendar, hour: (Date) -> Int) -> Date? {
        let lastWeekday = (calendar.firstWeekday + 5) % 7 + 1
        for offset in 0...7 {
            guard let day = DayMath.day(offset, after: now, calendar: calendar),
                  calendar.component(.weekday, from: day) == lastWeekday,
                  let date = ActiveWindow.wallClock(hour: hour(day), on: day, calendar: calendar),
                  date > now
            else { continue }
            return date
        }
        return nil
    }

    /// Le bilan à programmer : `nextWeeklySummary`, sans redoubler celui de la
    /// semaine s'il est déjà parti.
    /// - Parameters:
    ///   - lastPlanned: date du dernier bilan programmé. Passée, il a sonné :
    ///     une plage active repoussée ensuite n'en fait pas un second.
    ///   - lastSentKey: semaine envoyée par le minuteur d'une version précédente.
    static func unsentWeeklySummary(now: Date, calendar: Calendar, lastPlanned: Date?, lastSentKey: String,
                                    hour: (Date) -> Int) -> Date? {
        guard let date = nextWeeklySummary(now: now, calendar: calendar, hour: hour) else { return nil }
        // Moins de trois jours d'écart : la même semaine, même après un voyage.
        let rang = lastPlanned.map { $0 <= now && date.timeIntervalSince($0) < 3 * 86_400 } ?? false
        let sent = weeklySummaryKeyIfDue(now: date, hour: 0, lastSentKey: lastSentKey, calendar: calendar) == nil
        guard rang || sent else { return date }
        return DayMath.day(1, after: date, calendar: calendar)
            .flatMap { nextWeeklySummary(now: $0, calendar: calendar, hour: hour) }
    }

    /// La dernière journée d'un bilan daté de `date`. Un jour à venir compte
    /// pour zéro, avec son objectif `targetMl` : les prises déjà notées sont
    /// dans `history`.
    /// - Returns: `nil` sans aucune prise sur les sept jours.
    static func summaryDay(on date: Date, today: Today, targetMl: Double, history: [HistoryEntry],
                           calendar: Calendar = .current) -> Today? {
        let day = calendar.isDate(date, inSameDayAs: today.date) ? today : Today(date: date, amountMl: 0, targetMl: targetMl)
        return total(lastDays: 7, history: history, today: day, calendar: calendar) > 0 ? day : nil
    }

    // MARK: - Par mois

    struct MonthSummary: Equatable, Identifiable {
        /// Premier jour du mois.
        let month: Date
        /// Moyenne des jours où quelque chose a été noté (0 sans données).
        let averageMl: Double
        let trackedDays: Int
        let goalDays: Int
        /// Jour le plus arrosé du mois.
        let bestDay: HistoryEntry?
        var id: Date { month }
    }

    /// Les `months` derniers mois, du plus ancien au plus récent, mois en cours
    /// inclus. La moyenne ne compte que les jours suivis : un mois commencé en
    /// cours de route, ou des vacances, ne doivent pas l'écraser.
    static func monthlySummaries(history: [HistoryEntry], today: Today, months: Int = 12,
                                 calendar: Calendar = .current) -> [MonthSummary] {
        let todayStart = calendar.startOfDay(for: today.date)
        var days = history.filter { !calendar.isDate($0.date, inSameDayAs: todayStart) && $0.amountMl > 0 }
        if today.amountMl > 0 {
            days.append(HistoryEntry(date: todayStart, amountMl: today.amountMl, targetMl: today.targetMl))
        }
        guard let currentMonth = calendar.dateInterval(of: .month, for: todayStart)?.start else { return [] }

        return (0..<max(months, 0)).reversed().compactMap { offset in
            guard let month = calendar.date(byAdding: .month, value: -offset, to: currentMonth) else { return nil }
            let inMonth = days.filter { calendar.isDate($0.date, equalTo: month, toGranularity: .month) }
            let total = inMonth.reduce(0) { $0 + $1.amountMl }
            return MonthSummary(
                month: month,
                averageMl: inMonth.isEmpty ? 0 : total / Double(inMonth.count),
                trackedDays: inMonth.count,
                goalDays: inMonth.filter { $0.targetMl > 0 && $0.amountMl >= $0.targetMl }.count,
                bestDay: inMonth.max { $0.amountMl < $1.amountMl }
            )
        }
    }

    private static func entry(on day: Date, in history: [HistoryEntry], calendar: Calendar) -> HistoryEntry? {
        history.first { calendar.isDate($0.date, inSameDayAs: day) }
    }
}

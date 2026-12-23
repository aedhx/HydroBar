//
//  Coach.swift
//  HydroBar
//
//  Le coach (spec Coach § A2) : au plus un conseil, tiré des habitudes notées,
//  sans IA. Trois conseils, dans l'ordre de priorité : le creux de la journée,
//  le café avant qu'il ne gêne le sommeil, le jour de la semaine où l'on boit
//  moins. Au plus 300 ml proposés, rien dans les deux dernières heures
//  actives, rien pour un suivi médical.
//
//  Pur : ni Date(), ni UserDefaults. Dans le doute, le coach se tait.
//

import Foundation

/// L'ordre des cas est la priorité.
enum CoachAdviceKind: String, CaseIterable, Codable {
    case dip, coffee, weakDay
}

struct CoachAdvice: Equatable {
    enum Detail: Equatable {
        /// Le créneau le plus calme, heure de fin exclue.
        case dip(startHour: Int, endHour: Int)
        case coffee
        /// 1 = dimanche, comme `Calendar`.
        case weakDay(weekday: Int)
    }

    let detail: Detail
    /// Quantité à noter d'un geste ; `nil` pour le café (« Compris »).
    let amountMl: Double?

    var kind: CoachAdviceKind {
        switch detail {
        case .dip: .dip
        case .coffee: .coffee
        case .weakDay: .weakDay
        }
    }
}

enum Coach {
    /// Réglage synchronisé ; absent : allumé.
    static let enabledKey = "coachEnabled"

    static let historyDays = 28, minimumTrackedDays = 10, maxAmountMl = 300.0
    static let minAmountMl = 100.0, defaultAmountMl = 250.0
    /// En dessous, deux quantités sont la même : le reste d'une conversion.
    private static let sameAmountMl = 0.5

    /// Rien dans les dernières heures actives.
    static let silentLastHours = 2
    /// Le creux : proposé un peu avant son début, plus à l'approche de sa fin.
    static let dipLead: TimeInterval = 15 * 60, dipTail: TimeInterval = 30 * 60
    /// Plus long, ce n'est pas un creux : on note tout le soir, ou on dort.
    static let dipMaxHours = 6
    /// Creux et jour faible : rien juste après une prise. Café : rien juste après un café.
    static let sinceLastDrink: TimeInterval = 60 * 60
    /// Le café : cette marge avant la fin des heures actives.
    static let coffeeHoursBeforeEnd = 8
    /// Ce qu'un café de plus ajoute à la caféine du jour.
    static let oneMoreCoffeeMg = Caffeine.espressoMg
    static let coffeeHistoryDays = 14, coffeeMinimumDays = 3
    /// Le jour faible : au plus cette part de la moyenne des autres jours.
    static let weakDayShare = 0.7
    static let noonHour = 12

    /// Le défi dont aujourd'hui est un des sept jours.
    struct RunningChallenge {
        let id: ChallengeID
        let today: Challenge.DayContext
    }

    struct Inputs {
        let now: Date
        let window: ActiveWindow
        let startHour: Int
        let endHour: Int
        /// Prises non supprimées des 28 derniers jours complets et d'aujourd'hui.
        let events: [IntakeEvent]
        let customDrinks: [DrinkKind]
        let presets: [QuickPreset]
        /// L'unité affichée : la quantité proposée y est simple.
        let unit: AppUnit
        let currentMl: Double
        let goalMl: Double
        let isEnabled: Bool
        let isMedical: Bool
        let isReadOnly: Bool
        /// Un défi en cours limite le café ou la caféine.
        let limitsCoffee: Bool
        let log: CoachLog
        let calendar: Calendar
        /// Rien de proposé qui ferait perdre ce jour.
        var challenge: RunningChallenge?

        /// `hour` heures à l'horloge d'aujourd'hui.
        fileprivate func today(at hour: Int) -> Date? {
            ActiveWindow.wallClock(hour: hour, on: calendar.startOfDay(for: now), calendar: calendar)
        }

        fileprivate var needsWater: Bool {
            goalMl > 0 && !GoalReach.isReached(amountMl: currentMl, goalMl: goalMl)
        }

        /// Une de ces prises date de moins d'une heure.
        fileprivate func isRecent(_ events: [IntakeEvent]) -> Bool {
            events.latestIntakeDate(notAfter: now).map { now.timeIntervalSince($0) < sinceLastDrink } ?? false
        }
    }

    // MARK: Le conseil du moment

    static func advice(_ inputs: Inputs) -> CoachAdvice? {
        guard inputs.isEnabled, !inputs.isMedical, !inputs.isReadOnly, isTalkingTime(inputs) else { return nil }
        let allowed = CoachAdviceKind.allCases.filter {
            inputs.log.allows($0, on: inputs.now, calendar: inputs.calendar)
        }
        guard !allowed.isEmpty else { return nil }
        let history = CoachHistory(events: inputs.events, now: inputs.now, calendar: inputs.calendar)
        guard history.trackedDayCount >= minimumTrackedDays else { return nil }

        for kind in allowed {
            let detail = switch kind {
            case .dip: dip(inputs, history)
            case .coffee: coffee(inputs, history)
            case .weakDay: weakDay(inputs, history)
            }
            guard let detail else { continue }
            let advice = CoachAdvice(detail: detail,
                                     amountMl: kind == .coffee ? nil : usualAmountMl(events: history.events, presets: inputs.presets,
                                                                                     unit: inputs.unit))
            if let challenge = inputs.challenge,
               losesDay(of: challenge, advice, todayEvents: history.events(onDay: 0), now: inputs.now) { continue }
            return advice
        }
        return nil
    }

    /// Le verre ou le café proposé, bu maintenant, ferait perdre le jour du
    /// défi : trop le soir, ou un café avant « l'eau d'abord ».
    static func losesDay(of challenge: RunningChallenge, _ advice: CoachAdvice, todayEvents: [IntakeEvent], now: Date) -> Bool {
        let drink = IntakeEvent(date: now, amountMl: advice.amountMl ?? minAmountMl, drinkID: advice.kind == .coffee ? "coffee" : nil)
        return Challenge.isLost(challenge.id, adding: drink, to: todayEvents.filter { !$0.isAggregate && $0.date <= now },
                                context: challenge.today, now: now)
    }

    /// Dans les heures actives, avant les deux dernières.
    private static func isTalkingTime(_ inputs: Inputs) -> Bool {
        let lastHour = inputs.endHour - silentLastHours
        guard lastHour > inputs.startHour, let cutOff = inputs.today(at: lastHour) else { return false }
        return inputs.now >= inputs.window.start && inputs.now < min(cutOff, inputs.window.end)
    }

    private static func dip(_ inputs: Inputs, _ history: CoachHistory) -> CoachAdvice.Detail? {
        guard inputs.needsWater, !inputs.isRecent(history.events) else { return nil }
        let averages = HydrationStats.hourlyAverages(events: history.events, days: historyDays, today: inputs.now,
                                                     calendar: inputs.calendar).averages
        guard let stretch = HydrationStats.quietestStretch(averages: averages, activeStartHour: inputs.startHour,
                                                           activeEndHour: inputs.endHour),
              stretch.end - stretch.start <= dipMaxHours,
              let start = inputs.today(at: stretch.start), let end = inputs.today(at: stretch.end),
              inputs.now >= start.addingTimeInterval(-dipLead), inputs.now <= end.addingTimeInterval(-dipTail)
        else { return nil }
        return .dip(startHour: stretch.start, endHour: stretch.end)
    }

    private static func coffee(_ inputs: Inputs, _ history: CoachHistory) -> CoachAdvice.Detail? {
        guard !inputs.limitsCoffee else { return nil }
        let limitHour = inputs.endHour - coffeeHoursBeforeEnd
        // Les heures actives ne sont pas l'heure du coucher : une limite avant
        // midi ne dirait rien du sommeil.
        guard limitHour >= noonHour, let limit = inputs.today(at: limitHour), let hourBefore = inputs.today(at: limitHour - 1),
              inputs.now >= hourBefore, inputs.now < limit
        else { return nil }
        let today = history.events(onDay: 0)
        guard !inputs.isRecent(today.filter { Caffeine.isCoffeeLike($0.drinkID, custom: inputs.customDrinks) }),
              Caffeine.totalMg(events: today, custom: inputs.customDrinks) + oneMoreCoffeeMg <= Caffeine.adultReferenceMg
        else { return nil }
        let lateDays = (1...coffeeHistoryDays).filter { back in
            guard let day = history.start(ofDay: back),
                  let dayLimit = ActiveWindow.wallClock(hour: limitHour, on: day, calendar: inputs.calendar)
            else { return false }
            return history.events(onDay: back).contains {
                $0.date > dayLimit && Caffeine.isCoffeeLike($0.drinkID, custom: inputs.customDrinks)
            }
        }
        return lateDays.count >= coffeeMinimumDays ? .coffee : nil
    }

    private static func weakDay(_ inputs: Inputs, _ history: CoachHistory) -> CoachAdvice.Detail? {
        guard inputs.needsWater, !inputs.isRecent(history.events), let noon = inputs.today(at: noonHour), inputs.now < noon else { return nil }
        // Le même jour de la semaine : il y a 7, 14, 21 et 28 jours.
        let totals = history.dayTotals
        let sameDays = totals.filter { $0.key.isMultiple(of: 7) }.map(\.value)
        let otherDays = totals.filter { !$0.key.isMultiple(of: 7) }.map(\.value)
        guard sameDays.count == historyDays / 7, !otherDays.isEmpty else { return nil }
        let average = sameDays.reduce(0, +) / Double(sameDays.count)
        let others = otherDays.reduce(0, +) / Double(otherDays.count)
        // La marge n'absorbe que l'arrondi des sommes : 70 % pile compte.
        guard others > 0, average <= others * weakDayShare + 0.001 else { return nil }
        return .weakDay(weekday: inputs.calendar.component(.weekday, from: inputs.now))
    }

    // MARK: Quantité

    /// La quantité d'eau notée le plus souvent entre 100 et 300 ml, la plus
    /// récente à égalité ; sinon la plus petite touche d'eau, ramenée dans ces
    /// bornes ; sinon 250 ml. Puis rendue simple dans l'unité (`simpleAmountMl`).
    static func usualAmountMl(events: [IntakeEvent], presets: [QuickPreset], unit: AppUnit) -> Double {
        let bounds = minAmountMl...maxAmountMl
        let glasses = events.filter {
            !$0.isAggregate && ($0.drinkID ?? DrinkCatalog.waterID) == DrinkCatalog.waterID && bounds.contains($0.amountMl)
        }
        // Au millilitre près : 8 oz converties deux fois restent une quantité.
        let usual = Dictionary(grouping: glasses) { $0.amountMl.rounded() }.values
            .compactMap { group in group.max { ($0.date, $0.amountMl) < ($1.date, $1.amountMl) }.map { (count: group.count, last: $0) } }
            .max { ($0.count, $0.last.date, $0.last.amountMl) < ($1.count, $1.last.date, $1.last.amountMl) }
        let keys = presets.filter { $0.isWater && $0.ml.isFinite && $0.ml > 0 }.map(\.ml)
        let amount = usual?.last.amountMl ?? keys.min().map { min(max($0, minAmountMl), maxAmountMl) } ?? defaultAmountMl
        return simpleAmountMl(amount, keys: keys, unit: unit)
    }

    /// Le plafond tel qu'on l'écrit : en onces, la demi-once au-dessous (« 10 oz »).
    static func maxAmountMl(in unit: AppUnit) -> Double {
        guard unit == .oz || unit == .ozUK else { return maxAmountMl }
        let step = unit.toMl(0.5)
        return (maxAmountMl / step).rounded(.down) * step
    }

    /// Une touche d'eau de la personne garde sa quantité, telle qu'elle s'affiche
    /// (250 ml : « 8.5 oz ») : ce que le bouton annonce est ce qu'il ajoute. Une
    /// quantité déjà ronde (10 ml, ou une demi-once) reste aussi ; le reste
    /// s'arrondit aux 50 ml ou à l'once. Jamais au-dessus du plafond écrit.
    private static func simpleAmountMl(_ amount: Double, keys: [Double], unit: AppUnit) -> Double {
        let isOunce = unit == .oz || unit == .ozUK
        let range = minAmountMl...maxAmountMl
        if let key = keys.first(where: { abs($0 - amount) < sameAmountMl && range.contains($0) }) {
            let parts = pow(10, Double(unit.inputFractionDigits.upperBound))
            return unit.toMl(steps(of: unit.toMl(1 / parts), near: key, unit: unit) / parts)
        }
        let fine = isOunce ? unit.toMl(0.5) : 10
        let round = (amount / fine).rounded() * fine
        if abs(round - amount) < sameAmountMl, range.contains(round) { return round }
        let step = isOunce ? unit.toMl(1) : 50
        return steps(of: step, near: amount, unit: unit) * step
    }

    /// Combien de `step` au plus près, entre 100 ml et le plafond de l'unité.
    private static func steps(of step: Double, near amount: Double, unit: AppUnit) -> Double {
        // La marge n'absorbe que l'erreur de la division.
        let lowest = (minAmountMl / step - 1e-9).rounded(.up), highest = (maxAmountMl(in: unit) / step + 1e-9).rounded(.down)
        return min(max((amount / step).rounded(), lowest), highest)
    }
}

/// Les prises réelles des 28 derniers jours complets et d'aujourd'hui, rangées
/// par jour : ni total repris de la v1, ni prise à venir.
private struct CoachHistory {
    /// Dans l'ordre des dates.
    let events: [IntakeEvent]
    /// Début de chaque jour, par nombre de jours en arrière (0 : aujourd'hui).
    private let dayStarts: [Date]
    private let byDay: [Int: [IntakeEvent]]

    init(events: [IntakeEvent], now: Date, calendar: Calendar) {
        let starts = (0...Coach.historyDays).compactMap { DayMath.day(-$0, after: now, calendar: calendar) }
        let oldest = starts.last ?? now
        let usable = events.filter { !$0.isAggregate && $0.date >= oldest && $0.date <= now }.sorted { $0.date < $1.date }
        self.events = usable
        dayStarts = starts
        byDay = Dictionary(grouping: usable) { event in starts.firstIndex { $0 <= event.date } ?? 0 }
    }

    func start(ofDay back: Int) -> Date? {
        dayStarts.indices.contains(back) ? dayStarts[back] : nil
    }

    func events(onDay back: Int) -> [IntakeEvent] { byDay[back] ?? [] }

    /// Part comptée de chaque jour complet suivi, par nombre de jours en arrière.
    var dayTotals: [Int: Double] {
        byDay.filter { $0.key > 0 }.mapValues(\.totalHydratedMl)
    }

    var trackedDayCount: Int { byDay.keys.filter { $0 > 0 }.count }
}

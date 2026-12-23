//
//  Challenge.swift
//  HydroBar
//
//  Défis calmes (spec Santé § 6.1) : dix défis d'une semaine, réussis à
//  5 jours sur 7 (les cinq sur ce qu'on boit : Challenge+Drinks.swift).
//  Pur : la règle d'un jour se juge sur les prises réelles
//  du jour (les journées reprises de la v1 sont ignorées), aux heures de
//  l'horloge. Un jour passé non validé est « missed », affiché neutre :
//  jamais d'échec, jamais de rouge.
//

import Foundation

/// L'ordre des cas est celui des listes : le rythme, puis ce qu'on boit
/// (`isAboutDrinks`). Les valeurs brutes, synchronisées, ne changent jamais.
enum ChallengeID: String, CaseIterable, Codable, Identifiable {
    case wakeGlass, waterFirst, spread, noEveningCatchUp, regularDays
    case lessAfternoonCoffee, coffeeCap, noSoda, lessSugar, noAlcohol

    var id: String { rawValue }
}

enum ChallengeDayState: Equatable {
    /// Validé.
    case done
    /// Aujourd'hui, pas encore validé et encore possible.
    case open
    /// À venir.
    case future
    /// Jour passé non validé, ou aujourd'hui qui ne peut plus l'être : neutre.
    case missed
}

enum ChallengePhase: Equatable {
    /// Lancé quand le jour ne pouvait plus être réussi : il commence le
    /// lendemain (`Challenge.startDay`). Aucun jour en cours d'ici là.
    case scheduled
    /// Jour 1 à 7 (`dayIndex` 0 à 6).
    case running(dayIndex: Int)
    /// Le lendemain du 7e jour : bilan doux.
    case summary
    /// Au-delà : le défi n'est plus affiché.
    case over
}

struct ChallengeProgress: Equatable {
    let id: ChallengeID
    let start: Date
    let days: [ChallengeDayState]
    let phase: ChallengePhase

    var validated: Int { days.filter { $0 == .done }.count }
    var succeeded: Bool { validated >= Challenge.successDays }

    /// Numéro du jour en cours (1 à 7), `nil` avant le départ et après la semaine.
    var dayNumber: Int? {
        guard case .running(let index) = phase else { return nil }
        return index + 1
    }

    /// Bilan ou au-delà : la semaine est jouée.
    var isFinished: Bool { phase == .summary || phase == .over }

    /// Jours qu'on peut encore laisser filer en restant à 5 sur 7 :
    /// 2 au départ, 0 quand chaque jour compte, négatif hors d'atteinte.
    var spareDays: Int { Challenge.length - Challenge.successDays - days.filter { $0 == .missed }.count }
}

enum Challenge {
    /// Ce qu'un jour demande : sa plage active et son objectif.
    struct Day: Equatable {
        var startHour: Int
        var endHour: Int
        var goalMl: Double
    }

    /// Le jour jugé : début du jour, plage active résolue, objectif.
    struct DayContext {
        let day: Date
        let window: ActiveWindow
        let goalMl: Double
        let calendar: Calendar
        /// Les boissons perso du journal, pour leurs traits (défis sur ce qu'on boit).
        var customDrinks: [DrinkKind] = []
    }

    static let length = 7
    static let successDays = 5
    static let wakeWindow: TimeInterval = 3_600
    static let eveningHour = 18
    static let eveningShareLimit = 0.4
    static let afternoonHour = 14
    static let waterDrinks: Set<String> = [DrinkCatalog.waterID, "sparkling"]

    // MARK: - Évaluation

    // Les 7 jours du défi commencé le jour de `start`, vus à `now`.
    // swiftlint:disable:next function_parameter_count
    static func evaluate(_ id: ChallengeID, log: IntakeLog, start: Date, now: Date,
                         activeHours: (Date) -> Day, calendar: Calendar) -> [ChallengeDayState] {
        let firstDay = calendar.startOfDay(for: start)
        let today = calendar.startOfDay(for: now)
        return (0..<length).map { offset in
            guard let day = DayMath.day(offset, after: firstDay, calendar: calendar), day <= today else { return .future }
            let rules = activeHours(day)
            let window = ActiveWindow.resolved(on: day, startHour: rules.startHour, endHour: rules.endHour, calendar: calendar)
            let events = log.events(on: day, calendar: calendar).filter { !$0.isAggregate }
            let context = DayContext(day: day, window: window, goalMl: rules.goalMl, calendar: calendar,
                                     customDrinks: log.customDrinks)
            let met = isMet(id, events: events, context: context)
            guard day == today else { return met ? .done : .missed }
            // Une prise plus tardive pourrait encore défaire ces règles.
            let settled = !waitsForEndOfDay(id) || now >= window.end
            if met && settled { return .done }
            // Plus rien ne peut sauver le jour : non compté tout de suite,
            // sans attendre minuit (neutre, jamais rouge).
            let sofar = events.filter { $0.date <= now }
            return canStillSucceed(id, events: sofar, context: context, now: now) ? .open : .missed
        }
    }

    static func waitsForEndOfDay(_ id: ChallengeID) -> Bool {
        id == .noEveningCatchUp || id.isAboutDrinks
    }

    /// La règle du défi pour les prises réelles d'un jour (`day` : début du jour).
    static func isMet(_ id: ChallengeID, events: [IntakeEvent], context: DayContext) -> Bool {
        let (day, window, goalMl, calendar) = (context.day, context.window, context.goalMl, context.calendar)
        switch id {
        case .wakeGlass:
            let limit = window.start.addingTimeInterval(wakeWindow)
            return events.contains { $0.date >= window.start && $0.date < limit }
        case .waterFirst:
            guard let first = events.min(by: { $0.date < $1.date }) else { return false }
            return waterDrinks.contains(first.drinkID ?? DrinkCatalog.waterID)
        case .spread:
            let third = window.duration / 3
            return (0..<3).allSatisfy { part in
                let from = window.start.addingTimeInterval(third * Double(part))
                let until = from.addingTimeInterval(third)
                return events.contains { $0.date >= from && $0.date < until }
            }
        case .noEveningCatchUp:
            let total = events.totalHydratedMl
            guard total > 0, let evening = ActiveWindow.wallClock(hour: eveningHour, on: day, calendar: calendar) else { return false }
            return events.filter { $0.date >= evening }.totalHydratedMl < total * eveningShareLimit
        case .lessAfternoonCoffee, .coffeeCap, .noSoda, .lessSugar, .noAlcohol:
            return isDrinkRuleMet(id, events: events, context: context)
        case .regularDays:
            // Même règle que la série calme : 50 % de l'objectif du jour.
            return StreakEngine.isRegular(amountMl: events.totalHydratedMl, goalMl: goalMl)
        }
    }

    // MARK: - Départ

    /// Premier jour d'un défi lancé à `now` : aujourd'hui si le jour peut
    /// encore être réussi, demain sinon (recette : « Un verre au réveil »
    /// lancé à 11 h 49 ne doit pas commencer par un jour déjà joué).
    static func startDay(for id: ChallengeID, log: IntakeLog, now: Date,
                         activeHours: (Date) -> Day, calendar: Calendar) -> Date {
        let today = calendar.startOfDay(for: now)
        let rules = activeHours(today)
        let window = ActiveWindow.resolved(on: today, startHour: rules.startHour, endHour: rules.endHour, calendar: calendar)
        let events = log.events(on: today, calendar: calendar).filter { !$0.isAggregate && $0.date <= now }
        let context = DayContext(day: today, window: window, goalMl: rules.goalMl, calendar: calendar,
                                 customDrinks: log.customDrinks)
        guard !canStillSucceed(id, events: events, context: context, now: now) else { return today }
        return DayMath.day(1, after: today, calendar: calendar) ?? today
    }

    /// Vrai si le jour est déjà réussi, ou si une prise à venir (entre
    /// maintenant et minuit) peut encore le réussir. Défi par défi :
    /// - wakeGlass : jusqu'à la fin de la première heure active ;
    /// - waterFirst : tant que la première prise du jour est de l'eau, ou
    ///   qu'il n'y en a pas encore ;
    /// - spread : tant qu'aucun tiers terminé n'est resté sans prise ;
    /// - noEveningCatchUp : avant 18 h ; après, seulement si la part du soir
    ///   est déjà sous 40 % (toute prise nouvelle est du soir) ;
    /// - défis sur ce qu'on boit : tant que la limite tient (aucune prise
    ///   interdite, au plus deux caféinées pour « Café plafonné ») ; une
    ///   prise d'eau suffit ensuite ;
    /// - regularDays : toujours, la moitié de l'objectif reste possible.
    static func canStillSucceed(_ id: ChallengeID, events: [IntakeEvent], context: DayContext, now: Date) -> Bool {
        if isMet(id, events: events, context: context) && !waitsForEndOfDay(id) { return true }
        let (day, window, calendar) = (context.day, context.window, context.calendar)
        switch id {
        case .wakeGlass:
            return now < window.start.addingTimeInterval(wakeWindow)
        case .waterFirst:
            return events.isEmpty
        case .spread:
            let third = window.duration / 3
            return (0..<3).allSatisfy { part in
                let from = window.start.addingTimeInterval(third * Double(part))
                let until = from.addingTimeInterval(third)
                return until > now || events.contains { $0.date >= from && $0.date < until }
            }
        case .noEveningCatchUp:
            guard let evening = ActiveWindow.wallClock(hour: eveningHour, on: day, calendar: calendar) else { return true }
            return now < evening || isMet(id, events: events, context: context)
        case .lessAfternoonCoffee, .coffeeCap, .noSoda, .lessSugar, .noAlcohol:
            return isWithinDrinkLimit(id, events: events, context: context)
        case .regularDays:
            return true
        }
    }

    /// Vrai si `drink`, noté à `now`, ferait perdre un jour encore possible.
    /// Un jour déjà perdu ou pas commencé n'a rien à perdre.
    /// - Parameter events: les prises réelles du jour jusqu'à `now`.
    static func isLost(_ id: ChallengeID, adding drink: IntakeEvent, to events: [IntakeEvent],
                       context: DayContext, now: Date) -> Bool {
        canStillSucceed(id, events: events, context: context, now: now)
            && !canStillSucceed(id, events: events + [drink], context: context, now: now)
    }

    // MARK: - Cycle de vie

    static func phase(start: Date, now: Date, calendar: Calendar) -> ChallengePhase {
        let index = DayMath.days(from: start, to: now, calendar: calendar)
        switch index {
        case ..<0: return .scheduled
        case ..<length: return .running(dayIndex: index)
        case length: return .summary
        default: return .over
        }
    }

    static func progress(of active: ActiveChallenge, log: IntakeLog, now: Date,
                         activeHours: (Date) -> Day, calendar: Calendar) -> ChallengeProgress? {
        guard let start = active.startDate(calendar: calendar) else { return nil }
        return ChallengeProgress(id: active.id, start: start,
                                 days: evaluate(active.id, log: log, start: start, now: now,
                                                activeHours: activeHours, calendar: calendar),
                                 phase: phase(start: start, now: now, calendar: calendar))
    }

    /// Le jour en cours du défi est réussi (double tape haptique).
    static func isTodayDone(_ progress: ChallengeProgress?) -> Bool {
        guard let progress, case .running(let index) = progress.phase,
              progress.days.indices.contains(index) else { return false }
        return progress.days[index] == .done
    }

    /// La ligne d'historique d'une semaine terminée et réussie ; `nil` sinon.
    /// Un essai abandonné ou en dessous de 5 jours ne laisse rien.
    static func record(for progress: ChallengeProgress, calendar: Calendar) -> ChallengeRecord? {
        guard progress.isFinished, progress.succeeded,
              let last = DayMath.day(length - 1, after: progress.start, calendar: calendar)
        else { return nil }
        return ChallengeRecord(id: progress.id.rawValue, end: IntakeLog.dayKey(for: last, calendar: calendar),
                               days: progress.validated)
    }
}

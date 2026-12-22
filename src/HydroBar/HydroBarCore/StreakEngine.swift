//
//  StreakEngine.swift
//  HydroBar
//
//  La série calme (spec 2026-12-13-gamification-serie-calme-design.md § 3).
//  Un jour est « régulier » dès 50 % de l'objectif qu'il avait. Deux jours de
//  grâce couvrent les absences, une pause ou des congés rendent un jour neutre.
//
//  Tout est dérivé du journal à chaque appel : aucun compteur stocké, donc
//  rien à réparer après une saisie rétroactive ou un doublon de synchro.
//  Pur : ni Date(), ni UserDefaults.
//

import Foundation

enum DayMark: String, Equatable {
    case regular, grace, paused, missed, inProgress
    /// Jour antérieur à la première prise du journal.
    case beforeStart
}

enum TodayStreakState: Equatable {
    case regular, inProgress, paused
}

struct StreakDay: Equatable {
    let dayKey: String
    let date: Date
    let mark: DayMark
}

struct StreakStatus: Equatable {
    /// Jours réguliers de la série en cours, aujourd'hui compris s'il est régulier.
    var current: Int
    var best: Int
    var totalRegularDays: Int
    /// Jours de grâce en réserve, de 0 à `StreakEngine.maxGrace`.
    var graceBank: Int
    var today: TodayStreakState
    /// Pause déclarée qui couvre aujourd'hui (les congés n'en sont pas une).
    var activePause: StreakPause?
    /// Les 7 derniers jours, du plus ancien à aujourd'hui.
    var recentDays: [StreakDay]

    static let empty = StreakStatus(current: 0, best: 0, totalRegularDays: 0,
                                    graceBank: StreakEngine.maxGrace, today: .inProgress,
                                    activePause: nil, recentDays: [])
}

enum StreakEngine {
    static let regularFraction = GoalReach.regularShare
    static let maxGrace = 2
    static let regularDaysPerGrace = 7
    static let recentDayCount = 7

    static func isRegular(amountMl: Double, goalMl: Double) -> Bool {
        GoalReach.isReached(amountMl: amountMl, goalMl: goalMl, share: regularFraction)
    }

    /// - Parameters:
    ///   - entries: une entrée par jour ayant au moins une prise (`IntakeLog.dailyEntries`).
    ///   - leave: congés de `DayPlan` (clés incluses), traités comme une pause.
    ///   - todayAmountMl, todayGoalMl: la journée en cours, qui fait foi plutôt
    ///     que son entrée d'historique.
    static func status(entries: [HistoryEntry],
                       pauses: [StreakPause],
                       leave: ClosedRange<String>?,
                       today: Date,
                       todayAmountMl: Double,
                       todayGoalMl: Double,
                       calendar: Calendar) -> StreakStatus {
        let todayStart = calendar.startOfDay(for: today)
        let todayKey = IntakeLog.dayKey(for: today, calendar: calendar)
        var byKey: [String: HistoryEntry] = [:]
        for entry in entries {
            byKey[IntakeLog.dayKey(for: entry.date, calendar: calendar)] = entry
        }
        func isPaused(_ key: String) -> Bool {
            pauses.contains { $0.covers(key) } || (leave?.contains(key) ?? false)
        }
        let recentStart = calendar.date(byAdding: .day, value: -(recentDayCount - 1), to: todayStart) ?? todayStart

        var current = 0
        var best = 0
        var total = 0
        var bank = maxGrace
        var sinceGrant = 0
        var recentMarks: [String: DayMark] = [:]

        func countRegularDay() {
            current += 1
            total += 1
            best = max(best, current)
            sinceGrant += 1
            if sinceGrant == regularDaysPerGrace {
                sinceGrant = 0
                bank = min(maxGrace, bank + 1)
            }
        }

        if var day = entries.map({ calendar.startOfDay(for: $0.date) }).min() {
            while day < todayStart {
                let key = IntakeLog.dayKey(for: day, calendar: calendar)
                let mark: DayMark
                if let entry = byKey[key], isRegular(amountMl: entry.amountMl, goalMl: entry.targetMl) {
                    countRegularDay()
                    mark = .regular
                } else if isPaused(key) {
                    mark = .paused
                } else if current > 0 && bank > 0 {
                    bank -= 1
                    mark = .grace
                } else {
                    // Rupture, ou rien à protéger : nouveau départ, réserve pleine.
                    current = 0
                    sinceGrant = 0
                    bank = maxGrace
                    mark = .missed
                }
                if day >= recentStart { recentMarks[key] = mark }
                guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
                day = next
            }
        }

        let todayState: TodayStreakState
        if isRegular(amountMl: todayAmountMl, goalMl: todayGoalMl) {
            countRegularDay()
            todayState = .regular
        } else if isPaused(todayKey) {
            todayState = .paused
        } else {
            todayState = .inProgress
        }

        var recent: [StreakDay] = []
        for offset in stride(from: recentDayCount - 1, through: 1, by: -1) {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: todayStart) else { continue }
            let key = IntakeLog.dayKey(for: date, calendar: calendar)
            recent.append(StreakDay(dayKey: key, date: date, mark: recentMarks[key] ?? .beforeStart))
        }
        let todayMark: DayMark
        switch todayState {
        case .regular: todayMark = .regular
        case .paused: todayMark = .paused
        case .inProgress: todayMark = .inProgress
        }
        recent.append(StreakDay(dayKey: todayKey, date: todayStart, mark: todayMark))

        return StreakStatus(current: current, best: best, totalRegularDays: total, graceBank: bank,
                            today: todayState,
                            activePause: pauses.first { $0.covers(todayKey) },
                            recentDays: recent)
    }
}

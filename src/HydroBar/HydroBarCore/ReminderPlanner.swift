//
//  ReminderPlanner.swift
//  HydroBar
//
//  Rappels intelligents (roadmap F6). L'ancien système était un intervalle fixe
//  qui se réarmait à chaque ajout : il notifiait à 3 h du matin comme à 15 h,
//  et continuait une fois l'objectif atteint.
//
//  Le planificateur calcule les prochains rappels à partir de la dernière
//  prise, en respectant quatre règles :
//  1. jamais hors de la plage active (celle du repère d'allure) ;
//  2. plus rien aujourd'hui une fois l'objectif atteint ;
//  3. un rappel resté sans réponse éloigne le suivant ;
//  4. en retard sur l'allure, le premier rappel après une prise vient un tiers
//     plus tôt.
//
//  Le nombre de rappels sans réponse se déduit de la dernière prise : recalculer
//  à n'importe quel moment de la journée rend la même suite, sans rien stocker.
//
//  Pur : aucune lecture de Date(), de l'état de l'app ou du système de
//  notifications. Le manager programme les dates qu'il renvoie.
//

import Foundation

enum ReminderPlanner {

    struct Context {
        var now: Date
        /// Dernière prise, ou moment de référence si aucune.
        var lastDrink: Date
        var intervalMinutes: Int
        var activeStartHour: Int
        var activeEndHour: Int
        var goalReachedToday: Bool
        /// En retard à l'heure du rappel resserré (`isBehindAtTightened`), pas
        /// à l'heure du calcul.
        var behindPace: Bool
        /// Fin de la dernière pause (F19), même passée : aucun rappel avant, et
        /// le compte des rappels sans réponse repart d'elle.
        var notBefore: Date?
        /// « Reprendre » pendant une pause : le compte repart d'ici. Rien n'a
        /// sonné à cet instant, contrairement à la fin d'une pause.
        var resumedAt: Date?
        /// Rappel d'après appel (Mac), à venir ou passé : aucun rappel
        /// ordinaire à quelques minutes de lui.
        var afterCall: Date?
        var calendar: Calendar
        /// Règles propres à chaque journée (jours off). `nil` : tous les jours
        /// suivent la plage et l'intervalle ci-dessus.
        var dayRules: ((Date) -> DayRules)?
        /// « S'adapter à mon rythme ». Éteint : intervalle fixe, ni resserré ni
        /// espacé.
        var spacesOut = true

        /// Règles de la journée de `date`.
        func rules(on date: Date) -> DayRules {
            dayRules?(date) ?? DayRules(kind: .work, startHour: activeStartHour, endHour: activeEndHour,
                                        intervalMinutes: intervalMinutes, remindersEnabled: true)
        }
    }

    /// Aucun moment autorisé dans les semaines à venir (rappels coupés tous
    /// les jours off, et des congés devant soi).
    static let never = Date.distantFuture

    /// Plancher du rappel resserré : au-delà, un rappel devient du harcèlement.
    static let minimumAdaptiveIntervalMinutes = 15

    /// Attente après 0, 1, 2… rappels restés sans réponse, en multiples de
    /// l'intervalle ; la dernière vaut pour tous les suivants.
    static let spacing: [Double] = [1, 1.5, 2, 3, 4]

    /// Une attente espacée ne dépasse jamais quatre heures.
    static let maximumGap: TimeInterval = 4 * 3_600

    /// Le temps de raccrocher avant le rappel d'après appel.
    static let afterCallDelay: TimeInterval = 60

    // MARK: - API

    /// Prochains rappels, dans l'ordre, tous postérieurs à `now`.
    static func upcoming(_ context: Context, limit: Int = 6) -> [Date] {
        var result: [Date] = []
        walk(context) { candidate in
            guard result.count < limit else { return false }
            if candidate > context.now, !isNextToAfterCall(candidate, context) { result.append(candidate) }
            return true
        }
        return result
    }

    /// Rappels de la suite déjà passés depuis la dernière prise.
    static func passedCount(_ context: Context) -> Int {
        var count = 0
        walk(context) { candidate in
            guard candidate <= context.now else { return false }
            count += 1
            return true
        }
        return count
    }

    /// Parcourt la suite des rappels depuis la dernière prise, passés compris,
    /// tant que `visit` rend `true`.
    private static func walk(_ context: Context, visit: (Date) -> Bool) {
        var candidate = first(context)
        var unanswered = 0
        // Borne de sécurité : deux journées de pas minimaux, plus la marge.
        for _ in 0..<1_000 {
            guard candidate != never, visit(candidate) else { return }
            // Le rappel de `candidate` est à son tour resté sans réponse.
            let wait = gap(afterUnanswered: unanswered + 1, at: candidate, context)
            let following = place(candidate.addingTimeInterval(wait), context)
            // Un nouveau jour remet le compte à zéro.
            unanswered = context.calendar.isDate(following, inSameDayAs: candidate) ? unanswered + 1 : 0
            candidate = following
        }
    }

    /// Un rappel est-il dû maintenant ? Sert à la pastille du mode Ne pas
    /// déranger, qui remplace la notification.
    static func isDue(_ context: Context) -> Bool {
        // Il faut aussi que maintenant soit un moment autorisé : un rappel
        // échu à 21 h ne doit pas allumer la pastille à 23 h.
        first(context) <= context.now && place(context.now, context) == context.now
    }

    /// Un rappel est-il tombé pendant l'appel commencé à `start` et qui finit
    /// maintenant ? Une prise pendant l'appel y a déjà répondu ; hors des heures
    /// actives, on se tait.
    static func missedDuringCall(startedAt start: Date, _ context: Context) -> Bool {
        guard context.lastDrink < start, place(context.now, context) == context.now else { return false }
        var atStart = context
        atStart.now = start
        return upcoming(atStart, limit: 1).first.map { $0 <= context.now } ?? false
    }

    /// Une prise depuis la fin de l'appel a répondu : le rappel ne compte plus.
    static func unansweredAfterCall(_ context: Context) -> Date? {
        context.afterCall.flatMap { context.lastDrink < $0.addingTimeInterval(-afterCallDelay) ? $0 : nil }
    }

    private static func isNextToAfterCall(_ date: Date, _ context: Context) -> Bool {
        unansweredAfterCall(context).map { abs(date.timeIntervalSince($0)) < ReminderSchedule.lastCallSpacing } ?? false
    }

    /// La prise dont partent les rappels : la plus récente entre la date
    /// enregistrée et le journal. L'app a pu s'arrêter après avoir écrit une
    /// prise, avant d'en noter la date. `nil` : aucune.
    static func lastDrink(stored: Date?, events: [IntakeEvent], now: Date) -> Date? {
        [stored.flatMap { $0 <= now ? $0 : nil }, events.latestIntakeDate(notAfter: now)].compactMap { $0 }.max()
    }

    /// Sera-t-on en retard à l'heure du rappel resserré ? Jugé à cette heure-là :
    /// à l'heure du calcul, un recalcul à 10 h 50 croirait passé un rappel de
    /// 10 h 40 jamais parti, et sauterait celui de 11 h.
    static func isBehindAtTightened(lastDrink: Date, intervalMinutes: Int, currentMl: Double, targetMl: Double,
                                    startHour: Int, endHour: Int, calendar: Calendar) -> Bool {
        let date = lastDrink.addingTimeInterval(tightened(baseInterval(minutes: intervalMinutes)))
        // Demain, le total repart de zéro : rien à rattraper.
        guard calendar.isDate(date, inSameDayAs: lastDrink) else { return false }
        let expected = HydrationPace.expectedFraction(at: date, startHour: startHour, endHour: endHour, calendar: calendar)
        return HydrationPace.deficitMl(currentMl: currentMl, targetMl: targetMl, expectedFraction: expected) != nil
    }

    // MARK: - Calcul

    /// Premier rappel après la dernière prise ; aucun n'est encore resté sans
    /// réponse. Une prise d'avant-hier ou plus (Mac éteint plusieurs jours)
    /// n'impose pas de rejouer toute la période : la suite part du début de la
    /// journée, un point qui ne glisse pas avec l'heure.
    private static func first(_ context: Context) -> Date {
        let date = firstSinceDrink(context)
        guard let resumedAt = context.resumedAt, date <= resumedAt else { return date }
        return place(resumedAt.addingTimeInterval(gap(afterUnanswered: 0, at: resumedAt, context)), context)
    }

    /// Le premier rappel part-il de « Reprendre » plutôt que de la prise ? Le
    /// retard se juge alors à partir de là.
    static func countsFromResume(_ context: Context) -> Bool {
        context.resumedAt.map { firstSinceDrink(context) <= $0 } ?? false
    }

    private static func firstSinceDrink(_ context: Context) -> Date {
        let today = context.calendar.startOfDay(for: context.now)
        let yesterday = DayMath.day(-1, after: today, calendar: context.calendar) ?? today
        guard context.lastDrink >= yesterday else { return place(today, context) }
        return place(context.lastDrink.addingTimeInterval(gap(afterUnanswered: 0, at: context.lastDrink, context)), context)
    }

    /// Attente à partir de `date` (une prise ou un rappel), après `count`
    /// rappels restés sans réponse.
    static func gap(afterUnanswered count: Int, at date: Date, _ context: Context) -> TimeInterval {
        let base = baseInterval(minutes: context.rules(on: date).intervalMinutes)
        guard context.spacesOut else { return base }
        if count == 0, context.behindPace, context.calendar.isDate(date, inSameDayAs: context.now) {
            return tightened(base)
        }
        // Jamais sous l'intervalle choisi, même s'il dépasse quatre heures.
        return max(base, min(base * spacing[min(count, spacing.count - 1)], maximumGap))
    }

    private static func baseInterval(minutes: Int) -> TimeInterval { TimeInterval(max(minutes, 1) * 60) }

    /// Un tiers plus tôt, sans descendre sous 15 min ni dépasser l'intervalle.
    private static func tightened(_ base: TimeInterval) -> TimeInterval {
        min(base, max(base * 2 / 3, TimeInterval(minimumAdaptiveIntervalMinutes * 60)))
    }

    /// Déplace une date candidate vers le premier moment autorisé.
    static func place(_ date: Date, _ context: Context) -> Date {
        var placed = date
        if let notBefore = context.notBefore, placed < notBefore {
            placed = notBefore
        }
        if context.goalReachedToday, context.calendar.isDate(placed, inSameDayAs: context.now),
           let tomorrow = DayMath.day(1, after: context.now, calendar: context.calendar) {
            placed = tomorrow
        }
        return intoActiveHours(placed, context)
    }

    private static func intoActiveHours(_ date: Date, _ context: Context) -> Date {
        let calendar = context.calendar
        var candidate = date
        // Une journée sans rappels renvoie au lendemain : on cherche le premier
        // moment autorisé sur deux mois au plus.
        for _ in 0..<62 {
            let day = calendar.startOfDay(for: candidate)
            let rules = context.rules(on: day)
            guard let nextDay = DayMath.day(1, after: day, calendar: calendar) else { return candidate }
            guard rules.remindersEnabled else {
                candidate = nextDay
                continue
            }
            // Plage invalide (vide ou à cheval sur minuit) : pas de contrainte,
            // comme le repère d'allure qui la refuse lui aussi.
            guard (0..<24).contains(rules.startHour),
                  (1...24).contains(rules.endHour),
                  rules.startHour < rules.endHour
            else { return candidate }

            guard let start = ActiveWindow.wallClock(hour: rules.startHour, on: day, calendar: calendar),
                  let end = ActiveWindow.wallClock(hour: rules.endHour, on: day, calendar: calendar)
            else { return candidate }

            if candidate < start { return start }
            if candidate < end { return candidate }
            candidate = nextDay
        }
        return never
    }
}

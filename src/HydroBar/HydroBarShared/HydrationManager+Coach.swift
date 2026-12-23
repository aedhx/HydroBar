//
//  HydrationManager+Coach.swift
//  HydroBar
//
//  Le coach branché au journal (spec Coach § A2 à A4) : ce qu'il lit, ce que
//  la personne en fait, le déclic et la caféine du jour. Les règles sont dans
//  le Core ; les réglages se lisent dans UserDefaults (`directKeys`).
//

import Foundation

extension HydrationManager {
    private var defaults: UserDefaults { .standard }

    // MARK: - Allumé ou non

    /// Absent : allumé.
    var coachEnabled: Bool { defaults.object(forKey: Coach.enabledKey) as? Bool ?? true }

    func setCoachEnabled(_ on: Bool) {
        objectWillChange.send()
        defaults.set(on, forKey: Coach.enabledKey)
    }

    /// Allumé, et rien ne le fait taire : ni avis médical, ni drapeau reçu
    /// d'un autre appareil, ni pause.
    private func coachMaySpeak(now: Date = Date()) -> Bool {
        coachEnabled && !goalSuggestionsAreOff && !isCoachPaused(now: now)
    }

    /// Une pause de la série ou des congés couvrent ce jour, comme dans la
    /// série : le coach se tait, et reprend après.
    func isCoachPaused(now: Date = Date()) -> Bool {
        let calendar = Calendar.current
        return StreakPauses.active(in: streakPauses, today: now, calendar: calendar) != nil
            || declaredLeave?.contains(DayKey.string(for: now, calendar: calendar)) == true
    }

    // MARK: - Le conseil

    /// Ce que le moteur lit ; `nil` si le coach se tait : le journal n'est même
    /// pas parcouru. Ne pas appeler depuis un `body`.
    func coachInputs(now: Date = Date()) -> Coach.Inputs? {
        guard coachMaySpeak(now: now), !isLogReadOnly else { return nil }
        let calendar = Calendar.current
        let rules = dayRules(on: now)
        let oldest = DayMath.day(-Coach.historyDays, after: now, calendar: calendar) ?? now
        return Coach.Inputs(now: now, window: todayActiveWindow(now), startHour: rules.startHour, endHour: rules.endHour,
                            events: log.events.filter { $0.date >= oldest }, customDrinks: customDrinks, presets: quickPresets,
                            unit: selectedUnit, currentMl: log.total(on: now, calendar: calendar), goalMl: clampedGoal(plannedGoal(on: now)),
                            isEnabled: coachEnabled, isMedical: goalSuggestionsAreOff, isReadOnly: isLogReadOnly,
                            limitsCoffee: isCoffeeChallengeRunning(now: now), log: coachLog, calendar: calendar,
                            challenge: runningChallenge(now: now))
    }

    func coachAdvice(now: Date = Date()) -> CoachAdvice? {
        #if DEBUG
        if let forced = CoachDebug.advice(presets: quickPresets, events: log.events, unit: selectedUnit) {
            return coachMaySpeak(now: now) && coachLog.allows(forced.kind, on: now, calendar: .current) ? forced : nil
        }
        #endif
        return coachInputs(now: now).flatMap(Coach.advice)
    }

    /// Note la quantité proposée (eau) et l'acceptation. Un conseil qui n'est
    /// plus permis (déjà accepté, coach coupé, note de sécurité, objectif
    /// atteint entre-temps) ou une prise refusée par le journal ne note rien.
    /// - Returns: la prise, pour la plaque « Annuler ».
    @discardableResult
    func acceptCoachAdvice(_ advice: CoachAdvice, now: Date = Date()) -> IntakeEvent? {
        guard stillAllows(advice, now: now) else { return nil }
        var event: IntakeEvent?
        if let amount = advice.amountMl {
            event = addWater(amount: amount)
            guard event != nil else { return nil }
        }
        updateCoachLog { $0.noteAccepted(advice.kind, day: DayKey.string(for: now, calendar: .current)) }
        return event
    }

    private func stillAllows(_ advice: CoachAdvice, now: Date) -> Bool {
        guard coachMaySpeak(now: now), !isLogReadOnly, safetyNote == nil,
              coachLog.allows(advice.kind, on: now, calendar: .current) else { return false }
        if let challenge = runningChallenge(now: now),
           Coach.losesDay(of: challenge, advice, todayEvents: log.events(on: now, calendar: .current), now: now) { return false }
        return advice.amountMl == nil
            || !GoalReach.isReached(amountMl: log.total(on: now, calendar: .current), goalMl: clampedGoal(plannedGoal(on: now)))
    }

    func dismissCoachAdvice(_ advice: CoachAdvice, now: Date = Date()) {
        updateCoachLog { $0.noteDismissed(advice.kind, day: DayKey.string(for: now, calendar: .current)) }
    }

    /// Les conseils refusés trois fois de suite.
    var stoppedCoachKinds: [CoachAdviceKind] {
        let log = coachLog
        return CoachAdviceKind.allCases.filter(log.isStopped)
    }

    func resumeCoach(_ kind: CoachAdviceKind) {
        updateCoachLog { $0.resume(kind) }
    }

    private var coachLog: CoachLog { CoachLog.decode(defaults.string(forKey: CoachLog.key) ?? "") }

    private func updateCoachLog(_ change: (inout CoachLog) -> Void) {
        var log = coachLog
        change(&log)
        objectWillChange.send()
        defaults.set(log.encoded(), forKey: CoachLog.key)
    }

    /// Un défi en cours, ou prévu pour demain, limite le café : le coach n'en
    /// propose pas.
    private func isCoffeeChallengeRunning(now: Date) -> Bool {
        guard let id = activeChallenge?.id, id == .coffeeCap || id == .lessAfternoonCoffee else { return false }
        return isChallengeRunning(now: now)
    }

    /// Le défi dont ce jour compte ; `nil` s'il commence demain ou s'il est fini.
    private func runningChallenge(now: Date) -> Coach.RunningChallenge? {
        let calendar = Calendar.current
        guard let active = activeChallenge, let start = active.startDate(calendar: calendar),
              case .running = Challenge.phase(start: start, now: now, calendar: calendar) else { return nil }
        let day = challengeDay(on: now)
        let window = ActiveWindow.resolved(on: now, startHour: day.startHour, endHour: day.endHour, calendar: calendar)
        return Coach.RunningChallenge(id: active.id, today: Challenge.DayContext(
            day: calendar.startOfDay(for: now), window: window, goalMl: day.goalMl, calendar: calendar, customDrinks: customDrinks))
    }

    /// La plaque du popover Mac, relue. Une note de sécurité ou un jalon à
    /// l'écran la fait attendre. Ne pas appeler depuis un `body`.
    /// - Parameter readsSuggestion: relire aussi la touche suggérée (30 jours de
    ///   journal) : à l'ouverture et quand le journal a changé.
    func refreshed(_ plates: PopoverPlateState, isLogOpen: Bool, readsSuggestion: Bool, now: Date? = nil) -> PopoverPlateState {
        // Popover fermé : aucun calcul.
        guard plates.isOpen else { return plates }
        let suggestion = readsSuggestion ? presetOffer() : plates.suggestion.flatMap { $0.isValid(in: quickPresets) ? $0 : nil }
        var next = plates
        next.update(advice: coachAdvice(now: now ?? displayedNow), todayEvents: todayEvents, canOfferCue: canOfferHabitCue,
                    suggestion: suggestion,
                    around: .init(isHeld: safetyNote != nil || (showStreak && milestones.pending != nil), isLogOpen: isLogOpen))
        return next
    }

    // MARK: - Le déclic

    /// La valeur synchronisée, telle quelle.
    var habitCueRaw: String { defaults.string(forKey: HabitCue.key) ?? "" }

    var habitCue: HabitCue? {
        HabitCue.decode(habitCueRaw, localText: defaults.string(forKey: HabitCue.textKey) ?? "")
    }

    /// Un déclic que cette version ne sait pas lire (un moment ajouté depuis) :
    /// il reste en place tant que la personne n'en choisit pas un autre ici.
    var hasUnreadableHabitCue: Bool { !habitCueRaw.isEmpty && habitCue == nil }

    /// « En faire une habitude ? » n'a de sens que sans déclic, coach allumé.
    var canOfferHabitCue: Bool { coachMaySpeak() && habitCueRaw.isEmpty }

    /// « Vos habitudes » : pas d'invitation à boire pour un suivi médical, mais
    /// un déclic déjà choisi reste visible et modifiable.
    var showsHabits: Bool { !goalSuggestionsAreOff || !habitCueRaw.isEmpty }

    /// Le déclic et son texte s'écrivent et s'effacent ensemble. Un déclic
    /// invalide n'efface rien.
    func setHabitCue(_ cue: HabitCue?) {
        let raw = cue?.encoded() ?? ""
        guard cue == nil || !raw.isEmpty else { return }
        objectWillChange.send()
        defaults.set(cue?.encodedText() ?? "", forKey: HabitCue.textKey)
        defaults.set(raw, forKey: HabitCue.key)
    }

    /// - Parameter near: le verre accepté depuis la plaque du coach (`HabitCueDraft`).
    func habitCueDraft(near: Date? = nil) -> HabitCueDraft {
        HabitCueDraft(original: habitCue, near: near, startHour: activeHoursStart, endHour: activeHoursEnd, calendar: .current)
    }

    // MARK: - Caféine

    var todayCaffeine: Caffeine.DayEstimate? {
        Caffeine.estimate(events: todayEvents, custom: customDrinks)
    }
}

#if DEBUG
/// `-HBCoach dip|weak|coffee` : le conseil imposé, à toute heure, jusqu'au
/// geste ; `accept` : le creux, accepté 2 s plus tard ; `open` : puis l'éditeur
/// ouvert depuis la plaque ; `cue` : « En faire une habitude ? » ; `editor` :
/// l'éditeur du déclic. `coffees` : six cafés aujourd'hui (captures et recette) ;
/// `stopped` : le creux arrêté par trois refus, à rallumer dans les réglages.
/// Rien en Release.
enum CoachDebug {
    static var mode: String? { UserDefaults.standard.string(forKey: "HBCoach") }

    static func advice(presets: [QuickPreset], events: [IntakeEvent], unit: AppUnit) -> CoachAdvice? {
        let detail: CoachAdvice.Detail
        switch mode {
        case "dip", "accept", "open": detail = .dip(startHour: 14, endHour: 17)
        case "weak": detail = .weakDay(weekday: Calendar.current.component(.weekday, from: Date()))
        case "coffee": return CoachAdvice(detail: .coffee, amountMl: nil)
        default: return nil
        }
        return CoachAdvice(detail: detail, amountMl: Coach.usualAmountMl(events: events, presets: presets, unit: unit))
    }

    static func addCoffees(to log: inout IntakeLog, now: Date) {
        guard mode == "coffees" else { return }
        guard let coffee = DrinkCatalog.builtIns.first(where: { $0.id == "coffee" }) else { return }
        for index in 1...6 {
            log.add(HydrationStore.makeEvent(amountMl: 200, date: now.addingTimeInterval(Double(-index * 600)), drink: coffee))
        }
    }

    /// `stopped` : le creux refusé trois fois de suite, comme après 14 jours.
    static func startingLog(mode: String, now: Date, calendar: Calendar = .current) -> CoachLog {
        var log = CoachLog()
        guard mode == "stopped" else { return log }
        for weeks in (1...CoachLog.refusalsToStop).reversed() {
            guard let day = DayMath.day(-weeks * (CoachLog.daysAfterRefusal + 1), after: now, calendar: calendar) else { continue }
            log.noteDismissed(.dip, day: DayKey.string(for: day, calendar: calendar))
        }
        return log
    }

    /// Au lancement : un geste d'un essai précédent ne cache pas le suivant.
    static func resetIfRequested() {
        guard let mode else { return }
        let log = startingLog(mode: mode, now: Date())
        if log == CoachLog() {
            UserDefaults.standard.removeObject(forKey: CoachLog.key)
        } else {
            UserDefaults.standard.set(log.encoded(), forKey: CoachLog.key)
        }
    }
}
#endif

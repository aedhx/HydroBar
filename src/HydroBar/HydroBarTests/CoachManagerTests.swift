//
//  CoachManagerTests.swift
//  HydroBarTests
//
//  Le coach branché au journal (spec Coach § A2 à A4) : accepter, refuser,
//  annuler, l'éteindre ; le déclic et ses deux clés ; la caféine du jour. Le
//  manager lit UserDefaults.standard : clés et journal sont rétablis.
//

import Combine
import Foundation
import Testing
@testable import HydroBar

private let calendar = Calendar.current

/// 12 juin 2030 : loin de toute prise réelle, à l'heure de l'horloge.
private func at(_ back: Int, _ hour: Int, _ minute: Int = 0) -> Date {
    calendar.date(from: DateComponents(year: 2030, month: 6, day: 12 - back, hour: hour, minute: minute))!
}

/// 28 jours d'un verre de 200 ml par heure, rien de 14 h à 17 h ; ce matin aussi.
private func dipLog() -> IntakeLog {
    var log = IntakeLog()
    for back in 0...28 {
        for hour in 8..<22 where !(14..<17).contains(hour) && (back > 0 || hour < 11) {
            log.add(IntakeEvent(date: at(back, hour, 10), amountMl: 200))
        }
    }
    return log
}

@MainActor
private func withCoach(_ log: IntakeLog = dipLog(), _ body: (HydrationManager, UserDefaults) throws -> Void) rethrows {
    precondition(TestIsolation.home != nil, "Écrirait dans les vrais réglages")
    let manager = HydrationManager.shared, defaults = UserDefaults.standard
    let keys = [Coach.enabledKey, CoachLog.key, HabitCue.key, HabitCue.textKey, ActiveChallenge.key, GoalBonusState.key, HydrationManager.safetyDismissedKey,
                UsageReasonStore.reasonKey, UsageReasonStore.suggestionsOffKey, DeviceOnlyKeys.usageReasonMedical, UsageReasonStore.askedKey,
                StreakPauseStore.key]
    let saved = keys.map { ($0, defaults.object(forKey: $0)) }
    let savedLog = manager.journal.log
    let hours = (manager.activeHoursStart, manager.activeHoursEnd), plan = manager.dayPlanRaw, goal = manager.storedTargetMl
    defer {
        for (key, value) in saved { defaults.set(value, forKey: key) }
        (manager.activeHoursStart, manager.activeHoursEnd) = hours
        manager.dayPlanRaw = plan
        manager.storedTargetMl = goal
        manager.journal.replaceLog(savedLog, persist: true)
        manager.publishJournal()
    }
    for key in keys { defaults.removeObject(forKey: key) }
    (manager.activeHoursStart, manager.activeHoursEnd) = (8, 22)
    manager.dayPlanRaw = ""
    manager.storedTargetMl = 2000
    manager.journal.replaceLog(log, persist: false)
    manager.publishJournal()
    try body(manager, defaults)
}

private let now = at(0, 14, 30)

@Suite(.serialized) @MainActor struct CoachManagerTests {
    // MARK: Le conseil

    @Test func theQuietStretchComesFromTheJournal() {
        withCoach { manager, _ in
            #expect(manager.coachAdvice(now: now) == CoachAdvice(detail: .dip(startHour: 14, endHour: 17), amountMl: 200))
            #expect(manager.coachAdvice(now: at(0, 13)) == nil)
        }
    }

    @Test func acceptingLogsOneGlassOfTheAnnouncedAmount() throws {
        try withCoach { manager, defaults in
            let advice = try #require(manager.coachAdvice(now: now))
            let before = manager.log.events.count
            let event = try #require(manager.acceptCoachAdvice(advice, now: now))
            #expect(event.amountMl == advice.amountMl)
            #expect(event.drinkID == nil || event.drinkID == DrinkCatalog.waterID)
            #expect(manager.log.events.count == before + 1)
            #expect(manager.coachAdvice(now: now) == nil)
            // Deux touchers de suite : une seule prise.
            #expect(manager.acceptCoachAdvice(advice, now: now) == nil)
            #expect(manager.log.events.count == before + 1)

            // Annuler la prise ne ramène pas le conseil le jour même.
            manager.removeEvent(id: event.id)
            #expect(manager.log.events.count == before)
            #expect(manager.coachAdvice(now: now) == nil)
            // Témoin : sans la mémoire de l'acceptation, il reviendrait.
            defaults.removeObject(forKey: CoachLog.key)
            #expect(manager.coachAdvice(now: now) != nil)
        }
    }

    @Test func refusingLogsNothingAndSilencesTheDay() throws {
        try withCoach { manager, _ in
            let advice = try #require(manager.coachAdvice(now: now))
            let before = manager.log
            manager.dismissCoachAdvice(advice, now: now)
            #expect(manager.log == before)
            #expect(manager.coachAdvice(now: now) == nil)
            #expect(manager.stoppedCoachKinds.isEmpty)
        }
    }

    /// Le popover du Mac : le conseil se montre, attend qu'un jalon soit fermé, et se tait une fois refusé.
    @Test func thePopoverPlateFollowsTheCoach() throws {
        try withCoach { manager, _ in
            let advice = try #require(manager.coachAdvice(now: now))
            let showsStreak = manager.showStreak
            defer {
                manager.showStreak = showsStreak
                manager.publishJournal()
            }
            manager.milestones.force(.days7)
            // Série masquée : le bandeau du jalon n'est pas à l'écran.
            manager.showStreak = false
            func refreshed(_ plates: PopoverPlateState) -> PopoverPlateState {
                manager.refreshed(plates, isLogOpen: false, readsSuggestion: true, now: now)
            }
            var plates = PopoverPlateState()
            // Popover fermé : rien n'est lu.
            #expect(refreshed(plates) == plates)
            plates.opened()
            plates = refreshed(plates)
            #expect(plates.content == .coach(.advice(advice)))
            manager.showStreak = true
            #expect(refreshed(plates).content == nil)
            manager.showStreak = false

            manager.dismissCoachAdvice(advice, now: now)
            plates.dismissed()
            #expect(refreshed(plates).content == nil)
            plates.closed()
            #expect(refreshed(plates) == plates)
        }
    }

    /// La touche suggérée lit 30 jours : une fois à l'ouverture, puis quand le journal change.
    @Test func theSuggestedKeyIsReadOnlyWhenAsked() throws {
        let presets = HydrationManager.shared.storedQuickPresets, dismissed = HydrationManager.shared.dismissedSuggestionsRaw
        defer {
            HydrationManager.shared.quickPresets = presets
            HydrationManager.shared.dismissedSuggestionsRaw = dismissed
        }
        var log = IntakeLog()
        for index in 1...6 { log.add(IntakeEvent(date: Date().addingTimeInterval(Double(-index * 86_400)), amountMl: 330)) }
        try withCoach(log) { manager, _ in
            manager.setCoachEnabled(false)
            manager.dismissedSuggestionsRaw = ""
            manager.quickPresets = [.water(200), .water(250), .water(500)]
            let offer = try #require(manager.presetOffer())
            #expect(offer.preset == .water(330))
            var plates = PopoverPlateState()
            plates.opened()
            func read(_ reads: Bool) -> PresetOffer? {
                manager.refreshed(plates, isLogOpen: false, readsSuggestion: reads, now: Date()).suggestion
            }
            #expect(read(false) == nil)
            #expect(read(true) == offer)
            plates = manager.refreshed(plates, isLogOpen: false, readsSuggestion: true, now: Date())
            // Le journal vidé sans relire : la plaque lue reste ; une touche changée l'emporte.
            manager.journal.replaceLog(IntakeLog(), persist: false)
            manager.publishJournal()
            #expect(read(false) == offer)
            #expect(read(true) == nil)
            manager.quickPresets = [.water(200), .water(250), .water(750)]
            #expect(read(false) == nil)
            manager.accept(offer)
            #expect(manager.quickPresets == [.water(200), .water(250), .water(750)])

            manager.quickPresets = [.water(200), .water(250), .water(500)]
            manager.accept(offer)
            #expect(manager.quickPresets.contains(.water(330)))
            #expect(!manager.quickPresets.contains(offer.replaced))
            manager.dismissSuggestion(of: offer.preset)
            #expect(manager.dismissedSuggestionsRaw == "water:330")
        }
    }

    #if DEBUG
    /// `-HBCoach stopped` : trois refus sans attendre 14 jours ; « Rallumer » le ramène.
    @Test func theStoppedModeStartsWithARefusedAdvice() {
        var log = CoachDebug.startingLog(mode: "stopped", now: now)
        #expect(CoachAdviceKind.allCases.filter(log.isStopped) == [.dip])
        #expect(log.allows(.coffee, on: now, calendar: calendar))
        log.resume(.dip)
        #expect(log.allows(.dip, on: now, calendar: calendar))
        #expect(CoachDebug.startingLog(mode: "dip", now: now) == CoachLog())
    }
    #endif

    /// Le café n'a rien à noter : « Compris » ne touche pas au journal.
    @Test func gotItLogsNoDrink() {
        withCoach { manager, defaults in
            let before = manager.log
            #expect(manager.acceptCoachAdvice(CoachAdvice(detail: .coffee, amountMl: nil), now: now) == nil)
            #expect(manager.log == before)
            #expect(defaults.string(forKey: CoachLog.key)?.contains("coffee") == true)
        }
    }

    /// Une prise refusée par le journal n'est pas un conseil accepté.
    @Test func aReadOnlyJournalNotesNothing() throws {
        try withCoach { manager, defaults in
            let advice = try #require(manager.coachAdvice(now: now))
            manager.journal.markUnavailable()
            #expect(manager.coachAdvice(now: now) == nil)
            #expect(manager.acceptCoachAdvice(advice, now: now) == nil)
            #expect(defaults.string(forKey: CoachLog.key) == nil)
        }
    }

    /// Entre l'affichage et le toucher, tout peut changer : rien ne s'ajoute.
    @Test func acceptingChecksAgainThatTheCoachMaySpeak() throws {
        func refuses(_ log: IntakeLog = dipLog(), _ change: (HydrationManager, UserDefaults) -> Void) {
            withCoach(log) { manager, defaults in
                let advice = CoachAdvice(detail: .dip(startHour: 14, endHour: 17), amountMl: 200)
                change(manager, defaults)
                let before = manager.log.events.count
                #expect(manager.acceptCoachAdvice(advice, now: now) == nil)
                #expect(manager.log.events.count == before)
                #expect(defaults.string(forKey: CoachLog.key) == nil)
            }
        }
        refuses { manager, _ in manager.setCoachEnabled(false) }
        refuses { _, defaults in defaults.set(true, forKey: UsageReasonStore.suggestionsOffKey) }
        // Objectif atteint entre-temps.
        refuses { manager, _ in manager.storedTargetMl = 600 }
        // La note de sécurité du jour réel.
        var fast = dipLog()
        for _ in 0..<8 { fast.add(IntakeEvent(date: Date(), amountMl: 500)) }
        refuses(fast) { manager, defaults in
            defaults.removeObject(forKey: HydrationManager.safetyDismissedKey)
            #expect(manager.safetyNote != nil)
        }
    }

    // MARK: Éteint

    @Test func missingMeansOn() {
        withCoach { manager, defaults in
            #expect(manager.coachEnabled)
            manager.setCoachEnabled(false)
            #expect(!manager.coachEnabled)
            #expect(defaults.object(forKey: Coach.enabledKey) as? Bool == false)
            manager.setCoachEnabled(true)
            #expect(manager.coachEnabled)
        }
    }

    /// Rien n'est même rassemblé pour le moteur.
    @Test func turnedOffNothingIsComputed() {
        withCoach { manager, defaults in
            #expect(manager.coachInputs(now: now) != nil)
            manager.setCoachEnabled(false)
            #expect(manager.coachInputs(now: now) == nil)
            #expect(manager.coachAdvice(now: now) == nil)
            manager.setCoachEnabled(true)
            // Le drapeau reçu d'un autre appareil, sans la raison.
            defaults.set(true, forKey: UsageReasonStore.suggestionsOffKey)
            #expect(manager.coachInputs(now: now) == nil)
            #expect(!manager.canOfferHabitCue)
        }
    }

    @Test func aCoffeeChallengeReachesTheEngine() {
        withCoach { manager, defaults in
            #expect(manager.coachInputs(now: now)?.limitsCoffee == false)
            for (id, expected) in [(ChallengeID.coffeeCap, true), (.lessAfternoonCoffee, true), (.spread, false)] {
                defaults.set(ActiveChallenge(id: id, start: at(1, 0), calendar: calendar).encoded(), forKey: ActiveChallenge.key)
                #expect(manager.coachInputs(now: now)?.limitsCoffee == expected, "\(id)")
            }
            // La semaine finie, le défi ne limite plus rien.
            defaults.set(ActiveChallenge(id: .coffeeCap, start: at(9, 0), calendar: calendar).encoded(), forKey: ActiveChallenge.key)
            #expect(manager.coachInputs(now: now)?.limitsCoffee == false)
        }
    }

    /// Le défi du soir arrive au moteur le jour où il court, pas la veille ; et
    /// l'accepter revérifie : l'heure a pu passer depuis l'affichage.
    @Test func theRunningChallengeReachesTheEngine() {
        var log = IntakeLog()
        log.add(IntakeEvent(date: at(0, 12), amountMl: 300))
        withCoach(log) { manager, defaults in
            func start(_ day: Date) {
                defaults.set(ActiveChallenge(id: .noEveningCatchUp, start: day, calendar: calendar).encoded(), forKey: ActiveChallenge.key)
            }
            #expect(manager.coachInputs(now: now)?.challenge == nil)
            start(at(-1, 0))
            #expect(manager.coachInputs(now: now)?.challenge == nil)
            start(at(1, 0))
            #expect(manager.coachInputs(now: now)?.challenge?.id == .noEveningCatchUp)
            let glass = CoachAdvice(detail: .dip(startHour: 18, endHour: 20), amountMl: 200)
            #expect(manager.acceptCoachAdvice(glass, now: at(0, 18, 30)) == nil)
            #expect(manager.log.events.count == 1)
        }
    }

    /// Pause de la série ou congé : le coach se tait, puis reprend.
    @Test func aPauseOrALeaveSilencesTheCoach() throws {
        try withCoach { manager, defaults in
            let advice = try #require(manager.coachAdvice(now: now))
            func pause(_ from: Int, _ to: Int) {
                let key = { (back: Int) in IntakeLog.dayKey(for: at(back, 12), calendar: calendar) }
                StreakPauseStore(defaults: defaults).save([StreakPause(id: UUID(), startDay: key(from), endDay: key(to), reason: .rest)])
            }
            pause(1, 0)
            #expect(manager.isCoachPaused(now: now))
            #expect(manager.coachInputs(now: now) == nil)
            #expect(manager.coachAdvice(now: now) == nil)
            #expect(manager.acceptCoachAdvice(advice, now: now) == nil)
            // Allumé quand même : le réglage ne bouge pas.
            #expect(manager.coachEnabled)
            pause(3, 1)
            #expect(!manager.isCoachPaused(now: now))
            #expect(manager.coachAdvice(now: now) == advice)

            defaults.removeObject(forKey: StreakPauseStore.key)
            var plan = DayPlan()
            plan.enabled = true
            plan.offWeekdays = []
            (plan.offStartHour, plan.offEndHour) = (8, 22)
            plan.setLeave(from: at(0, 12), to: at(-2, 12), calendar: calendar)
            manager.dayPlan = plan
            #expect(manager.isCoachPaused(now: now))
            #expect(manager.coachAdvice(now: now) == nil)
            #expect(!manager.isCoachPaused(now: at(1, 14, 30)))
            // Le plan des jours éteint, ses congés ne comptent plus.
            plan.enabled = false
            manager.dayPlan = plan
            #expect(!manager.isCoachPaused(now: now))
        }
    }

    #if DEBUG
    /// Un conseil imposé pour un essai se tait comme un vrai.
    @Test func aForcedAdviceObeysTheMedicalAnswer() {
        withCoach { manager, defaults in
            defaults.set("dip", forKey: "HBCoach")
            defer { defaults.removeObject(forKey: "HBCoach") }
            #expect(manager.coachAdvice(now: now)?.kind == .dip)
            manager.setUsageReason(.medical)
            #expect(manager.coachAdvice(now: now) == nil)
        }
    }
    #endif

    @Test func aStoppedAdviceCanBeTurnedBackOn() {
        withCoach { manager, _ in
            let advice = CoachAdvice(detail: .dip(startHour: 14, endHour: 17), amountMl: 200)
            for back in [21, 14, 7] { manager.dismissCoachAdvice(advice, now: at(back, 14)) }
            #expect(manager.stoppedCoachKinds == [.dip])
            #expect(manager.coachAdvice(now: now) == nil)
            manager.resumeCoach(.dip)
            #expect(manager.stoppedCoachKinds.isEmpty)
            #expect(manager.coachAdvice(now: now) == advice)
        }
    }

    // MARK: Le déclic

    @Test func theCueAndItsTextAreWrittenAndErasedTogether() {
        withCoach { manager, defaults in
            #expect(manager.habitCue == nil)
            #expect(manager.canOfferHabitCue)
            let cue = HabitCue(moment: .custom, text: "je nourris le chat", minuteOfDay: 510, startDay: "2030-06-12")
            manager.setHabitCue(cue)
            #expect(manager.habitCue == cue)
            #expect(defaults.string(forKey: HabitCue.key)?.contains("chat") == false)
            #expect(defaults.string(forKey: HabitCue.textKey)?.contains("chat") == true)
            #expect(!manager.canOfferHabitCue)

            let morning = HabitCue(moment: .wakeUp, text: nil, minuteOfDay: 480, startDay: "2030-06-12")
            manager.setHabitCue(morning)
            #expect(manager.habitCue == morning)
            #expect(defaults.string(forKey: HabitCue.textKey)?.contains("chat") != true)

            manager.setHabitCue(cue)
            manager.setHabitCue(nil)
            #expect(manager.habitCue == nil)
            #expect((defaults.string(forKey: HabitCue.key) ?? "").isEmpty)
            #expect((defaults.string(forKey: HabitCue.textKey) ?? "").isEmpty)
        }
    }

    /// Un « Autre » sans texte s'encoderait en vide, et s'effacerait partout.
    @Test func anInvalidCueErasesNothing() {
        withCoach { manager, _ in
            let morning = HabitCue(moment: .wakeUp, text: nil, minuteOfDay: 480, startDay: "2030-06-12")
            manager.setHabitCue(morning)
            manager.setHabitCue(HabitCue(moment: .custom, text: " ", minuteOfDay: 600, startDay: "2030-06-12"))
            #expect(manager.habitCue == morning)
        }
    }

    /// Le moment d'une version plus récente : gardé tel quel, dit, et rien d'autre n'est proposé.
    @Test func aCueFromANewerVersionIsKept() {
        withCoach { manager, defaults in
            let raw = #"{"minuteOfDay":600,"moment":"nap","startDay":"2030-06-01"}"#
            defaults.set(raw, forKey: HabitCue.key)
            #expect(manager.habitCue == nil)
            #expect(manager.hasUnreadableHabitCue)
            #expect(!manager.canOfferHabitCue)
            #expect(defaults.string(forKey: HabitCue.key) == raw)
        }
    }

    // MARK: Caféine

    @Test func caffeineCountsTodayOnly() {
        withCoach(IntakeLog()) { manager, _ in
            #expect(manager.todayCaffeine == nil)
            let coffee = manager.drink(withID: "coffee")
            manager.journal.replaceLog(IntakeLog(events: [
                HydrationStore.makeEvent(amountMl: 200, date: Date(), drink: coffee),
                HydrationStore.makeEvent(amountMl: 200, date: Date().addingTimeInterval(-2 * 86_400), drink: coffee),
            ]), persist: false)
            manager.publishJournal()
            #expect(manager.todayCaffeine == Caffeine.DayEstimate(mg: 90, includesTea: false))
        }
    }

    /// Le coach suit la minute que le manager publie déjà : sans elle, un
    /// conseil n'arriverait qu'au prochain geste.
    @Test func theMinuteTimerPublishes() {
        withCoach { manager, _ in
            var count = 0
            let watch = manager.objectWillChange.sink { count += 1 }
            manager.checkReminderStatus()
            #expect(count > 0)
            watch.cancel()
        }
    }
}

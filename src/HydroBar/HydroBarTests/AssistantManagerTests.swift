//
//  AssistantManagerTests.swift
//  HydroBarTests
//
//  « Demander » branché au journal : le contexte d'une question, les chiffres
//  du journal réel, et la prise ajoutée après « Ajouter ». Le manager lit
//  UserDefaults.standard : clés et journal sont rétablis.
//

import Foundation
import Testing
@testable import HydroBar

private typealias Proposal = DrinkPhraseParser.Proposal

@MainActor
private func withJournal(_ log: IntakeLog = IntakeLog(), _ body: (HydrationManager, UserDefaults) throws -> Void) rethrows {
    precondition(TestIsolation.home != nil, "Écrirait dans les vrais réglages")
    let manager = HydrationManager.shared, defaults = UserDefaults.standard
    let keys = [HydrationManager.safetyDismissedKey, UsageReasonStore.reasonKey, UsageReasonStore.suggestionsOffKey,
                DeviceOnlyKeys.usageReasonMedical, GoalBonusState.key]
    let saved = keys.map { ($0, defaults.object(forKey: $0)) }
    let savedLog = manager.journal.log
    let (plan, goal, unit) = (manager.dayPlanRaw, manager.storedTargetMl, manager.selectedUnit)
    defer {
        for (key, value) in saved { defaults.set(value, forKey: key) }
        manager.dayPlanRaw = plan
        manager.storedTargetMl = goal
        manager.selectedUnit = unit
        manager.journal.replaceLog(savedLog, persist: true)
        manager.publishJournal()
    }
    for key in keys { defaults.removeObject(forKey: key) }
    manager.dayPlanRaw = ""
    manager.storedTargetMl = 2000
    manager.journal.replaceLog(log, persist: false)
    manager.publishJournal()
    try body(manager, defaults)
}

@Suite(.serialized) @MainActor struct AssistantManagerTests {
    private static func proposal(_ ml: Double, _ drinkID: String = "water", at date: Date = Date()) -> Proposal {
        Proposal(ml: ml, drinkID: drinkID, date: date, isEstimated: false)
    }

    private static func yesterday() throws -> Date {
        let day = try #require(DayMath.day(-1, after: Date(), calendar: .current))
        return try #require(Calendar.current.date(bySettingHour: 12, minute: 30, second: 0, of: day))
    }

    // MARK: Les chiffres

    @Test func figuresComeFromTheJournalAndTheSettings() throws {
        let now = Date(), yesterday = try Self.yesterday()
        let log = IntakeLog(events: [IntakeEvent(date: yesterday, amountMl: 700), IntakeEvent(date: now, amountMl: 300)])
        withJournal(log) { manager, _ in
            manager.selectedUnit = .cl
            let figures = manager.assistantFigures(now: now)
            #expect(figures == AssistantFigures(log: log, now: now, calendar: .current, goalMl: 2000, streakDays: manager.currentStreak,
                                                unit: .cl, locale: .current))
            #expect(figures.today == AppUnit.cl.format(ml: 300))
            #expect(figures.goal == AppUnit.cl.format(ml: 2000))
            let totals = Dashboard.snapshot(log: manager.log, query: DashboardQuery(period: .week), now: now, calendar: .current,
                                            defaultGoalMl: manager.targetMl).totals
            #expect(figures.dailyAverage == AppUnit.cl.format(ml: totals.averageDailyMl))
            #expect(figures.averageDays == totals.eligibleDays)
        }
    }

    @Test func anEmptyJournalHasNoAverage() {
        withJournal { manager, _ in
            #expect(manager.assistantFigures().averageDays == 0)
        }
    }

    // MARK: Le contexte

    @Test func theContextFollowsTheMedicalChoiceAndTheJournal() {
        withJournal { manager, defaults in
            var context = manager.assistantContext()
            #expect(!context.isMedical && !context.suggestionsOff && !context.isReadOnly)
            #expect(!context.language.isEmpty)
            #expect(context.parser.presets == manager.quickPresets)
            // Le drapeau d'un autre appareil : la raison n'est pas connue ici.
            defaults.set(true, forKey: UsageReasonStore.suggestionsOffKey)
            context = manager.assistantContext()
            #expect(!context.isMedical && context.suggestionsOff)
            manager.journal.markUnavailable()
            #expect(manager.assistantContext().isReadOnly)
        }
    }

    @Test func archivedDrinksAreNotRecognized() throws {
        try withJournal { manager, _ in
            let drink = DrinkKind(id: "zorbade", name: "Zorbade", symbol: "drop.fill", tint: 0, factor: 1, archived: false, modifiedAt: Date())
            let saved = try #require(manager.saveCustomDrink(drink))
            #expect(manager.assistantContext().parser.customDrinks.map(\.id) == [saved.id])
            manager.archiveCustomDrink(id: saved.id)
            #expect(manager.assistantContext().parser.customDrinks.isEmpty)
        }
    }

    // MARK: « Ajouter »

    @Test func aDrinkOfTheMomentIsAddedAndUndone() throws {
        try withJournal { manager, _ in
            let event = try #require(manager.addProposal(Self.proposal(250, "coffee")))
            #expect(event.amountMl == 250)
            #expect(event.drinkID == "coffee")
            #expect(manager.log.events.map(\.id) == [event.id])
            #expect(manager.undo())
            #expect(manager.log.events.isEmpty)
        }
    }

    @Test func aDrinkOfYesterdayKeepsItsTimeAndIsUndone() throws {
        let yesterday = try Self.yesterday()
        try withJournal { manager, _ in
            let event = try #require(manager.addProposal(Self.proposal(330, "juice", at: yesterday)))
            #expect(event.date == yesterday)
            #expect(event.drinkID == "juice")
            #expect(manager.todayEvents.isEmpty)
            #expect(manager.undo())
            #expect(manager.log.events.isEmpty)
        }
    }

    @Test func drinkingTooFastShowsTheSafetyNote() {
        withJournal { manager, _ in
            manager.addProposal(Self.proposal(600))
            #expect(manager.safetyNote == nil)
            manager.addProposal(Self.proposal(600))
            #expect(manager.safetyNote == .fastIntake)
        }
    }

    @Test func nothingIsAddedOutOfBoundsOrReadOnly() {
        withJournal { manager, _ in
            for ml in [0, -200, 5_001, .nan, .infinity] { #expect(manager.addProposal(Self.proposal(ml)) == nil) }
            #expect(manager.log.events.isEmpty)
            manager.journal.markUnavailable()
            #expect(manager.addProposal(Self.proposal(250)) == nil)
            #expect(manager.addProposal(Self.proposal(250, at: Date().addingTimeInterval(-7_200))) == nil)
        }
    }
}

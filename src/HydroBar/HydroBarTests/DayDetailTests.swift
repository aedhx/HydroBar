//
//  DayDetailTests.swift
//  HydroBarTests
//
//  Détail d'un jour (spec § 3.4) : prises triées, boissons résolues jusqu'à
//  « Boisson inconnue », objectif de l'époque, formulaire limité au jour,
//  ajout, suppression et annulation par HydrationStore, lecture seule.
//

import Testing
import Foundation
import Combine
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

/// Mardi 15 septembre 2026, 18 h, en UTC.
private let now = utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 18))!

private func day(_ back: Int) -> Date {
    utc.date(byAdding: .day, value: -back, to: utc.startOfDay(for: now))!
}

private func at(_ back: Int, _ hour: Int) -> Date {
    utc.date(byAdding: .hour, value: hour, to: day(back))!
}

@Test func dayDetailListsTheDayInTimeOrder() {
    let kombucha = DrinkKind(id: "K", name: "Kombucha", symbol: "leaf.fill", tint: DrinkPalette.violet,
                             factor: 0.9, archived: true, modifiedAt: .distantPast)
    var log = IntakeLog(events: [
        IntakeEvent(date: at(2, 15), amountMl: 300, drinkID: "coffee", factor: 0.8),
        IntakeEvent(date: at(2, 9), amountMl: 500),
        IntakeEvent(date: at(2, 20), amountMl: 250, drinkID: "from-the-future", factor: 1),
        IntakeEvent(date: at(2, 12), amountMl: 330, drinkID: "K", factor: 0.9),
        IntakeEvent(date: at(1, 9), amountMl: 999),
        IntakeEvent(date: day(2).addingTimeInterval(-1), amountMl: 999),
    ], customDrinks: [kombucha])
    let removed = IntakeEvent(date: at(2, 10), amountMl: 777)
    log.add(removed)
    log.remove(id: removed.id, at: now)

    let detail = DayDetail.make(log: log, day: at(2, 17), calendar: utc, defaultGoalMl: 2000)
    #expect(detail.day == day(2))
    #expect(detail.entries.map(\.event.amountMl) == [500, 330, 300, 250])
    #expect(detail.entries.map(\.drink.id) == ["water", "K", "coffee", "from-the-future"])
    // Une boisson perso archivée garde son nom dans l'historique.
    #expect(detail.entries[1].drink.name == "Kombucha")
    #expect(DrinkCatalog.isUnknown(detail.entries[3].drink, custom: log.customDrinks))
    #expect(detail.volumeMl == 1380)
    #expect(abs(detail.hydratedMl - (500 + 297 + 240 + 250)) < 0.001)
}

@Test func dayDetailFallsBackToAnUnknownDrink() {
    let unknown = DrinkCatalog.resolveShowingUnknown("from-the-future", custom: [])
    #expect(unknown.id == "from-the-future")
    #expect(unknown.symbol == DrinkCatalog.unknownSymbol)
    #expect(unknown.archived)
    #expect(!unknown.name.isEmpty)
    #expect(DrinkCatalog.displayName(unknown) == unknown.name)
    #expect(DrinkCatalog.isUnknown(unknown, custom: []))
    #expect(DrinkCatalog.resolveShowingUnknown(nil, custom: []) == DrinkCatalog.water)
    #expect(DrinkCatalog.resolveShowingUnknown("tea", custom: []).id == "tea")
    #expect(!DrinkCatalog.isUnknown(DrinkCatalog.water, custom: []))
    // Le repli historique ne change pas : formulaire, presets et widget gardent l'eau.
    #expect(DrinkCatalog.resolve("from-the-future", custom: []) == DrinkCatalog.water)
}

@Test func dayDetailKeepsTheGoalOfThatDay() {
    var log = IntakeLog(events: [IntakeEvent(date: at(3, 10), amountMl: 1600)])
    log.setGoal(1500, on: day(3), calendar: utc, setAt: DayGoal.unknownDate)
    let noted = DayDetail.make(log: log, day: day(3), calendar: utc, defaultGoalMl: 2500)
    #expect(noted.goalMl == 1500)
    #expect(noted.hasRecordedGoal)
    #expect(noted.reachedGoal)
    let unnoted = DayDetail.make(log: log, day: day(4), calendar: utc, defaultGoalMl: 2500)
    #expect(unnoted.goalMl == 2500)
    #expect(!unnoted.hasRecordedGoal)
    #expect(unnoted.entries.isEmpty)
    #expect(unnoted.progress == 0)
}

@Test func dayDetailFormStaysWithinTheDay() throws {
    let past = try #require(DayDetail.allowedDates(for: at(3, 15), now: now, calendar: utc))
    #expect(past.lowerBound == day(3))
    #expect(past.upperBound == day(2).addingTimeInterval(-1))
    #expect(DayDetail.defaultEntryDate(for: day(3), now: now, calendar: utc) == at(3, 12))
    // Aujourd'hui : jusqu'à maintenant, et maintenant par défaut (recette :
    // c'est le chemin du café ajouté depuis le journal de l'iPhone).
    let today = try #require(DayDetail.allowedDates(for: now, now: now, calendar: utc))
    #expect(today == day(0)...now)
    #expect(DayDetail.defaultEntryDate(for: day(0), now: now, calendar: utc) == now)
    let justAfterMidnight = day(0).addingTimeInterval(20 * 60)
    #expect(DayDetail.defaultEntryDate(for: day(0), now: justAfterMidnight, calendar: utc) == justAfterMidnight)
    // Demain : rien à ajouter.
    #expect(DayDetail.allowedDates(for: day(-1), now: now, calendar: utc) == nil)
}

@Test func dayDetailAddsToAPastDayWithItsOwnGoal() throws {
    var log = IntakeLog()
    log.setGoal(1500, on: day(3), calendar: utc, setAt: DayGoal.unknownDate)
    let store = HydrationStore(log: log, calendar: utc, now: { now })
    let range = try #require(DayDetail.allowedDates(for: day(3), now: now, calendar: utc))
    #expect(store.addPast(amountMl: 400, at: range.upperBound, goalMl: 2500) != nil)
    #expect(store.addPast(amountMl: 300, at: at(4, 12), goalMl: 2500) != nil)
    let detail = DayDetail.make(log: store.log, day: day(3), calendar: utc, defaultGoalMl: 2500)
    #expect(detail.entries.map(\.event.amountMl) == [400])
    // L'objectif de l'époque reste ; un jour sans objectif noté prend celui donné.
    #expect(detail.goalMl == 1500)
    #expect(store.log.goal(on: day(4), calendar: utc) == 2500)
    #expect(store.addPast(amountMl: 300, at: now.addingTimeInterval(60), goalMl: 2500) == nil)
}

@Test func dayDetailRemovesAPastDrinkAndUndoes() {
    let old = IntakeEvent(date: at(5, 9), amountMl: 500)
    let store = HydrationStore(log: IntakeLog(events: [old]), calendar: utc, now: { now })
    var received: [HydrationStore.Change] = []
    let subscription = store.changes.sink { received.append($0) }
    defer { subscription.cancel() }

    #expect(store.remove(id: old.id) != nil)
    // `.removed` est ce que la synchro envoie déjà.
    #expect(received == [.removed([old], deletedAt: now)])
    #expect(DayDetail.make(log: store.log, day: day(5), calendar: utc, defaultGoalMl: 2000).entries.isEmpty)
    #expect(store.undo())
    let restored = DayDetail.make(log: store.log, day: day(5), calendar: utc, defaultGoalMl: 2000)
    #expect(restored.entries.map(\.event.id) == [old.id])
}

@Test func dayDetailRefusesChangesOnANewerLog() {
    let store = HydrationStore(log: .placeholder(forNewerVersion: IntakeLog.currentVersion + 1),
                               calendar: utc, now: { now })
    #expect(store.isReadOnly)
    #expect(store.addPast(amountMl: 300, at: at(2, 12), goalMl: 2000) == nil)
    #expect(store.remove(id: UUID()) == nil)
    #expect(store.log.events.isEmpty)
}

//
//  HydrationStoreTests.swift
//  HydroBarTests
//
//  Journal, annulation et bascule de jour, avec une horloge et un calendrier
//  injectés (AUDIT § P3-1) : ce qui vivait dans HydrationManager devient
//  testable sans UserDefaults ni minuteur.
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

private func at(day: Int = 15, _ hour: Int, _ minute: Int = 0) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute))!
}

/// Horloge réglable à la main.
private final class Clock {
    var now: Date
    init(_ now: Date) { self.now = now }
}

private func makeStore(at date: Date, log: IntakeLog = IntakeLog(),
                       persistence: IntakeLogStore? = nil) -> (HydrationStore, Clock) {
    let clock = Clock(date)
    let store = HydrationStore(log: log, persistence: persistence, calendar: utc, now: { clock.now })
    return (store, clock)
}

private func temporaryStore() -> IntakeLogStore {
    IntakeLogStore(directory: FileManager.default.temporaryDirectory
        .appendingPathComponent("HydrationStoreTests-\(UUID().uuidString)", isDirectory: true))
}

// MARK: - Ajout

@Test func addRecordsTheDrinkAtNowWithTheDayGoal() throws {
    let (store, _) = makeStore(at: at(10))
    let event = try #require(store.add(amountMl: 250, goalMl: 2000))
    #expect(event.date == at(10))
    #expect(store.todayTotal == 250)
    #expect(store.log.goal(on: at(10), calendar: utc) == 2000)
    #expect(store.canUndo)
}

@Test func addIgnoresInvalidAmounts() {
    let (store, _) = makeStore(at: at(10))
    #expect(store.add(amountMl: 0, goalMl: 2000) == nil)
    #expect(store.add(amountMl: -5, goalMl: 2000) == nil)
    #expect(store.add(amountMl: .nan, goalMl: 2000) == nil)
    #expect(store.add(amountMl: .infinity, goalMl: 2000) == nil)
    #expect(store.log.events.isEmpty)
    #expect(!store.canUndo)
}

@Test func aDrinkAfterMidnightCountsOnTheNewDay() {
    // Régression R3-5, au niveau du store : l'horloge passe minuit sans minuteur.
    let (store, clock) = makeStore(at: at(day: 14, 23, 50))
    store.add(amountMl: 300, goalMl: 2000)
    clock.now = at(day: 15, 0, 5)
    store.add(amountMl: 200, goalMl: 2000)
    #expect(store.todayTotal == 200)
    #expect(store.log.total(on: at(day: 14, 12), calendar: utc) == 300)
}

// MARK: - Prise oubliée

@Test func addPastRejectsTheFuture() {
    let (store, _) = makeStore(at: at(10))
    #expect(store.addPast(amountMl: 250, at: at(11), goalMl: 2000) == nil)
    #expect(store.log.events.isEmpty)
}

@Test func addPastKeepsAnExistingDayGoal() {
    var log = IntakeLog()
    log.setGoal(1500, on: at(day: 14, 12), calendar: utc, setAt: DayGoal.unknownDate)
    let (store, _) = makeStore(at: at(10), log: log)
    store.addPast(amountMl: 250, at: at(day: 14, 9), goalMl: 2000)
    #expect(store.log.goal(on: at(day: 14, 12), calendar: utc) == 1500)
}

@Test func addPastGivesAGoallessDayTheCurrentGoal() {
    let (store, _) = makeStore(at: at(10))
    store.addPast(amountMl: 250, at: at(day: 13, 9), goalMl: 2000)
    #expect(store.log.goal(on: at(day: 13, 12), calendar: utc) == 2000)
    #expect(store.canUndo)
}

// MARK: - Suppression, reset, annulation

@Test func undoRemovesTheLastAddedDrink() {
    let (store, _) = makeStore(at: at(10))
    store.add(amountMl: 250, goalMl: 2000)
    store.add(amountMl: 500, goalMl: 2000)
    #expect(store.undo())
    #expect(store.todayTotal == 250)
}

@Test func undoRestoresARemovedDrink() throws {
    let (store, _) = makeStore(at: at(10))
    let event = try #require(store.add(amountMl: 250, goalMl: 2000))
    #expect(store.remove(id: event.id) == event)
    #expect(store.todayTotal == 0)
    #expect(store.undo())
    #expect(store.todayTotal == 250)
}

@Test func removingAnUnknownDrinkChangesNothing() {
    let (store, _) = makeStore(at: at(10))
    #expect(store.remove(id: UUID()) == nil)
    #expect(!store.canUndo)
}

@Test func resetTodayKeepsYesterdayAndIsUndoable() {
    let log = IntakeLog(events: [IntakeEvent(date: at(day: 14, 9), amountMl: 400),
                                 IntakeEvent(date: at(9), amountMl: 250),
                                 IntakeEvent(date: at(9, 30), amountMl: 250)])
    let (store, _) = makeStore(at: at(10), log: log)
    #expect(store.resetToday().count == 2)
    #expect(store.todayTotal == 0)
    #expect(store.log.total(on: at(day: 14, 12), calendar: utc) == 400)
    #expect(store.undo())
    #expect(store.todayTotal == 500)
}

@Test func resetOfAnEmptyDayIsNotUndoable() {
    let (store, _) = makeStore(at: at(10))
    #expect(store.resetToday().isEmpty)
    #expect(!store.canUndo)
}

@Test func undoDoesNotCrossMidnight() {
    // On ne retire pas d'une journée neuve un verre bu la veille.
    let (store, clock) = makeStore(at: at(day: 14, 23, 50))
    store.add(amountMl: 300, goalMl: 2000)
    clock.now = at(day: 15, 0, 5)
    #expect(!store.undo())
    #expect(store.log.total(on: at(day: 14, 12), calendar: utc) == 300)
}

@Test func rollOverReportsOnlyARealDayChange() {
    let (store, clock) = makeStore(at: at(day: 14, 23))
    #expect(!store.rollOverIfNewDay())
    clock.now = at(day: 15, 0, 1)
    #expect(store.rollOverIfNewDay())
    #expect(!store.rollOverIfNewDay())
}

@Test func undoHistoryIsBounded() {
    let (store, _) = makeStore(at: at(10))
    for _ in 0..<(HydrationStore.maxUndoDepth + 5) { store.add(amountMl: 10, goalMl: 2000) }
    var undone = 0
    while store.undo() { undone += 1 }
    #expect(undone == HydrationStore.maxUndoDepth)
}

// MARK: - Import

@Test func importingTheSameBackupTwiceAddsOnce() {
    let backup = IntakeLog(events: [IntakeEvent(date: at(day: 10, 9), amountMl: 300)])
    let (store, _) = makeStore(at: at(10))
    #expect(store.importBackup(backup) == 1)
    #expect(store.importBackup(backup) == 0)
    #expect(store.log.events.count == 1)
}

// MARK: - Objectif du jour

@Test func setTodayGoalRecordsTheGoalForToday() {
    let (store, _) = makeStore(at: at(10))
    store.setTodayGoal(2500)
    #expect(store.log.goal(on: at(10), calendar: utc) == 2500)
}

// MARK: - Événements

@Test func changesAreEmittedInOrder() throws {
    let (store, _) = makeStore(at: at(10))
    var received: [HydrationStore.Change] = []
    let subscription = store.changes.sink { received.append($0) }
    let event = try #require(store.add(amountMl: 250, goalMl: 2000))
    store.remove(id: event.id)
    store.undo()
    store.setTodayGoal(2500)
    subscription.cancel()
    let restored = event.withRestoredAt(at(10).addingTimeInterval(1))
    #expect(received == [.added(event), .removed([event], deletedAt: at(10)), .restored([restored]),
                         .goalChanged(dayKey: "2026-09-15", goalMl: 2500)])
}

// MARK: - Persistance

@Test func everyChangeIsWrittenToDisk() throws {
    let persistence = temporaryStore()
    let (store, _) = makeStore(at: at(10), persistence: persistence)
    store.add(amountMl: 250, goalMl: 2000)
    guard case .loaded(let reloaded) = persistence.load() else {
        Issue.record("Le journal n'a pas été écrit")
        return
    }
    #expect(reloaded == store.log)
}

@Test func aWriteFailureIsReportedAndTheLogStaysInMemory() throws {
    // Le dossier du journal est un fichier : la création du dossier échoue.
    let blocker = FileManager.default.temporaryDirectory
        .appendingPathComponent("HydrationStoreTests-blocker-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: blocker) }
    try Data("x".utf8).write(to: blocker)
    let (store, _) = makeStore(at: at(10), persistence: IntakeLogStore(directory: blocker))
    var failures = 0
    store.onSaveError = { _ in failures += 1 }
    store.add(amountMl: 250, goalMl: 2000)
    #expect(failures == 1)
    #expect(store.todayTotal == 250)
}

@Test func replaceLogClearsUndoAndEmitsNothing() {
    let (store, _) = makeStore(at: at(10))
    store.add(amountMl: 250, goalMl: 2000)
    var received: [HydrationStore.Change] = []
    let subscription = store.changes.sink { received.append($0) }
    store.replaceLog(IntakeLog(), persist: false)
    subscription.cancel()
    #expect(store.log.events.isEmpty)
    #expect(!store.canUndo)
    #expect(received.isEmpty)
}

@Test func loggingADrinkDoesNotRestampAnUnchangedGoal() throws {
    let (store, clock) = makeStore(at: at(9))
    store.setTodayGoal(2000)
    let first = try #require(store.log.dayGoal(forKey: "2026-09-15")).setAt
    clock.now = at(10)
    store.add(amountMl: 250, goalMl: 2000)
    #expect(store.log.dayGoal(forKey: "2026-09-15")?.setAt == first)
    clock.now = at(11)
    store.add(amountMl: 250, goalMl: 2500)
    #expect(store.log.dayGoal(forKey: "2026-09-15") == DayGoal(ml: 2500, setAt: at(11)))
}

//
//  PendingDrinkIdentityTests.swift
//  HydroBarTests
//
//  L'identifiant d'une prise en attente devient celui de la prise du journal :
//  la montre peut renvoyer toute sa file, un verre ne compte qu'une fois et une
//  prise supprimée ne revient pas.
//

import Testing
import Foundation
@testable import HydroBar

struct PendingDrinkIdentityTests {

    private let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func at(_ hour: Int, _ minute: Int = 0) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: hour, minute: minute))!
    }

    private func makeStore() -> HydrationStore {
        HydrationStore(calendar: utc, now: { self.at(12) })
    }

    /// Domaine UserDefaults jetable, à la place du conteneur App Group.
    private func withQueue(_ body: (PendingDrinkQueue, UserDefaults) throws -> Void) rethrows {
        let suite = "PendingDrinkIdentityTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        try body(PendingDrinkQueue(defaults: defaults), defaults)
    }

    private func apply(_ queue: PendingDrinkQueue, to store: HydrationStore) -> [IntakeEvent] {
        store.applyPending(store.consumePendingDrinks(from: queue), goalOn: { _ in 2000 })
    }

    // MARK: - File d'attente

    @Test func theIdentifierSurvivesTheQueue() {
        withQueue { queue, _ in
            let drink = PendingDrink(date: at(9), amountMl: 250, drinkID: "coffee", id: UUID())
            queue.enqueue(drink)
            #expect(queue.waiting == [drink])
            #expect(queue.consume(now: at(12)) == [drink])
            #expect(queue.waiting.isEmpty)
        }
    }

    /// La clé porte l'identifiant, pas la valeur : le format stocké ne change pas.
    @Test func theIdentifierIsTheKeyNotTheValue() {
        withQueue { queue, defaults in
            let id = UUID()
            let drink = PendingDrink(date: at(9), amountMl: 250, id: id)
            #expect(drink.storedValue.count == 2)
            queue.enqueue(drink)
            #expect(defaults.object(forKey: PendingDrinkQueue.keyPrefix + id.uuidString) != nil)
        }
    }

    @Test func aTapWithoutAnIdentifierGetsOneInTheQueue() throws {
        try withQueue { queue, _ in
            queue.enqueue(PendingDrink(date: at(9), amountMl: 250))
            let id = try #require(queue.waiting.first?.id)
            #expect(queue.consume(now: at(12)).map(\.id) == [id])
        }
    }

    @Test func enqueuingTheSameIdentifierTwiceLeavesOneDrink() {
        withQueue { queue, _ in
            let drink = PendingDrink(date: at(9), amountMl: 250, id: UUID())
            queue.enqueue(drink)
            queue.enqueue(drink)
            #expect(queue.waiting == [drink])
        }
    }

    @Test func removingByIdentifierAnswersTrueThenFalse() {
        withQueue { queue, _ in
            let id = UUID()
            let other = PendingDrink(date: at(10), amountMl: 300, id: UUID())
            queue.enqueue(PendingDrink(date: at(9), amountMl: 250, id: id))
            queue.enqueue(other)
            #expect(queue.remove(id: id))
            #expect(!queue.remove(id: id))
            #expect(queue.waiting == [other])
        }
    }

    // MARK: - Journal

    @Test func theJournalEntryCarriesTheIdentifier() throws {
        try withQueue { queue, _ in
            let store = makeStore()
            let id = UUID()
            queue.enqueue(PendingDrink(date: at(9), amountMl: 250, drinkID: "coffee", id: id))
            let event = try #require(apply(queue, to: store).first)
            #expect(event.id == id)
            #expect(store.log.events == [event])
        }
    }

    @Test func applyingTwiceCountsOnce() throws {
        try withQueue { queue, _ in
            let store = makeStore()
            var changes = 0
            let subscription = store.changes.sink { _ in changes += 1 }
            defer { subscription.cancel() }
            let drink = PendingDrink(date: at(9), amountMl: 250, id: UUID())
            queue.enqueue(drink)
            #expect(apply(queue, to: store).count == 1)
            let before = store.log

            // La montre renvoie sa file ; l'objectif du jour ne bouge pas non plus.
            queue.enqueue(drink)
            #expect(apply(queue, to: store).isEmpty)
            #expect(store.addPending(drink, goalMl: 3000) == nil)
            #expect(store.log == before)
            #expect(store.todayTotal == 250)
            #expect(changes == 1)

            // Une seule action à annuler.
            #expect(store.undo())
            #expect(!store.canUndo)
        }
    }

    @Test func aDeletedDrinkDoesNotComeBack() throws {
        let store = makeStore()
        let removed = PendingDrink(date: at(9), amountMl: 250, id: UUID())
        let undone = PendingDrink(date: at(10), amountMl: 300, id: UUID())
        let event = try #require(store.addPending(removed, goalMl: 2000))
        #expect(store.remove(id: event.id) != nil)
        _ = try #require(store.addPending(undone, goalMl: 2000))
        #expect(store.undo())
        let before = store.log

        #expect(store.addPending(removed, goalMl: 2000) == nil)
        #expect(store.addPending(undone, goalMl: 2000) == nil)
        #expect(store.log == before)
        #expect(store.log.events.isEmpty)
    }

    /// Une clé dont la fin n'est pas un UUID : sans identifiant, appliquée comme avant.
    @Test func aKeyWithoutAValidIdentifierStillApplies() throws {
        try withQueue { queue, defaults in
            let store = makeStore()
            defaults.set(PendingDrink(date: at(9), amountMl: 250).storedValue, forKey: PendingDrinkQueue.keyPrefix + "ancienne")
            let waiting = try #require(queue.waiting.first)
            #expect(waiting.id == nil)
            #expect(apply(queue, to: store).map(\.amountMl) == [250])
            #expect(queue.waiting.isEmpty)
            #expect(store.todayTotal == 250)
        }
    }

    @Test func aBottleLevelKeepsItsIdentifier() throws {
        try withQueue { queue, _ in
            let store = makeStore()
            let level = PendingDrink(date: at(9), amountMl: 400, bottle: 1, bottleCapacityMl: 800, id: UUID())
            queue.enqueue(level)
            #expect(queue.waiting == [level])
            let event = try #require(apply(queue, to: store).first)
            #expect(event.id == level.id)
            #expect(event.bottle == 1 && event.amountMl == 400)
            #expect(store.addPending(level, goalMl: 2000) == nil)
            #expect(store.todayTotal == 400)
        }
    }
}

//
//  HydrationStoreV3Tests.swift
//  HydroBarTests
//
//  Store v3 : boisson à l'ajout, pierre tombale dans les changements,
//  réception distante sans écho, lecture seule, boissons perso.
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

private func at(day: Int = 15, _ hour: Int) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
}

private func makeStore(at date: Date, log: IntakeLog = IntakeLog(),
                       persistence: IntakeLogStore? = nil) -> HydrationStore {
    HydrationStore(log: log, persistence: persistence, calendar: utc, now: { date })
}

private func temporaryStore() -> IntakeLogStore {
    IntakeLogStore(directory: FileManager.default.temporaryDirectory
        .appendingPathComponent("HydrationStoreV3Tests-\(UUID().uuidString)", isDirectory: true))
}

@Test func addingACoffeeCopiesItsFactor() throws {
    let store = makeStore(at: at(10))
    let coffee = try #require(DrinkCatalog.builtIn("coffee"))
    let event = try #require(store.add(amountMl: 250, drink: coffee, goalMl: 2000))
    #expect(event.drinkID == "coffee")
    #expect(event.factor == 0.8)
    #expect(store.todayTotal == 200)
    let water = try #require(store.addPast(amountMl: 100, at: at(8), drink: DrinkCatalog.water, goalMl: 2000))
    #expect(water.drinkID == nil)
    #expect(water.factor == nil)
}

@Test func aRemovalAnnouncesItsTombstone() throws {
    let store = makeStore(at: at(10))
    let event = try #require(store.add(amountMl: 250, goalMl: 2000))
    var received: [HydrationStore.Change] = []
    let subscription = store.changes.sink { received.append($0) }
    store.remove(id: event.id)
    subscription.cancel()
    #expect(received == [.removed([event], deletedAt: at(10))])
    #expect(store.log.deletedIDs[event.id.uuidString] == at(10))
}

@Test func applyingRemoteDataEmitsNothingAndKeepsUndo() {
    let store = makeStore(at: at(10))
    store.add(amountMl: 250, goalMl: 2000)
    var remote = store.log
    remote.add(IntakeEvent(date: at(9), amountMl: 300))
    var received: [HydrationStore.Change] = []
    let subscription = store.changes.sink { received.append($0) }
    #expect(store.applyRemote(remote))
    #expect(!store.applyRemote(remote))
    subscription.cancel()
    #expect(received.isEmpty)
    #expect(store.todayTotal == 550)
    #expect(store.canUndo)
}

@Test func aReadOnlyStoreChangesNothing() {
    let persistence = temporaryStore()
    let store = makeStore(at: at(10), log: .placeholder(forNewerVersion: 4), persistence: persistence)
    let other = IntakeLog(events: [IntakeEvent(date: at(9), amountMl: 300)])
    #expect(store.isReadOnly)
    #expect(store.add(amountMl: 250, goalMl: 2000) == nil)
    #expect(store.importBackup(other) == 0)
    #expect(!store.applyRemote(other))
    #expect(persistence.load() == .missing)
}

/// Un journal reçu d'une version plus récente n'entre jamais : le store
/// l'écrirait au format v3 et perdrait ce qu'il ne comprend pas.
@Test func aRemoteLogFromANewerVersionIsRefused() {
    let persistence = temporaryStore()
    let store = makeStore(at: at(10), persistence: persistence)
    #expect(!store.applyRemote(.placeholder(forNewerVersion: 4)))
    #expect(!store.isReadOnly)
    #expect(store.log == IntakeLog())
    #expect(persistence.load() == .missing)
}

@Test func customDrinksAreSavedArchivedAndAnnounced() throws {
    let store = makeStore(at: at(10))
    var received: [HydrationStore.Change] = []
    let subscription = store.changes.sink { received.append($0) }
    let draft = try #require(DrinkCatalog.newCustom(name: "Kombucha", symbol: "leaf.fill",
                                                   tint: DrinkPalette.amber, factor: 0.9, now: at(8)))
    let saved = try #require(store.saveCustomDrink(draft))
    #expect(saved.modifiedAt == at(10))
    let archived = try #require(store.archiveCustomDrink(id: saved.id))
    subscription.cancel()
    #expect(archived.archived)
    #expect(store.log.customDrinks == [archived])
    #expect(received == [.drinksChanged([saved]), .drinksChanged([archived])])
    #expect(store.saveCustomDrink(DrinkCatalog.water) == nil)
}

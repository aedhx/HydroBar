//
//  WatchUndoTests.swift
//  HydroBarTests
//
//  « Annuler » sur la montre : une heure limite, et une prise qui existe encore.
//

import Testing
import Foundation
@testable import HydroBar

struct WatchUndoTests {
    private let now = Date()

    private func state(drinks: [UUID] = [], acknowledged: [UUID] = [], after seconds: Double = 0) -> WatchState {
        WatchState(version: 1, sentAt: now.addingTimeInterval(seconds),
                   snapshot: HydrationSnapshot(currentMl: 250 * Double(drinks.count), targetMl: 2000, unit: "cl", lastUpdated: now, weekHistory: []),
                   drinks: drinks.map { WatchDrink(id: $0, date: now, ml: 250, countedMl: 250, drinkID: "water", name: "", symbol: "drop.fill", tintHex: 0) },
                   acknowledged: acknowledged)
    }

    private func ledgerWithDrink() throws -> (WatchLedger, UUID) {
        var ledger = WatchLedger()
        ledger.receive(state())
        let drink = ledger.add(ml: 250, drinkID: nil, now: now)
        return (ledger, try #require(drink))
    }

    @Test func undoIsOfferedUntilItsDeadline() throws {
        let (ledger, drink) = try ledgerWithDrink()
        let start = ContinuousClock.now
        let undo = WatchUndo(drink: drink, now: start, voiceOverRunning: false)
        #expect(undo.isOffered(at: start.advanced(by: .seconds(4.9)), by: ledger))
        #expect(!undo.isOffered(at: start.advanced(by: .seconds(5)), by: ledger))
        let spoken = WatchUndo(drink: drink, now: start, voiceOverRunning: true)
        #expect(spoken.isOffered(at: start.advanced(by: .seconds(9.9)), by: ledger))
        #expect(!spoken.isOffered(at: start.advanced(by: .seconds(10)), by: ledger))
    }

    @Test func undoStaysOnceTheIPhoneHasTheDrink() throws {
        var (ledger, drink) = try ledgerWithDrink()
        let undo = WatchUndo(drink: drink, now: .now, voiceOverRunning: true)
        ledger.receive(state(drinks: [drink], acknowledged: [drink], after: 1))
        #expect(undo.isOffered(at: .now, by: ledger))
    }

    @Test func undoGoesWithADrinkRemovedOnTheWatch() throws {
        var (ledger, drink) = try ledgerWithDrink()
        let undo = WatchUndo(drink: drink, now: .now, voiceOverRunning: true)
        ledger.remove(drink: drink)
        #expect(!undo.isOffered(at: .now, by: ledger))
    }

    @Test func undoGoesWithADrinkRemovedOnTheIPhone() throws {
        var (ledger, drink) = try ledgerWithDrink()
        let undo = WatchUndo(drink: drink, now: .now, voiceOverRunning: true)
        ledger.receive(state(acknowledged: [drink], after: 1))
        #expect(!undo.isOffered(at: .now, by: ledger))
    }
}

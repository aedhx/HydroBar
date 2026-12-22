//
//  OutsideActionTests.swift
//  HydroBarTests
//
//  Ce qui se fait sans ouvrir l'app : Siri, widget, notification.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct OutsideActionTests {
    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func at(_ day: Int, _ hour: Int) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
    }

    private func makeStore(_ events: [IntakeEvent]) -> HydrationStore {
        HydrationStore(log: IntakeLog(events: events), calendar: utc, now: { self.at(15, 18) })
    }

    // MARK: Annuler la dernière boisson

    @Test func theLatestDrinkGoesEvenAfterADeletion() {
        let morning = IntakeEvent(date: at(15, 9), amountMl: 250)
        let noon = IntakeEvent(date: at(15, 12), amountMl: 500)
        let store = makeStore([morning, noon])
        store.remove(id: morning.id)
        #expect(store.removeLatestToday()?.id == noon.id)
        #expect(store.todayTotal == 0)
        #expect(store.removeLatestToday() == nil)
    }

    @Test func yesterdayAndMigratedTotalsAreLeftAlone() {
        let store = makeStore([IntakeEvent(date: at(14, 20), amountMl: 250),
                           IntakeEvent(date: at(15, 12), amountMl: 900, isAggregate: true)])
        #expect(store.removeLatestToday() == nil)
    }

    @Test func theRemovalCanBeUndoneInTheApp() {
        let store = makeStore([IntakeEvent(date: at(15, 9), amountMl: 250)])
        store.removeLatestToday()
        #expect(store.undo())
        #expect(store.todayTotal == 250)
    }

    /// La synchro et Santé suivent : pierre tombale et changement émis, comme
    /// une suppression faite à l'écran.
    @Test func theRemovalLeavesATombstoneAndIsAnnounced() throws {
        let noon = IntakeEvent(date: at(15, 12), amountMl: 500)
        let store = makeStore([noon])
        var changes: [HydrationStore.Change] = []
        let subscription = store.changes.sink { changes.append($0) }
        defer { subscription.cancel() }
        store.removeLatestToday()
        #expect(store.log.deletedIDs[noon.id.uuidString] == at(15, 18))
        #expect(changes == [.removed([noon], deletedAt: at(15, 18))])
        // Plus rien à annuler : ni changement ni entrée dans la pile.
        #expect(store.removeLatestToday() == nil)
        #expect(changes.count == 1)
        #expect(store.undo())
        #expect(!store.undo())
    }

    // MARK: Instantané

    private func snapshot(_ current: Double) -> HydrationSnapshot {
        HydrationSnapshot(currentMl: current, targetMl: 2000, unit: "cl", lastUpdated: at(15, 9),
                          weekHistory: [HistoryEntrySnapshot(date: at(14, 0), amountMl: 1500, targetMl: 2000),
                                        HistoryEntrySnapshot(date: at(15, 0), amountMl: current, targetMl: 2000)],
                          drinks: [SnapshotDrink(id: "coffee", name: "Café", symbol: "cup.and.saucer.fill", tintHex: 0, factor: 0.8)])
    }

    @Test func aTapUpdatesTheRingAndTodaysCell() throws {
        let updated = try #require(snapshot(500).adding(ml: 250, drinkID: "coffee", now: at(15, 10), calendar: utc))
        #expect(updated.currentMl == 700)
        #expect(updated.weekHistory.map(\.amountMl) == [1500, 700])
        #expect(updated.lastUpdated == at(15, 10))
    }

    @Test func aTapAfterMidnightStartsANewCell() throws {
        let updated = try #require(snapshot(500).adding(ml: 250, drinkID: nil, now: at(16, 1), calendar: utc))
        #expect(updated.currentMl == 250)
        #expect(updated.weekHistory.map(\.amountMl) == [1500, 500, 250])
    }

    /// Deux touches coup sur coup : la seconde part de l'instantané de la première.
    @Test func twoTapsAddUpWithoutASecondCell() throws {
        let first = try #require(snapshot(500).adding(ml: 250, drinkID: nil, now: at(15, 10), calendar: utc))
        let second = try #require(first.adding(ml: 330, drinkID: nil, now: at(15, 10), calendar: utc))
        #expect(second.currentMl == 1080)
        #expect(second.weekHistory.map(\.amountMl) == [1500, 1080])
    }

    /// Ce que le widget montre reste ce que l'app a écrit, hors total et semaine.
    @Test func aTapKeepsTheKeysTheThemeAndTheStreak() throws {
        let before = HydrationSnapshot(currentMl: 500, targetMl: 2000, unit: "oz", lastUpdated: at(15, 9), weekHistory: [],
                                       presetsMl: [330], presets: [.water(330)], drinks: nil,
                                       streak: StreakSnapshot(current: 4, todayRegular: true, paused: false), ringTheme: "sunset")
        let after = try #require(before.adding(ml: 250, drinkID: nil, now: at(16, 1), calendar: utc))
        #expect(after.unit == "oz" && after.ringTheme == "sunset" && after.presetsMl == [330])
        #expect(after.presets == before.presets)
        #expect(after.streak == StreakSnapshot(current: 4, todayRegular: false, paused: false))
    }

    @Test(arguments: [0, -10, 5_001, Double.nan, .infinity])
    func anAbsurdTapIsRefused(_ ml: Double) {
        #expect(snapshot(0).adding(ml: ml, drinkID: nil, now: at(15, 10), calendar: utc) == nil)
        #expect(HydrationSnapshot.maxTapMl == HydrationLimits.single.upperBound)
    }

    // MARK: Gourde

    @Test func aLevelOnAFinishedBottleOpensTheNext() throws {
        let half = try #require(Bottle.next(toward: 0.5, bottle: 1, drunkMl: 750, capacityMl: 750))
        #expect(half.bottle == 2 && half.amountMl == 375)
        let same = try #require(Bottle.next(toward: 1, bottle: 1, drunkMl: 375, capacityMl: 750))
        #expect(same.bottle == 1 && same.amountMl == 375)
        #expect(Bottle.next(toward: 0.25, bottle: 1, drunkMl: 375, capacityMl: 750) == nil)
    }

    /// Les prises sont arrondies au ml : une gourde de 4 oz (118,29 ml) est
    /// finie à 118 ml, sinon plus aucun niveau n'y ferait rien.
    @Test func aBottleIsFinishedOnceNothingIsLeftToLog() throws {
        for ounces in 4...100 {
            for unit in [AppUnit.oz, .ozUK] {
                let capacity = unit.toMl(Double(ounces))
                let full = try #require(Bottle.next(toward: 1, bottle: 1, drunkMl: 0, capacityMl: capacity)).amountMl
                #expect(Bottle.isFinished(drunkMl: full, capacityMl: capacity), "\(ounces) \(unit)")
                #expect(!Bottle.isFinished(drunkMl: full * 0.75, capacityMl: capacity))
            }
        }
        let fourOunces = AppUnit.oz.toMl(4)
        #expect(Bottle.isFinished(drunkMl: 118, capacityMl: fourOunces))
        #expect(Bottle.next(toward: 0.5, bottle: 1, drunkMl: 118, capacityMl: fourOunces)?.bottle == 2)
        #expect(!Bottle.isFinished(drunkMl: 0, capacityMl: 0))
    }

    /// Contenance changée en cours de gourde : plus grande, elle se continue ;
    /// plus petite que ce qui est bu, elle est finie.
    @Test func theCapacityCanChangeUnderABottle() throws {
        let bigger = try #require(Bottle.next(toward: 1, bottle: 1, drunkMl: 750, capacityMl: 1000))
        #expect(bigger.bottle == 1 && bigger.amountMl == 250)
        let smaller = try #require(Bottle.next(toward: 0.5, bottle: 1, drunkMl: 750, capacityMl: 500))
        #expect(smaller.bottle == 2 && smaller.amountMl == 250)
    }

    @Test func theBottleNumberFollowsTheJournal() {
        let events = [IntakeEvent(date: at(15, 9), amountMl: 750, bottle: 1),
                      IntakeEvent(date: at(15, 11), amountMl: 200, bottle: 3),
                      IntakeEvent(date: at(14, 11), amountMl: 200, bottle: 7)]
        #expect(Bottle.current(stored: 1, events: events, on: at(15, 12), calendar: utc) == 3)
        #expect(Bottle.current(stored: 4, events: events, on: at(15, 12), calendar: utc) == 4)
        #expect(Bottle.current(stored: 1, events: [], on: at(15, 12), calendar: utc) == 1)
        // Passé minuit, les gourdes d'hier ne comptent plus.
        #expect(Bottle.current(stored: 1, events: events, on: at(16, 0), calendar: utc) == 1)
    }

    // MARK: Textes

    @Test(.enabled(if: SourceCatalog.isReadable))
    func theIntentTextsAreTranslated() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        let intents = SourceCatalog.source("HydroBarIntents/HydroBarIntents.swift")
        for key in ["Nothing was logged. Open HydroBar to see why.", "Removes the most recent drink logged today in HydroBar.",
                    "Daily goal set to %@.", "Daily goal set to %1$@. Today's goal stays at %2$@."] {
            #expect(intents.contains("\"\(key)\""), "\(key)")
            for language in SourceCatalog.languages {
                #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(key) [\(language)]")
            }
        }
    }
}

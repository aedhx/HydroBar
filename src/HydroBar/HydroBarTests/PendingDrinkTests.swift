//
//  PendingDrinkTests.swift
//  HydroBarTests
//
//  Prises ajoutées depuis un widget ou le Centre de contrôle : chaque tap
//  garde sa quantité et son heure, même si l'app ne l'applique que des heures
//  plus tard (iPhone suspendu). Une clé par tap : deux taps simultanés ne
//  s'écrasent pas.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func at(day: Int = 15, _ hour: Int, _ minute: Int = 0) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute))!
}

/// Domaine UserDefaults jetable, à la place du conteneur App Group.
private func withQueue(_ body: (PendingDrinkQueue, UserDefaults) throws -> Void) rethrows {
    let suite = "PendingDrinkTests-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }
    try body(PendingDrinkQueue(defaults: defaults), defaults)
}

private final class Clock {
    var now: Date
    init(_ now: Date) { self.now = now }
}

private func makeStore(at date: Date) -> (HydrationStore, Clock) {
    let clock = Clock(date)
    return (HydrationStore(calendar: utc, now: { clock.now }), clock)
}

private extension [PendingDrink] {
    /// Sans l'identifiant que la file leur donne.
    var taps: [PendingDrink] {
        map { PendingDrink(date: $0.date, amountMl: $0.amountMl, drinkID: $0.drinkID, bottle: $0.bottle, bottleCapacityMl: $0.bottleCapacityMl) }
    }
}

struct PendingDrinkTests {

    // MARK: - Encodage

    @Test func aPendingDrinkSurvivesItsStoredValue() throws {
        let drink = PendingDrink(date: at(23, 30), amountMl: 250)
        let decoded = try #require(PendingDrink(storedValue: drink.storedValue))
        #expect(decoded == drink)
    }

    @Test func aPendingDrinkSurvivesAUserDefaultsRoundTrip() throws {
        try withQueue { _, defaults in
            let drink = PendingDrink(date: at(9, 12), amountMl: 330)
            defaults.set(drink.storedValue, forKey: "roundTrip")
            let decoded = try #require(PendingDrink(storedValue: defaults.object(forKey: "roundTrip")))
            #expect(decoded == drink)
        }
    }

    @Test func garbageIsNotAPendingDrink() {
        let date = at(10).timeIntervalSinceReferenceDate
        #expect(PendingDrink(storedValue: nil) == nil)
        #expect(PendingDrink(storedValue: "250") == nil)
        #expect(PendingDrink(storedValue: 250.0) == nil)
        #expect(PendingDrink(storedValue: [date]) == nil)
        #expect(PendingDrink(storedValue: [date, 0]) == nil)
        #expect(PendingDrink(storedValue: [date, -5]) == nil)
        #expect(PendingDrink(storedValue: [date, .nan]) == nil)
        #expect(PendingDrink(storedValue: [Double.infinity, 250]) == nil)
    }

    // MARK: - File d'attente

    @Test func pendingDrinksAreConsumedOnceInTapOrder() {
        withQueue { queue, _ in
            queue.enqueue(PendingDrink(date: at(11), amountMl: 500))
            queue.enqueue(PendingDrink(date: at(9), amountMl: 200))
            queue.enqueue(PendingDrink(date: at(10), amountMl: 750))

            let drinks = queue.consume(now: at(12))
            #expect(drinks.map(\.amountMl) == [200, 750, 500])
            #expect(drinks.map(\.date) == [at(9), at(10), at(11)])
            #expect(queue.consume(now: at(12)).isEmpty)
        }
    }

    @Test func twoIdenticalTapsAreTwoDrinks() {
        withQueue { queue, _ in
            let drink = PendingDrink(date: at(10), amountMl: 250)
            queue.enqueue(drink)
            queue.enqueue(drink)
            #expect(queue.consume(now: at(12)).taps == [drink, drink])
        }
    }

    /// L'ancien delta se lisait, s'additionnait et se réécrivait : deux taps
    /// simultanés en perdaient un. Une clé par tap n'a rien à relire.
    @Test func concurrentTapsAreAllKept() {
        withQueue { queue, _ in
            DispatchQueue.concurrentPerform(iterations: 50) { index in
                queue.enqueue(PendingDrink(date: at(10, index % 60), amountMl: 100))
            }
            let drinks = queue.consume(now: at(12))
            #expect(drinks.count == 50)
            #expect(drinks.reduce(0) { $0 + $1.amountMl } == 5000)
        }
    }

    @Test func aTapAfterConsumptionWaitsForTheNextOne() {
        withQueue { queue, _ in
            queue.enqueue(PendingDrink(date: at(9), amountMl: 200))
            #expect(queue.consume(now: at(10)).count == 1)
            queue.enqueue(PendingDrink(date: at(10, 30), amountMl: 300))
            #expect(queue.consume(now: at(11)).taps == [PendingDrink(date: at(10, 30), amountMl: 300)])
        }
    }

    @Test func anUnreadableEntryIsDroppedWithoutBlockingTheOthers() {
        withQueue { queue, defaults in
            defaults.set("pas une prise", forKey: PendingDrinkQueue.keyPrefix + "abîmée")
            queue.enqueue(PendingDrink(date: at(9), amountMl: 200))
            #expect(queue.consume(now: at(10)).taps == [PendingDrink(date: at(9), amountMl: 200)])
            #expect(defaults.object(forKey: PendingDrinkQueue.keyPrefix + "abîmée") == nil)
        }
    }

    // MARK: - Ancien format

    /// Un widget d'une version précédente écrit encore un total sans date : il
    /// est appliqué une fois, maintenant, puis effacé.
    @Test func aLegacyDeltaIsConsumedOnceAtNow() {
        withQueue { queue, defaults in
            defaults.set(300.0, forKey: PendingDrinkQueue.legacyDeltaKey)
            #expect(queue.consume(now: at(12)).taps == [PendingDrink(date: at(12), amountMl: 300)])
            #expect(defaults.object(forKey: PendingDrinkQueue.legacyDeltaKey) == nil)
            #expect(queue.consume(now: at(13)).isEmpty)
        }
    }

    @Test func aLegacyDeltaJoinsTimestampedDrinksInOrder() {
        withQueue { queue, defaults in
            defaults.set(300.0, forKey: PendingDrinkQueue.legacyDeltaKey)
            queue.enqueue(PendingDrink(date: at(9), amountMl: 200))
            let drinks = queue.consume(now: at(12))
            #expect(drinks.taps == [PendingDrink(date: at(9), amountMl: 200), PendingDrink(date: at(12), amountMl: 300)])
        }
    }

    @Test func aNonPositiveLegacyDeltaIsClearedButIgnored() {
        withQueue { queue, defaults in
            defaults.set(-50.0, forKey: PendingDrinkQueue.legacyDeltaKey)
            #expect(queue.consume(now: at(12)).isEmpty)
            #expect(defaults.object(forKey: PendingDrinkQueue.legacyDeltaKey) == nil)
        }
    }

    // MARK: - Application dans le journal

    /// Tap à 23 h 30, app rouverte le lendemain à 8 h : la prise appartient à la veille.
    @Test func aDrinkTappedYesterdayLandsOnYesterday() throws {
        let (store, _) = makeStore(at: at(day: 16, 8))
        let event = try #require(store.addPending(PendingDrink(date: at(day: 15, 23, 30), amountMl: 250), goalMl: 2000))
        #expect(event.date == at(day: 15, 23, 30))
        #expect(store.log.total(on: at(day: 15, 12), calendar: utc) == 250)
        #expect(store.todayTotal == 0)
        #expect(store.log.goal(on: at(day: 15, 12), calendar: utc) == 2000)
    }

    @Test func aDrinkTappedEarlierTodayKeepsItsTapTime() throws {
        let (store, _) = makeStore(at: at(10))
        let event = try #require(store.addPending(PendingDrink(date: at(9, 12), amountMl: 250), goalMl: 2000))
        #expect(event.date == at(9, 12))
        #expect(store.todayTotal == 250)
        #expect(store.log.goal(on: at(10), calendar: utc) == 2000)
        #expect(store.canUndo)
    }

    /// Comme `add` : une prise du jour note l'objectif du jour, même déjà noté.
    @Test func aDrinkTappedTodayRecordsTodaysGoal() throws {
        let (store, _) = makeStore(at: at(10))
        store.setTodayGoal(1500)
        _ = try #require(store.addPending(PendingDrink(date: at(9), amountMl: 250), goalMl: 2000))
        #expect(store.log.goal(on: at(10), calendar: utc) == 2000)
    }

    /// Comme une prise oubliée : un jour passé garde l'objectif qu'il avait.
    @Test func aDrinkTappedYesterdayKeepsYesterdaysGoal() throws {
        let (store, clock) = makeStore(at: at(day: 15, 10))
        store.setTodayGoal(1500)
        clock.now = at(day: 16, 8)
        _ = try #require(store.addPending(PendingDrink(date: at(day: 15, 23), amountMl: 250), goalMl: 2000))
        #expect(store.log.goal(on: at(day: 15, 12), calendar: utc) == 1500)
    }

    /// Une journée passée sans objectif reçoit celui par défaut, plus ancien
    /// que tout réglage réel : un objectif réglé ailleurs gagne, dans les deux
    /// sens de fusion, même daté d'avant minuit ici (Tokyo vu de New York).
    @Test func aGoalGivenToAPastDayNeverBeatsARealOne() throws {
        let (store, _) = makeStore(at: at(day: 16, 8))
        _ = try #require(store.addPending(PendingDrink(date: at(day: 15, 23), amountMl: 250), goalMl: 1500))
        #expect(store.log.dayGoal(forKey: "2026-09-15") == DayGoal(ml: 1500, setAt: DayGoal.unknownDate))
        let given = try #require(store.log.dayGoal(forKey: "2026-09-15"))
        for real in [DayGoal(ml: 1200, setAt: at(day: 15, 9)), DayGoal(ml: 1200, setAt: at(day: 14, 20))] {
            var here = store.log
            #expect(here.mergeGoal(real, forKey: "2026-09-15") == .tookIncoming)
            var there = IntakeLog(dailyGoals: ["2026-09-15": real])
            #expect(there.mergeGoal(given, forKey: "2026-09-15") == .keptLocal)
            #expect(here.dayGoal(forKey: "2026-09-15") == real)
            #expect(there.dayGoal(forKey: "2026-09-15") == real)
        }
    }

    /// Eau, autre boisson, niveau de gourde : chaque prise en attente se juge
    /// sur l'objectif de son jour, et compte une fois.
    @Test func everyKindOfPendingDrinkUsesTheGoalOfItsOwnDay() {
        let entries = [PendingDrink(date: at(day: 13, 23), amountMl: 250),
                       PendingDrink(date: at(day: 14, 23), amountMl: 200, drinkID: "coffee"),
                       PendingDrink(date: at(day: 15, 23), amountMl: 400, bottle: 1),
                       PendingDrink(date: at(day: 16, 7), amountMl: 300),
                       // Horloge reculée : comptée aujourd'hui, objectif d'aujourd'hui.
                       PendingDrink(date: at(day: 17, 7), amountMl: 100)]
        withQueue { queue, _ in
            entries.forEach(queue.enqueue)
            let (store, _) = makeStore(at: at(day: 16, 8))
            let goalOn: (Date) -> Double = { 1000 + 100 * Double(utc.component(.day, from: $0)) }
            #expect(store.applyPending(store.waitingDrinks(in: queue), from: queue, goalOn: goalOn).map(\.amountMl) == [250, 200, 400, 300, 100])
            #expect(store.log.dailyGoals.mapValues(\.ml) == ["2026-09-13": 2300, "2026-09-14": 2400, "2026-09-15": 2500, "2026-09-16": 2600])
            #expect(store.applyPending(store.waitingDrinks(in: queue), from: queue, goalOn: goalOn).isEmpty)
            #expect(store.log.events.count == 5)
        }
    }

    /// Horloge reculée entre le tap et l'application : la prise ne part pas dans le futur.
    @Test func aDrinkFromTheFutureIsLoggedNow() throws {
        let (store, _) = makeStore(at: at(10))
        let event = try #require(store.addPending(PendingDrink(date: at(11), amountMl: 250), goalMl: 2000))
        #expect(event.date == at(10))
    }

    @Test func anInvalidPendingAmountIsIgnored() {
        let (store, _) = makeStore(at: at(10))
        #expect(store.addPending(PendingDrink(date: at(9), amountMl: 0), goalMl: 2000) == nil)
        #expect(store.log.events.isEmpty)
    }
}

@Test func aReadOnlyJournalLeavesTheWidgetQueueUntouched() {
    withQueue { queue, _ in
        queue.enqueue(PendingDrink(date: at(9), amountMl: 250))
        let readOnly = HydrationStore(log: .placeholder(forNewerVersion: 4), calendar: utc, now: { at(10) })
        #expect(readOnly.waitingDrinks(in: queue).isEmpty)
        // Toujours là pour une version qui sait écrire ce journal.
        let (store, _) = makeStore(at: at(10))
        #expect(store.applyPending(store.waitingDrinks(in: queue), from: queue, goalOn: { _ in 2000 }).map(\.amountMl) == [250])
        #expect(queue.consume(now: at(10)).isEmpty)
    }
}

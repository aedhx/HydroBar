//
//  RecoveringDrinkTests.swift
//  HydroBarTests
//
//  Journal perdu, puis touche du widget sur une boisson perso qu'iCloud n'a
//  pas encore rendue : elle attend dans la file au lieu de devenir de l'eau.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct RecoveringDrinkTests {
    private let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private let kombucha = DrinkKind(id: "00000000-0000-4000-8000-000000000001", name: "Kombucha", symbol: "leaf.fill",
                                     tint: 2, factor: 0.5, archived: false, modifiedAt: Date(timeIntervalSince1970: 0))

    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute))!
    }

    private final class Clock {
        var now: Date
        init(_ now: Date) { self.now = now }
    }

    private func makeDefaults() -> UserDefaults {
        let name = "HydroBarTests.recovering.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private func apply(_ store: HydrationStore, _ queue: PendingDrinkQueue, recovering: Bool) -> [IntakeEvent] {
        store.applyPending(store.consumePendingDrinks(from: queue, recovering: recovering), goalOn: { _ in 2000 })
    }

    // MARK: Attendre

    @Test func anUnknownDrinkWaitsThenCountsOnceAsItself() throws {
        let clock = Clock(at(15, 10))
        let store = HydrationStore(calendar: utc, now: { clock.now })
        let queue = PendingDrinkQueue(defaults: makeDefaults())
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 300, drinkID: kombucha.id))
        queue.enqueue(PendingDrink(date: at(15, 9, 5), amountMl: 200, drinkID: "coffee"))
        queue.enqueue(PendingDrink(date: at(15, 9, 10), amountMl: 250))
        queue.enqueue(PendingDrink(date: at(15, 9, 15), amountMl: 100, drinkID: DrinkCatalog.waterID))

        // Les autres passent tout de suite, dans l'ordre.
        #expect(apply(store, queue, recovering: true).map(\.amountMl) == [200, 250, 100])
        #expect(apply(store, queue, recovering: true).isEmpty)
        #expect(queue.waiting.map(\.amountMl) == [300])

        // iCloud rend la boisson : elle compte pour elle-même, à l'heure de la touche.
        var fetched = store.log
        fetched.upsertCustomDrink(kombucha)
        #expect(store.applyRemote(fetched))
        clock.now = at(15, 11)
        let late = try #require(apply(store, queue, recovering: true).first)
        #expect(late.drinkID == kombucha.id && late.factor == 0.5 && late.date == at(15, 9))
        #expect(apply(store, queue, recovering: true).isEmpty)
        #expect(store.log.events.map(\.amountMl) == [300, 200, 250, 100])
    }

    // MARK: Ne pas attendre toujours

    /// Récupération finie, ou qui ne peut pas aboutir : comme avant.
    @Test func withoutARecoveryAnUnknownDrinkIsWater() throws {
        let store = HydrationStore(calendar: utc, now: { self.at(15, 10) })
        let queue = PendingDrinkQueue(defaults: makeDefaults())
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 300, drinkID: kombucha.id))
        let event = try #require(apply(store, queue, recovering: false).first)
        #expect(event.amountMl == 300 && event.drinkID == nil)
        #expect(queue.consume().isEmpty)
    }

    /// Un jour de part et d'autre de la touche, quoi qu'il arrive à iCloud :
    /// une touche datée du futur (horloge déréglée) n'attend pas sans fin.
    @Test(arguments: [-1, 1] as [Double])
    func theWaitEndsADayAwayFromTheTap(_ sign: Double) throws {
        let tap = at(15, 9)
        let clock = Clock(tap.addingTimeInterval(sign * (JournalRecovery.longestWait - 60)))
        let store = HydrationStore(calendar: utc, now: { clock.now })
        let queue = PendingDrinkQueue(defaults: makeDefaults())
        queue.enqueue(PendingDrink(date: tap, amountMl: 300, drinkID: kombucha.id))
        #expect(apply(store, queue, recovering: true).isEmpty)
        clock.now = tap.addingTimeInterval(sign * (JournalRecovery.longestWait + 60))
        #expect(apply(store, queue, recovering: true).map(\.amountMl) == [300])
        #expect(apply(store, queue, recovering: true).isEmpty)
    }

    @Test func drinksOnlyComeBackWhileICloudCanAnswer() {
        let defaults = makeDefaults()
        // Synchro active par défaut, première récupération pas finie.
        #expect(JournalRecovery.mayReturnDrinks(in: defaults, syncAllowed: true))
        // Barrière fermée (build non signé, `-HBSync off`) : rien ne reviendra.
        #expect(!JournalRecovery.mayReturnDrinks(in: defaults, syncAllowed: false))
        defaults.set(true, forKey: JournalRecovery.firstSyncKey)
        #expect(!JournalRecovery.mayReturnDrinks(in: defaults, syncAllowed: true))
        defaults.set(true, forKey: JournalRecovery.lossKey)
        #expect(JournalRecovery.mayReturnDrinks(in: defaults, syncAllowed: true))
        defaults.set(true, forKey: JournalRecovery.accountMissingKey)
        #expect(!JournalRecovery.mayReturnDrinks(in: defaults, syncAllowed: true))
        defaults.set(false, forKey: JournalRecovery.accountMissingKey)
        defaults.set(false, forKey: JournalRecovery.enabledKey)
        #expect(!JournalRecovery.mayReturnDrinks(in: defaults, syncAllowed: true))
    }

    @Test func aReadOnlyJournalKeepsTheWholeQueue() {
        let store = HydrationStore(log: .placeholder(forNewerVersion: 4), calendar: utc, now: { self.at(15, 10) })
        let queue = PendingDrinkQueue(defaults: makeDefaults())
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 300, drinkID: kombucha.id))
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 250))
        #expect(store.consumePendingDrinks(from: queue, recovering: true).isEmpty)
        #expect(queue.consume().count == 2)
    }

    // MARK: Le compte du widget

    /// L'app réécrit l'instantané pendant l'attente : la touche y reste
    /// comptée, celles d'hier n'y entrent pas.
    @Test func theWidgetKeepsCountingADrinkThatWaits() {
        let written = HydrationSnapshot(currentMl: 800, targetMl: 2000, unit: "ml", lastUpdated: at(15, 10),
                                        weekHistory: [HistoryEntrySnapshot(date: at(15, 0), amountMl: 800, targetMl: 2000)],
                                        streak: StreakSnapshot(current: 3, todayRegular: false, paused: false, computedOn: at(15, 10)))
        let waiting = [PendingDrink(date: at(14, 23), amountMl: 500, drinkID: kombucha.id),
                       PendingDrink(date: at(15, 9), amountMl: 300, drinkID: kombucha.id),
                       PendingDrink(date: at(15, 9), amountMl: 400, bottle: 1)]
        let shown = written.counting(waiting, now: at(15, 10), calendar: utc)
        #expect(shown.currentMl == 1100)
        #expect(shown.weekHistory.map(\.amountMl) == [1100])
        // La boisson inconnue est estimée : la série reste celle de l'app.
        #expect(shown.streak == written.streak)
        #expect(written.counting([], now: at(15, 10), calendar: utc).currentMl == 800)
    }
}

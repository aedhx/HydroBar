//
//  PendingDrinkDurabilityTests.swift
//  HydroBarTests
//
//  Une prise du widget ne quitte la file qu'une fois écrite au journal : un
//  arrêt de l'app, à n'importe quel moment, ne la perd ni ne la compte deux
//  fois. Le fichier et la file sont vrais, dans un dossier et un domaine jetables.
//

import Combine
import Foundation
import Testing
@testable import HydroBar

@Suite struct PendingDrinkDurabilityTests {
    private let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private let defaults: UserDefaults
    private let queue: PendingDrinkQueue
    private let file: IntakeLogStore

    init() {
        let name = "HydroBarTests.durability.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        queue = PendingDrinkQueue(defaults: defaults)
        file = IntakeLogStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true))
    }

    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute))!
    }

    /// L'app telle qu'elle démarre : le journal relu du disque.
    private func launch(at date: Date) -> HydrationStore {
        var log = IntakeLog()
        if case .loaded(let saved) = file.load() { log = saved }
        return HydrationStore(log: log, persistence: file, calendar: utc, now: { date })
    }

    private func apply(_ store: HydrationStore, recovering: Bool = false) -> [IntakeEvent] {
        store.applyPending(store.waitingDrinks(in: queue, recovering: recovering), from: queue, goalOn: { _ in 2000 })
    }

    private var storedKeys: [String] {
        defaults.dictionaryRepresentation().keys.filter { $0.hasPrefix(PendingDrinkQueue.keyPrefix) || $0 == PendingDrinkQueue.legacyDeltaKey }
    }

    // MARK: - Arrêt de l'app

    /// Lue, pas encore notée : la prise attend toujours.
    @Test func aStopBeforeTheWriteLosesNothing() {
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 250))
        #expect(launch(at: at(15, 10)).waitingDrinks(in: queue).count == 1)
        let relaunched = launch(at: at(15, 11))
        #expect(apply(relaunched).map(\.amountMl) == [250])
        #expect(relaunched.log.events.map(\.date) == [at(15, 9)])
        #expect(storedKeys.isEmpty)
    }

    @Test func aStopBetweenTheWriteAndTheRemovalCountsOnce() throws {
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 250))
        queue.enqueue(PendingDrink(date: at(15, 9, 30), amountMl: 300))
        let stopped = launch(at: at(15, 10))
        let first = try #require(stopped.waitingDrinks(in: queue).first)
        #expect(stopped.addPending(first, goalMl: 2000) != nil)
        #expect(queue.waiting.count == 2)

        let relaunched = launch(at: at(15, 11))
        #expect(apply(relaunched).map(\.amountMl) == [300])
        #expect(relaunched.log.events.map(\.amountMl) == [250, 300])
        #expect(storedKeys.isEmpty)
    }

    /// Notée, puis annulée ou supprimée : la file ne la fait pas revenir.
    @Test func aDrinkRemovedSinceDoesNotComeBack() throws {
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 250))
        let stopped = launch(at: at(15, 10))
        let drink = try #require(stopped.waitingDrinks(in: queue).first)
        #expect(stopped.addPending(drink, goalMl: 2000) != nil)
        #expect(stopped.undo())

        let relaunched = launch(at: at(15, 11))
        #expect(apply(relaunched).isEmpty)
        #expect(relaunched.log.events.isEmpty)
        #expect(storedKeys.isEmpty)
    }

    /// Un niveau déjà noté n'ouvre pas la gourde suivante au relancement.
    @Test func aFinishedBottleIsNotDrunkTwice() throws {
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 800, bottle: 1, bottleCapacityMl: 800))
        let stopped = launch(at: at(15, 10))
        let drink = try #require(stopped.waitingDrinks(in: queue).first)
        #expect(stopped.addPending(drink, goalMl: 2000) != nil)

        let relaunched = launch(at: at(15, 11))
        #expect(apply(relaunched).isEmpty)
        #expect(relaunched.log.events.map(\.bottle) == [1])
        #expect(storedKeys.isEmpty)
    }

    /// À 23 h 50, arrêt, relancement le lendemain : la prise reste d'hier.
    @Test func aDrinkFromBeforeMidnightStaysOnItsDayAfterAStop() {
        queue.enqueue(PendingDrink(date: at(15, 23, 50), amountMl: 250))
        #expect(launch(at: at(15, 23, 55)).waitingDrinks(in: queue).count == 1)
        let relaunched = launch(at: at(16, 8))
        #expect(apply(relaunched).map(\.date) == [at(15, 23, 50)])
        #expect(relaunched.todayTotal == 0)
        #expect(relaunched.log.total(on: at(15, 12), calendar: utc) == 250)
        #expect(storedKeys.isEmpty)
    }

    // MARK: - Tout ce qui est lu sort de la file

    @Test func aLevelAlreadyReachedLeavesTheQueue() {
        let store = launch(at: at(15, 10))
        store.add(amountMl: 400, bottle: 1, goalMl: 2000)
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 200, bottle: 1, bottleCapacityMl: 800))
        #expect(apply(store).isEmpty)
        #expect(store.log.events.map(\.amountMl) == [400])
        #expect(storedKeys.isEmpty)
    }

    /// Sans identifiant, rien ne dirait qu'elles sont déjà notées : elles
    /// sortent dès la lecture, et un arrêt ne les compte jamais deux fois.
    @Test(arguments: ["sans-uuid", UUID().uuidString.lowercased()])
    func anEntryWithoutAnIdentifierCountsOnce(suffix: String) {
        defaults.set(PendingDrink(date: at(15, 9), amountMl: 250).storedValue, forKey: PendingDrinkQueue.keyPrefix + suffix)
        defaults.set(300.0, forKey: PendingDrinkQueue.legacyDeltaKey)
        let store = launch(at: at(15, 10))
        let drinks = store.waitingDrinks(in: queue)
        #expect(drinks.map(\.amountMl) == [250, 300])
        #expect(storedKeys.isEmpty)
        #expect(store.applyPending(drinks, from: queue, goalOn: { _ in 2000 }).count == 2)
        #expect(apply(launch(at: at(15, 11))).isEmpty)
        #expect(launch(at: at(15, 11)).log.events.map(\.amountMl) == [250, 300])
    }

    @Test func anUnreadableEntryLeavesTheQueue() {
        defaults.set("pas une prise", forKey: PendingDrinkQueue.keyPrefix + UUID().uuidString)
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 250))
        #expect(apply(launch(at: at(15, 10))).map(\.amountMl) == [250])
        #expect(storedKeys.isEmpty)
    }

    // MARK: - Écriture impossible

    /// Un fichier à la place du dossier : toute écriture échoue, jusqu'à ce
    /// qu'on le retire.
    private func fillDisk() throws { try Data().write(to: file.directory) }
    private func freeDisk() throws { try FileManager.default.removeItem(at: file.directory) }

    /// Disque plein : la prise est au journal en mémoire, comptée une fois. Elle
    /// attend dans la file que le disque accepte.
    @Test func aFullDiskKeepsTheDrinkWithoutCountingItTwice() throws {
        try fillDisk()
        let store = launch(at: at(15, 10))
        var failures = 0
        store.onSaveError = { _ in failures += 1 }
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 250))
        #expect(apply(store).map(\.amountMl) == [250])
        #expect(failures == 1)
        #expect(queue.waiting.map(store.hasNoted) == [true])
        #expect(apply(store).isEmpty)
        #expect(failures == 2)
        #expect(queue.waiting.count == 1)
        #expect(store.todayTotal == 250)

        try freeDisk()
        #expect(apply(store).isEmpty)
        #expect(failures == 2)
        #expect(storedKeys.isEmpty)
        #expect(store.todayTotal == 250)
        #expect(launch(at: at(15, 11)).log.events.map(\.amountMl) == [250])
    }

    @Test func aStopWhileTheDiskIsFullLosesNothing() throws {
        try fillDisk()
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 250))
        #expect(apply(launch(at: at(15, 10))).count == 1)
        try freeDisk()
        let relaunched = launch(at: at(16, 8))
        #expect(relaunched.log.events.isEmpty)
        #expect(apply(relaunched).map(\.date) == [at(15, 9)])
        #expect(storedKeys.isEmpty)
        #expect(launch(at: at(16, 9)).log.events.map(\.amountMl) == [250])
    }

    /// Supprimée pendant que le disque refuse : elle sort de la file sans
    /// attendre, sinon un arrêt la ferait revenir.
    @Test func aDrinkDeletedWhileTheDiskIsFullDoesNotComeBack() throws {
        try fillDisk()
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 250))
        queue.enqueue(PendingDrink(date: at(15, 9, 30), amountMl: 300))
        let store = launch(at: at(15, 10))
        let deleted = try #require(apply(store).first)
        #expect(store.remove(id: deleted.id) != nil)
        #expect(apply(store).isEmpty)
        #expect(queue.waiting.map(\.amountMl) == [300])

        try freeDisk()
        let relaunched = launch(at: at(15, 11))
        #expect(apply(relaunched).map(\.amountMl) == [300])
        #expect(relaunched.log.events.map(\.amountMl) == [300])
        #expect(storedKeys.isEmpty)
    }

    /// Gourde 1 à 60 %, journal illisible, trois taps en attente : un verre du
    /// widget, « moitié », « finie ». Le journal revient, le disque refuse une
    /// écriture ou toutes. « Moitié », déjà atteint, ne doit pas se rejouer
    /// ensuite sur la gourde suivante.
    @Test(arguments: [1, .max]) func aLevelAlreadyReachedIsNeverReplayedOnTheNextBottle(refusals: Int) throws {
        let begun = IntakeLog(events: [IntakeEvent(date: at(15, 8), amountMl: 480, bottle: 1)])
        let store = launch(at: at(15, 10))
        store.markUnavailable()
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 250))
        queue.enqueue(PendingDrink(date: at(15, 9, 10), amountMl: 400, bottle: 1, bottleCapacityMl: 800))
        queue.enqueue(PendingDrink(date: at(15, 9, 20), amountMl: 800, bottle: 1, bottleCapacityMl: 800))
        #expect(apply(store).isEmpty)
        #expect(queue.waiting.count == 3)

        try fillDisk()
        var failures = 0
        store.onSaveError = { _ in
            failures += 1
            if failures == refusals { try? freeDisk() }
        }
        store.replaceLog(begun, persist: false)
        #expect(apply(store).map(\.amountMl) == [250, 320])
        #expect(failures == (refusals == 1 ? 1 : 2))
        // Seuls les ajouts pas encore écrits attendent, jamais le niveau.
        #expect(queue.waiting.map(\.amountMl) == (refusals == 1 ? [250] : [250, 800]))

        #expect(apply(store).isEmpty)
        if refusals > 1 { try freeDisk() }
        #expect(apply(store).isEmpty)
        #expect(store.log.events.map(\.amountMl) == [480, 250, 320])
        #expect(store.log.events.map(\.bottle) == [1, nil, 1])
        #expect(storedKeys.isEmpty)
        #expect(launch(at: at(15, 11)).log.events.map(\.amountMl) == [480, 250, 320])
    }

    // MARK: - Ordre

    /// À l'instant où la prise s'annonce, elle est déjà dans le fichier et
    /// encore dans la file : aucun arrêt ne tombe entre les deux.
    @Test func theFileIsWrittenBeforeTheQueueIsEmptied() {
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 250))
        queue.enqueue(PendingDrink(date: at(15, 9, 30), amountMl: 300))
        let store = launch(at: at(15, 10))
        var seen: [UUID] = []
        let subscription = store.changes.sink { change in
            guard case .added(let event) = change else { return }
            seen.append(event.id)
            #expect(self.launch(at: self.at(15, 10)).log.events.contains { $0.id == event.id })
            #expect(self.queue.waiting.contains { $0.id == event.id })
        }
        let applied = apply(store)
        subscription.cancel()
        #expect(seen.count == 2)
        #expect(seen == applied.map(\.id))
        #expect(storedKeys.isEmpty)
    }

    // MARK: - Déjà au journal

    /// Après un arrêt juste avant le retrait, l'instantané ne compte pas en
    /// plus du journal une prise qu'il contient déjà.
    @Test func aDrinkAlreadyInTheJournalIsNotStillWaiting() throws {
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 250))
        queue.enqueue(PendingDrink(date: at(15, 9, 30), amountMl: 300))
        let store = launch(at: at(15, 10))
        let first = try #require(queue.waiting.first)
        #expect(!store.hasNoted(first))
        #expect(store.addPending(first, goalMl: 2000) != nil)
        #expect(queue.waiting.filter { !store.hasNoted($0) }.map(\.amountMl) == [300])
        #expect(!store.hasNoted(PendingDrink(date: at(15, 9), amountMl: 250)))
    }

    // MARK: - Ce qui attend encore

    @Test func aDrinkWaitingForICloudStaysInTheQueue() {
        let id = "00000000-0000-4000-8000-000000000001"
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 300, drinkID: id))
        queue.enqueue(PendingDrink(date: at(15, 9, 30), amountMl: 250))
        defaults.set(PendingDrink(date: at(15, 8), amountMl: 200, drinkID: id).storedValue, forKey: PendingDrinkQueue.keyPrefix + "sans-uuid")
        #expect(apply(launch(at: at(15, 10)), recovering: true).map(\.amountMl) == [250])
        #expect(queue.waiting.map(\.amountMl) == [200, 300])
        #expect(apply(launch(at: at(15, 11))).map(\.amountMl) == [200, 300])
        #expect(storedKeys.isEmpty)
    }

    /// Un refus d'écrire ne retire rien, même d'une liste déjà lue.
    @Test func aReadOnlyJournalNeverEmptiesTheQueue() {
        queue.enqueue(PendingDrink(date: at(15, 9), amountMl: 250))
        let store = launch(at: at(15, 10))
        let drinks = store.waitingDrinks(in: queue)
        store.markUnavailable()
        #expect(store.waitingDrinks(in: queue).isEmpty)
        #expect(store.applyPending(drinks, from: queue, goalOn: { _ in 2000 }).isEmpty)
        #expect(queue.waiting.map(\.amountMl) == [250])
    }
}

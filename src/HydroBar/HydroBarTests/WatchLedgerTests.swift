//
//  WatchLedgerTests.swift
//  HydroBarTests
//
//  Ce que la montre affiche : le dernier état reçu de l'iPhone, corrigé des
//  gestes qu'il n'a pas encore confirmés.
//

import Testing
import Foundation
@testable import HydroBar

struct WatchLedgerTests {

    private let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func at(_ hour: Int, _ minute: Int = 0, day: Int = 15) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute))!
    }

    private let coffee = SnapshotDrink(id: "coffee", name: "Café", symbol: "cup.and.saucer.fill", tintHex: 0x8b5a2b, factor: 0.5)

    private func drink(_ date: Date, id: UUID = UUID(), ml: Double = 250, countedMl: Double? = nil) -> WatchDrink {
        WatchDrink(id: id, date: date, ml: ml, countedMl: countedMl ?? ml, drinkID: "water", name: "", symbol: "drop.fill", tintHex: 0x0a84ff)
    }

    private func state(_ date: Date, total: Double = 0, drinks: [WatchDrink] = [], acknowledged: [UUID] = [],
                       streak: Int? = nil, regular: Bool = false, version: Int = WatchState.currentVersion,
                       sentAt sendingDate: Date? = nil) -> WatchState {
        let yesterday = utc.date(byAdding: .day, value: -1, to: utc.startOfDay(for: date))!
        let snapshot = HydrationSnapshot(
            currentMl: total, targetMl: 2000, unit: "cl", lastUpdated: date,
            weekHistory: [HistoryEntrySnapshot(date: yesterday, amountMl: 1800, targetMl: 2000),
                          HistoryEntrySnapshot(date: utc.startOfDay(for: date), amountMl: total, targetMl: 2000)],
            drinks: [coffee],
            streak: streak.map { StreakSnapshot(current: $0, todayRegular: regular, paused: false, computedOn: date) })
        return WatchState(version: version, sentAt: sendingDate ?? date, snapshot: snapshot, drinks: drinks, acknowledged: acknowledged)
    }

    private func ledger(_ state: WatchState) -> WatchLedger {
        var ledger = WatchLedger()
        ledger.receive(state)
        return ledger
    }

    /// `#require` n'accepte pas d'appel qui modifie sa cible.
    private func note(_ ml: Double, _ drinkID: String?, at date: Date, in ledger: inout WatchLedger) throws -> UUID {
        let id = ledger.add(ml: ml, drinkID: drinkID, now: date)
        return try #require(id)
    }

    private func total(_ ledger: WatchLedger, _ date: Date) -> Double? {
        ledger.snapshot(at: date, calendar: utc)?.currentMl
    }

    private func ids(_ ledger: WatchLedger, _ date: Date) -> [UUID] {
        ledger.drinks(at: date, calendar: utc).map(\.id)
    }

    /// La case du jour, seule : elle ne doit pas se dédoubler.
    private func todayBoxes(_ ledger: WatchLedger, _ date: Date) -> [Double]? {
        ledger.snapshot(at: date, calendar: utc)?.weekHistory.filter { utc.isDate($0.date, inSameDayAs: date) }.map(\.amountMl)
    }

    // MARK: - Messages

    @Test func aStateSurvivesTheTrip() throws {
        let glass = drink(at(9))
        let sent = state(at(10), total: 250, drinks: [glass], acknowledged: [glass.id], streak: 3)
        let message = WatchPayload.encode(sent)
        #expect(message.count == 1)
        #expect(PropertyListSerialization.propertyList(message, isValidFor: .binary))
        let received = try #require(WatchPayload.state(from: message))
        #expect(received.version == 1 && received.sentAt == sent.sentAt)
        #expect(received.drinks == [glass] && received.acknowledged == [glass.id])
        #expect(received.snapshot.currentMl == 250 && received.snapshot.targetMl == 2000)
        #expect(received.snapshot.streak == sent.snapshot.streak && received.snapshot.drinks == [coffee])
        #expect(WatchPayload.outbox(from: message) == nil)
    }

    @Test func anOutboxSurvivesTheTrip() {
        let glass = UUID()
        let date = at(9).addingTimeInterval(0.123_456)
        let sent = WatchOutbox(commands: [.add(id: glass, date: date, ml: 236.588_236_5, drinkID: nil),
                                          .add(id: UUID(), date: date, ml: 250, drinkID: "coffee"),
                                          .remove(id: UUID(), drink: glass)])
        let message = WatchPayload.encode(sent)
        #expect(message.count == 1)
        #expect(PropertyListSerialization.propertyList(message, isValidFor: .binary))
        #expect(WatchPayload.outbox(from: message) == sent)
        #expect(WatchPayload.state(from: message) == nil)
    }

    @Test func aGestureIsNamedByItsOwnIdentifier() {
        let (gesture, glass) = (UUID(), UUID())
        #expect(WatchCommand.add(id: glass, date: at(9), ml: 250, drinkID: nil).id == glass)
        #expect(WatchCommand.remove(id: gesture, drink: glass).id == gesture)
    }

    @Test func aStateFromANewerVersionIsRefused() {
        #expect(WatchPayload.state(from: WatchPayload.encode(state(at(10), version: WatchState.currentVersion + 1))) == nil)
    }

    @Test func anUnreadableMessageIsRefused() {
        #expect(WatchPayload.state(from: [:]) == nil)
        #expect(WatchPayload.outbox(from: [:]) == nil)
        let garbled = WatchPayload.encode(state(at(10))).mapValues { _ in Data("{".utf8) as Any }
        #expect(WatchPayload.state(from: garbled) == nil)
    }

    /// La montre peut être arrêtée avant d'avoir transmis : tout est enregistré.
    @Test func theLedgerSurvivesARestart() throws {
        let old = drink(at(9))
        var ledger = ledger(state(at(10), total: 250, drinks: [old]))
        let added = try note(300, nil, at: at(11), in: &ledger)
        ledger.remove(drink: old.id)
        let restored = try JSONDecoder().decode(WatchLedger.self, from: JSONEncoder().encode(ledger))
        #expect(restored.outbox == ledger.outbox)
        #expect(restored.outbox.commands.count == 2)
        #expect(total(restored, at(12)) == 300)
        #expect(ids(restored, at(12)) == [added])
    }

    /// L'état se redemande à l'iPhone, les verres en attente non.
    @Test func anUnreadableSavedStateKeepsTheQueue() throws {
        var ledger = ledger(state(at(10), total: 250))
        _ = try note(300, nil, at: at(11), in: &ledger)
        var saved = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(ledger)) as? [String: Any])
        saved["state"] = ["version": 1]
        let restored = try JSONDecoder().decode(WatchLedger.self, from: JSONSerialization.data(withJSONObject: saved))
        #expect(restored.state == nil)
        #expect(restored.outbox == ledger.outbox)

        let empty = try JSONDecoder().decode(WatchLedger.self, from: JSONEncoder().encode(WatchLedger()))
        #expect(empty.state == nil && empty.outbox.commands.isEmpty)
    }

    // MARK: - Ajouter

    @Test func nothingCanBeAddedBeforeTheFirstState() {
        var ledger = WatchLedger()
        let id = ledger.add(ml: 250, drinkID: nil, now: at(9))
        #expect(id == nil)
        #expect(ledger.outbox.commands.isEmpty)
        #expect(ledger.snapshot(at: at(9), calendar: utc) == nil)
        #expect(ledger.drinks(at: at(9), calendar: utc).isEmpty)
    }

    @Test(arguments: [0, -1, .nan, .infinity, HydrationSnapshot.maxTapMl + 1])
    func anInvalidVolumeIsRefused(ml: Double) {
        var ledger = ledger(state(at(10)))
        let id = ledger.add(ml: ml, drinkID: nil, now: at(11))
        #expect(id == nil)
        #expect(ledger.outbox.commands.isEmpty)
    }

    @Test func theLargestVolumeIsAccepted() {
        var ledger = ledger(state(at(10)))
        let id = ledger.add(ml: HydrationSnapshot.maxTapMl, drinkID: nil, now: at(11))
        #expect(id != nil)
    }

    @Test func aQueuedDrinkCountsRightAwayWithItsShare() throws {
        var ledger = ledger(state(at(10), total: 500))
        let water = try note(250, nil, at: at(11), in: &ledger)
        let cup = try note(200, "coffee", at: at(11, 5), in: &ledger)
        #expect(ledger.outbox.commands == [.add(id: water, date: at(11), ml: 250, drinkID: nil),
                                           .add(id: cup, date: at(11, 5), ml: 200, drinkID: "coffee")])
        #expect(total(ledger, at(12)) == 850)
        #expect(todayBoxes(ledger, at(12)) == [850])
        #expect(ledger.drinks(at: at(12), calendar: utc) == [
            WatchDrink(id: cup, date: at(11, 5), ml: 200, countedMl: 100, drinkID: "coffee", name: "Café",
                       symbol: "cup.and.saucer.fill", tintHex: 0x8b5a2b),
            drink(at(11), id: water)
        ])
        #expect(ledger.isWaiting(water) && ledger.isWaiting(cup))
    }

    /// L'état contient déjà la prise, mais pas sa confirmation.
    @Test func aDrinkAlreadyInTheStateIsNotCountedTwice() throws {
        var ledger = ledger(state(at(10)))
        let glass = try note(250, nil, at: at(11), in: &ledger)
        ledger.receive(state(at(11, 1), total: 250, drinks: [drink(at(11), id: glass)]))
        #expect(ledger.outbox.commands.count == 1)
        #expect(total(ledger, at(12)) == 250)
        #expect(ids(ledger, at(12)) == [glass])
        #expect(!ledger.isWaiting(glass))
    }

    @Test func drinksAreListedLatestFirst() throws {
        let (early, late) = (drink(at(8)), drink(at(11)))
        var ledger = ledger(state(at(11), total: 500, drinks: [late, early]))
        // L'horloge de la montre retarde : sa prise tombe entre les deux.
        let between = try note(250, nil, at: at(10), in: &ledger)
        #expect(ids(ledger, at(12)) == [late.id, between, early.id])
    }

    @Test func passingHalfTheGoalOnTheWristAdvancesTheStreak() {
        var ledger = ledger(state(at(10), total: 900, streak: 3))
        _ = ledger.add(ml: 250, drinkID: nil, now: at(11))
        #expect(ledger.snapshot(at: at(12), calendar: utc)?.streak?.current == 4)
    }

    // MARK: - Retirer

    @Test func aRemovedDrinkGivesBackItsShare() {
        let (cup, glass) = (drink(at(9), ml: 200, countedMl: 100), drink(at(8)))
        var ledger = ledger(state(at(10), total: 350, drinks: [cup, glass]))
        ledger.remove(drink: cup.id)
        #expect(total(ledger, at(12)) == 250)
        #expect(todayBoxes(ledger, at(12)) == [250])
        #expect(ledger.snapshot(at: at(12), calendar: utc)?.weekHistory.map(\.amountMl) == [1800, 250])
        #expect(ids(ledger, at(12)) == [glass.id])
    }

    /// Un champ ajouté plus tard à l'instantané et oublié par le retrait
    /// ferait échouer ce test : tous sont remplis, puis comparés un à un.
    @Test func aRemovalKeepsEveryOtherField() throws {
        let glass = drink(at(9))
        let full = HydrationSnapshot(
            currentMl: 1250, targetMl: 2000, unit: "oz", lastUpdated: at(10),
            weekHistory: [HistoryEntrySnapshot(date: at(0), amountMl: 1250, targetMl: 2000)],
            presetsMl: [200, 330], presets: [.water(200)], drinks: [coffee],
            streak: StreakSnapshot(current: 4, todayRegular: true, paused: false, computedOn: at(10)),
            ringTheme: "forest", estimatedMl: 40)
        var ledger = ledger(WatchState(version: 1, sentAt: at(10), snapshot: full, drinks: [glass], acknowledged: []))
        ledger.remove(drink: glass.id)
        let shown = try #require(ledger.snapshot(at: at(12), calendar: utc))
        #expect(shown.currentMl == 1000)
        for (before, after) in zip(Mirror(reflecting: full).children, Mirror(reflecting: shown).children) {
            let field = before.label ?? ""
            // Champ du commit suivant, partagé avec la version 1 ; rempli dans celui d'après.
            guard field != "goalsAhead" else { continue }
            let value = String(describing: before.value)
            #expect(value != "nil", "\(field) : à remplir dans ce test")
            guard !["currentMl", "weekHistory"].contains(field) else { continue }
            #expect(String(describing: after.value) == value, "\(field)")
        }
    }

    @Test func theTotalNeverGoesBelowZero() {
        let glass = drink(at(9), ml: 500)
        var ledger = ledger(state(at(10), total: 300, drinks: [glass]))
        ledger.remove(drink: glass.id)
        #expect(total(ledger, at(12)) == 0)
        #expect(todayBoxes(ledger, at(12)) == [0])
    }

    /// Noté à 23:59:58, confirmé par un état du nouveau jour qui ne le liste
    /// plus, annulé à 00:00:02 : l'iPhone doit quand même le retirer.
    @Test func aDrinkCancelledJustAfterMidnightIsStillRemoved() throws {
        let midnight = at(0, day: 16)
        var ledger = ledger(state(at(23), total: 500))
        let glass = try note(250, nil, at: midnight.addingTimeInterval(-2), in: &ledger)
        ledger.receive(state(midnight.addingTimeInterval(1), acknowledged: [glass]))
        #expect(ledger.outbox.commands.isEmpty)

        ledger.remove(drink: glass)
        ledger.remove(drink: glass)
        #expect(ledger.outbox.commands.count == 1)
        #expect(total(ledger, midnight.addingTimeInterval(3)) == 0)
        #expect(WatchInbox.plan(ledger.outbox, known: [glass], deleted: [], acknowledged: [glass]).removes == [glass])
    }

    /// « Annuler » reste proposé après la réponse de l'iPhone : le verre est
    /// alors dans l'état, plus dans la file.
    @Test func aDrinkConfirmedMeanwhileCanStillBeUndone() throws {
        var ledger = ledger(state(at(10), total: 500))
        let cup = try note(200, "coffee", at: at(10, 1), in: &ledger)
        ledger.receive(state(at(10, 2), total: 600, drinks: [drink(at(10, 1), id: cup, ml: 200, countedMl: 100)], acknowledged: [cup]))
        #expect(ledger.outbox.commands.isEmpty && total(ledger, at(10, 2)) == 600)
        ledger.remove(drink: cup)
        #expect(total(ledger, at(10, 2)) == 500 && ids(ledger, at(10, 2)).isEmpty)
        #expect(WatchInbox.plan(ledger.outbox, known: [cup], deleted: [], acknowledged: [cup]).removes == [cup])
    }

    @Test func removingAnUnknownDrinkLeavesTheDisplay() {
        let glass = drink(at(9))
        var ledger = ledger(state(at(10), total: 250, drinks: [glass]))
        ledger.remove(drink: UUID())
        #expect(total(ledger, at(12)) == 250)
        #expect(ids(ledger, at(12)) == [glass.id])
    }

    @Test func removingTwiceQueuesOneGesture() {
        let glass = drink(at(9))
        var ledger = ledger(state(at(10), total: 500, drinks: [glass, drink(at(8))]))
        ledger.remove(drink: glass.id)
        ledger.remove(drink: glass.id)
        #expect(ledger.outbox.commands.count == 1)
        #expect(total(ledger, at(12)) == 250)
    }

    /// Rien ne s'affiche, mais l'iPhone a peut-être déjà reçu l'ajout : les
    /// deux gestes partent.
    @Test func aQueuedDrinkRemovedCancelsOutButBothGesturesStay() throws {
        var ledger = ledger(state(at(10), total: 500, streak: 3))
        let glass = try note(600, nil, at: at(11), in: &ledger)
        ledger.remove(drink: glass)
        #expect(total(ledger, at(12)) == 500)
        #expect(ledger.snapshot(at: at(12), calendar: utc)?.streak?.current == 3)
        #expect(ids(ledger, at(12)).isEmpty)
        #expect(ledger.outbox.commands.count == 2)
        let gestures = ledger.outbox.commands.map(\.id)

        ledger.receive(state(at(11, 1), total: 500, acknowledged: gestures))
        #expect(ledger.outbox.commands.isEmpty)
        #expect(total(ledger, at(12)) == 500)
    }

    /// La montre ne connaît pas les jours passés : elle ne refait pas la série.
    @Test func aRemovalLeavesTheReceivedStreak() {
        let (glass, small) = (drink(at(9), ml: 600), drink(at(8), ml: 100))
        var regular = ledger(state(at(10), total: 1100, drinks: [glass], streak: 4, regular: true))
        regular.remove(drink: glass.id)
        #expect(total(regular, at(12)) == 500)
        #expect(regular.snapshot(at: at(12), calendar: utc)?.streak == regular.state?.snapshot.streak)

        // Un ajout en file passe la moitié ; avec un retrait, la série reste celle reçue.
        var mixed = ledger(state(at(10), total: 900, drinks: [small], streak: 3))
        _ = mixed.add(ml: 400, drinkID: nil, now: at(11))
        mixed.remove(drink: small.id)
        #expect(total(mixed, at(12)) == 1200)
        #expect(mixed.snapshot(at: at(12), calendar: utc)?.streak == mixed.state?.snapshot.streak)
    }

    // MARK: - Minuit

    @Test func yesterdaysStateStartsTodayFromZero() throws {
        let glass = drink(at(22), ml: 1500)
        var ledger = ledger(state(at(22, 30), total: 1500, drinks: [glass], streak: 4, regular: true))
        let late = try note(250, nil, at: at(23, 50), in: &ledger)
        #expect(total(ledger, at(23, 55)) == 1750)

        let morning = at(8, day: 16)
        #expect(total(ledger, morning) == 0)
        #expect(ids(ledger, morning).isEmpty)
        #expect(ledger.snapshot(at: morning, calendar: utc)?.streak?.todayRegular == false)
        // La prise d'hier attend toujours son départ.
        #expect(ledger.isWaiting(late))

        let first = try note(300, nil, at: morning, in: &ledger)
        #expect(total(ledger, at(9, day: 16)) == 300)
        #expect(todayBoxes(ledger, at(9, day: 16)) == [300])
        #expect(ids(ledger, at(9, day: 16)) == [first])
    }

    /// Une prise d'hier retirée ce matin ne se retranche pas du jour neuf.
    @Test func removingYesterdaysDrinkDoesNotTouchToday() {
        let glass = drink(at(22), ml: 500)
        var ledger = ledger(state(at(22, 30), total: 500, drinks: [glass]))
        ledger.remove(drink: glass.id)
        #expect(todayBoxes(ledger, at(7, day: 16)) == [])
        _ = ledger.add(ml: 300, drinkID: nil, now: at(8, day: 16))
        #expect(total(ledger, at(9, day: 16)) == 300)
        #expect(ledger.outbox.commands.count == 2)
    }

    /// Paris, 20:00 : à Tokyo il est déjà 3:00 le lendemain, mais le total reçu
    /// compte encore le verre de 10:00. Il se retranche.
    @Test func aRemovalStillCountsAfterChangingTimeZone() {
        func calendar(_ zone: String) -> Calendar {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: zone)!
            return calendar
        }
        let (paris, tokyo) = (calendar("Europe/Paris"), calendar("Asia/Tokyo"))
        let evening = paris.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 20))!
        let glass = drink(evening.addingTimeInterval(-10 * 3600))
        var ledger = ledger(state(evening, total: 750, drinks: [drink(evening, ml: 500), glass]))
        ledger.remove(drink: glass.id)
        let later = evening.addingTimeInterval(3600)
        #expect(ledger.snapshot(at: later, calendar: paris)?.currentMl == 500)
        #expect(ledger.snapshot(at: later, calendar: tokyo)?.currentMl == 500)
    }

    // MARK: - Recevoir

    @Test func onlyConfirmedGesturesLeaveTheQueue() throws {
        var ledger = ledger(state(at(10)))
        let first = try note(250, nil, at: at(11), in: &ledger)
        let second = try note(300, nil, at: at(11, 1), in: &ledger)
        ledger.receive(state(at(11, 2), total: 250, drinks: [drink(at(11), id: first)], acknowledged: [first]))
        #expect(ledger.outbox.commands.map(\.id) == [second])
        #expect(!ledger.isWaiting(first) && ledger.isWaiting(second))
        #expect(total(ledger, at(12)) == 550)
        #expect(ids(ledger, at(12)) == [second, first])
    }

    @Test func anOlderStateIsIgnoredButItsConfirmationsCount() throws {
        var ledger = ledger(state(at(10)))
        let glass = try note(250, nil, at: at(11), in: &ledger)
        ledger.receive(state(at(11, 5), total: 250, drinks: [drink(at(11), id: glass)]))
        ledger.receive(state(at(11, 2), total: 999, acknowledged: [glass]))
        #expect(ledger.state?.sentAt == at(11, 5))
        #expect(total(ledger, at(12)) == 250)
        #expect(ledger.outbox.commands.isEmpty)
    }

    /// L'horloge de l'iPhone avançait, elle est remise à l'heure : ses états
    /// restent les plus récents, le verre confirmé reste affiché.
    @Test(arguments: [2.0, 7 * 24])
    func aClockSetBackKeepsTheConfirmedDrink(hours: Double) throws {
        let fast = state(at(12).addingTimeInterval(hours * 3600), total: 400)
        var ledger = ledger(fast)
        let glass = try note(250, nil, at: at(12), in: &ledger)

        let answer = state(at(12, 1), total: 250, drinks: [drink(at(12), id: glass)], acknowledged: [glass],
                           sentAt: WatchState.nextSentAt(now: at(12, 1), last: fast.sentAt))
        ledger.receive(answer)
        #expect(ledger.state?.sentAt == answer.sentAt)
        #expect(ledger.outbox.commands.isEmpty)
        #expect(total(ledger, at(12, 2)) == 250)
        #expect(ids(ledger, at(12, 2)) == [glass])
    }

    @Test func aStateTwoDaysLateIsIgnored() {
        let glass = drink(at(9))
        var ledger = ledger(state(at(10), total: 250, drinks: [glass]))
        ledger.receive(state(at(10, day: 13), total: 999))
        #expect(ledger.state?.sentAt == at(10))
        #expect(total(ledger, at(12)) == 250)
        #expect(ids(ledger, at(12)) == [glass.id])
    }

    @Test func sendingDatesAlwaysGrow() {
        #expect(WatchState.nextSentAt(now: at(10), last: nil) == at(10))
        #expect(WatchState.nextSentAt(now: at(10), last: at(9)) == at(10))
        var last = at(10)
        for now in [at(10), at(10), at(8), at(10, day: 8)] {
            let next = WatchState.nextSentAt(now: now, last: last)
            #expect(next > last && next.timeIntervalSince(last) < 0.01)
            last = next
        }
    }

    /// L'iPhone garde 200 confirmations : après une longue absence, celle de
    /// l'ajout peut manquer. Celle du retrait suffit, sans quoi le verre
    /// supprimé reviendrait à l'écran.
    @Test func aConfirmedRemovalTakesItsAddWithIt() throws {
        var ledger = ledger(state(at(10)))
        let glass = try note(250, nil, at: at(11), in: &ledger)
        ledger.remove(drink: glass)
        let removal = try #require(ledger.outbox.commands.last?.id)
        ledger.receive(state(at(11, 1), acknowledged: [removal]))
        #expect(ledger.outbox.commands.isEmpty)
        #expect(total(ledger, at(12)) == 0)
    }
}

//
//  WatchQuickAddTests.swift
//  HydroBarTests
//
//  Siri et le bouton Action de la montre : ce qui est noté, quand rien ne
//  l'est, et ce que la réponse annonce.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

struct WatchQuickAddTests {
    private let now = utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 12))!
    private let coffee = SnapshotPreset(ml: 200, drinkID: "coffee", name: "Café", symbol: "mug.fill", tintHex: 0x8b5a2b, factor: 0.5)

    private struct DiskFull: Error {}

    private func state(total: Double = 0, target: Double = 2000, keys: [SnapshotPreset] = [.water(250), .water(500)],
                       drinks: [WatchDrink] = [], acknowledged: [UUID] = [], at date: Date? = nil, sentAfter seconds: Double = 0) -> WatchState {
        let kind = SnapshotDrink(id: "coffee", name: "Café", symbol: "mug.fill", tintHex: 0x8b5a2b, factor: 0.5)
        return WatchState(version: 1, sentAt: now.addingTimeInterval(seconds),
                          snapshot: HydrationSnapshot(currentMl: total, targetMl: target, unit: "cl", lastUpdated: date ?? now, weekHistory: [],
                                                      presets: keys, drinks: [kind]),
                          drinks: drinks, acknowledged: acknowledged)
    }

    private func ledger(_ state: WatchState) -> WatchLedger {
        var ledger = WatchLedger()
        ledger.receive(state)
        return ledger
    }

    private func siri(after seconds: Double = 0) -> WatchQuickAdd.Request {
        WatchQuickAdd.Request(precise: nil, now: now.addingTimeInterval(seconds))
    }

    private func note(_ request: WatchQuickAdd.Request, in ledger: WatchLedger?) throws -> (ledger: WatchLedger, drink: WatchDrink) {
        try WatchQuickAdd.note(request, in: ledger, calendar: utc) { _ in }
    }

    private func answer(_ noted: (ledger: WatchLedger, drink: WatchDrink)) throws -> WatchQuickAdd.Answer {
        try #require(WatchQuickAdd.answer(for: noted.drink, in: noted.ledger, at: now, calendar: utc))
    }

    // MARK: - Ce qui est noté

    @Test func theFirstKeyIsLoggedWithItsAmountAndDrink() throws {
        let noted = try note(siri(), in: ledger(state(keys: [coffee, .water(500)])))
        #expect(noted.drink.ml == 200 && noted.drink.drinkID == "coffee" && noted.drink.name == "Café")
        #expect(noted.ledger.outbox.commands == [.add(id: noted.drink.id, date: now, ml: 200, drinkID: "coffee")])
    }

    /// Même forme que la touche de l'écran : l'eau part sans boisson.
    @Test func waterIsSentWithoutADrink() throws {
        let noted = try note(siri(), in: ledger(state()))
        #expect(noted.ledger.outbox.commands == [.add(id: noted.drink.id, date: now, ml: 250, drinkID: nil)])
        #expect(noted.drink.name.isEmpty)
    }

    @Test func whatIsSavedIsWhatIsReturned() throws {
        var saved: WatchLedger?
        let noted = try WatchQuickAdd.note(siri(), in: ledger(state()), calendar: utc) { saved = $0 }
        #expect(saved?.outbox == noted.ledger.outbox)
        #expect(saved?.outbox.commands.count == 1)
    }

    @Test func twoQuickRequestsAreTwoDrinks() throws {
        let first = try note(siri(), in: ledger(state()))
        let second = try note(siri(), in: first.ledger)
        #expect(second.ledger.outbox.commands.count == 2)
        #expect(first.drink.id != second.drink.id)
    }

    // MARK: - Rien n'est noté

    @Test func anUnreadableFileAsksToUnlockTheWatch() {
        #expect(throws: WatchQuickAdd.Refusal.locked) { try note(siri(), in: nil) }
    }

    @Test func withoutAStateThePhoneMustBeOpened() {
        #expect(throws: WatchQuickAdd.Refusal.noState) { try note(siri(), in: WatchLedger()) }
    }

    @Test func aDrinkThatCannotBeSavedIsRefused() {
        #expect(throws: WatchQuickAdd.Refusal.notSaved) {
            try WatchQuickAdd.note(siri(), in: ledger(state()), calendar: utc) { _ in throw DiskFull() }
        }
    }

    // MARK: - Le bouton Action relancé

    @Test func theSamePressIsLoggedOnce() throws {
        let press = now.addingTimeInterval(-0.4)
        let first = try note(.init(precise: press, now: now), in: ledger(state()))
        let again = try note(.init(precise: press, now: now.addingTimeInterval(5)), in: first.ledger)
        #expect(again.drink.id == first.drink.id)
        #expect(again.ledger.outbox == first.ledger.outbox)
        #expect(first.drink.date == press)
    }

    /// L'iPhone l'a déjà : elle n'est plus dans la file, mais dans l'état.
    @Test func aPressAlreadyInTheStateIsNotLoggedAgain() throws {
        let press = now.addingTimeInterval(-0.4)
        var (ledger, drink) = try note(.init(precise: press, now: now), in: ledger(state()))
        ledger.receive(state(total: 250, drinks: [drink], acknowledged: [drink.id], sentAfter: 1))
        let again = try note(.init(precise: press, now: now.addingTimeInterval(5)), in: ledger)
        #expect(again.drink.id == drink.id)
        #expect(again.ledger.outbox.commands.isEmpty)
    }

    @Test func aCancelledPressDoesNotComeBack() throws {
        let press = now.addingTimeInterval(-0.4)
        var (ledger, drink) = try note(.init(precise: press, now: now), in: ledger(state()))
        ledger.remove(drink: drink.id)
        let again = try note(.init(precise: press, now: now.addingTimeInterval(5)), in: ledger)
        #expect(!again.ledger.holds(drink.id))
        #expect(again.ledger.outbox == ledger.outbox)
    }

    @Test func twoPressesInARowAreTwoDrinks() throws {
        let first = try note(.init(precise: now.addingTimeInterval(-0.4), now: now), in: ledger(state()))
        let second = try note(.init(precise: now.addingTimeInterval(-0.1), now: now), in: first.ledger)
        #expect(second.ledger.outbox.commands.count == 2)
    }

    /// Une heure qui n'est pas celle de cet appui ferait passer un verre pour
    /// un autre : elle est ignorée.
    @Test(arguments: [-3_600.0, -61, 1])
    func aTimestampFromAnotherMomentIsIgnored(_ offset: Double) {
        let request = WatchQuickAdd.Request(precise: now.addingTimeInterval(offset), now: now)
        let other = WatchQuickAdd.Request(precise: now.addingTimeInterval(offset), now: now)
        #expect(request.date == now)
        #expect(request.id != other.id)
    }

    // MARK: - La réponse

    @Test func theAnswerGivesTheNewTotal() throws {
        let answer = try answer(note(siri(), in: ledger(state(total: 1_200))))
        #expect(answer.snapshot.currentMl == 1_450)
        #expect(answer.drink.ml == 250)
        #expect(!answer.reachesGoal)
    }

    @Test func theAnswerTellsTheGoalOnlyWhenThisDrinkReachesIt() throws {
        #expect(try answer(note(siri(), in: ledger(state(total: 1_750)))).reachesGoal)
        #expect(try !answer(note(siri(), in: ledger(state(total: 2_000)))).reachesGoal)
        // Un café de 20 cl compte pour 10 cl.
        #expect(try !answer(note(siri(), in: ledger(state(total: 1_850, keys: [coffee])))).reachesGoal)
        #expect(try answer(note(siri(), in: ledger(state(total: 1_900, keys: [coffee])))).reachesGoal)
        #expect(try !answer(note(siri(), in: ledger(state(total: 2_050, keys: [coffee])))).reachesGoal)
    }

    /// App lancée à froid : l'état de l'iPhone arrive après le geste.
    @Test func theAnswerFollowsAStateReceivedMeanwhile() throws {
        var noted = try note(siri(), in: ledger(state(total: 0)))
        noted.ledger.receive(state(total: 1_800, sentAfter: 1))
        let answer = try answer(noted)
        #expect(answer.snapshot.currentMl == 2_050)
        #expect(answer.reachesGoal)
    }

    /// Retirée entre-temps sur l'iPhone, elle n'a rien fait franchir.
    @Test func aDrinkRemovedMeanwhileReachesNothing() throws {
        var noted = try note(siri(), in: ledger(state(total: 1_800)))
        noted.ledger.receive(state(total: 2_100, acknowledged: [noted.drink.id], sentAfter: 1))
        #expect(try !answer(noted).reachesGoal)
    }

    @Test func yesterdaysStateStartsTodayFromZero() throws {
        let answer = try answer(note(siri(), in: ledger(state(total: 1_900, at: now.addingTimeInterval(-86_400)))))
        #expect(answer.snapshot.currentMl == 250)
        #expect(!answer.reachesGoal)
    }

    // MARK: - L'ordre

    private final class Steps { var names: [String] = [] }

    @MainActor private func run(_ steps: Steps, refusals: [WatchQuickAdd.Refusal]) async throws -> WatchDrink {
        var refusals = refusals
        let drink = try note(siri(), in: ledger(state())).drink
        return try await WatchQuickAdd.run {
            steps.names.append("note")
            if !refusals.isEmpty { throw refusals.removeFirst() }
            return drink
        } connect: {
            steps.names.append("connect")
        }
    }

    @Test func theDrinkIsLoggedBeforeWaitingForThePhone() async throws {
        let steps = Steps()
        _ = try await run(steps, refusals: [])
        #expect(steps.names == ["note", "connect"])
    }

    /// L'état de l'iPhone attendait peut-être l'activation de la session.
    @Test func aRefusalIsTriedOnceMoreAfterTheConnection() async throws {
        let steps = Steps()
        _ = try await run(steps, refusals: [.noState])
        #expect(steps.names == ["note", "connect", "note"])
    }

    @Test func aSecondRefusalIsTheAnswer() async throws {
        let steps = Steps()
        await #expect(throws: WatchQuickAdd.Refusal.noState) { _ = try await run(steps, refusals: [.noState, .noState]) }
        #expect(steps.names == ["note", "connect", "note"])
    }
}

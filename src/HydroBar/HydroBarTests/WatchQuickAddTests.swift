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

    private func note(in ledger: WatchLedger?) throws -> (ledger: WatchLedger, drink: WatchDrink) {
        try WatchQuickAdd.note(at: now, in: ledger, calendar: utc) { _ in }
    }

    private func answer(_ noted: (ledger: WatchLedger, drink: WatchDrink)) throws -> WatchQuickAdd.Answer {
        try #require(WatchQuickAdd.answer(for: noted.drink, in: noted.ledger, at: now, calendar: utc))
    }

    // MARK: - Ce qui est noté

    @Test func theFirstKeyIsLoggedWithItsAmountAndDrink() throws {
        let noted = try note(in: ledger(state(keys: [coffee, .water(500)])))
        #expect(noted.drink.ml == 200 && noted.drink.drinkID == "coffee" && noted.drink.name == "Café")
        #expect(noted.ledger.outbox.commands == [.add(id: noted.drink.id, date: now, ml: 200, drinkID: "coffee")])
    }

    /// Même forme que la touche de l'écran : l'eau part sans boisson.
    @Test func waterIsSentWithoutADrink() throws {
        let noted = try note(in: ledger(state()))
        #expect(noted.ledger.outbox.commands == [.add(id: noted.drink.id, date: now, ml: 250, drinkID: nil)])
        #expect(noted.drink.name.isEmpty)
    }

    @Test func whatIsSavedIsWhatIsReturned() throws {
        var saved: WatchLedger?
        let noted = try WatchQuickAdd.note(at: now, in: ledger(state()), calendar: utc) { saved = $0 }
        #expect(saved?.outbox == noted.ledger.outbox)
        #expect(saved?.outbox.commands.count == 1)
    }

    /// Rien ne dit qu'une exécution en répète une autre : chacune est une
    /// prise, même au même instant (raccourci « deux verres »).
    @Test func twoRunsAreTwoDrinks() throws {
        let first = try note(in: ledger(state()))
        let second = try note(in: first.ledger)
        #expect(second.ledger.outbox.commands.count == 2)
        #expect(first.drink.id != second.drink.id)
    }

    // MARK: - Rien n'est noté

    @Test func anUnreadableFileAsksToUnlockTheWatch() {
        #expect(throws: WatchQuickAdd.Refusal.locked) { try note(in: nil) }
    }

    @Test func withoutAStateThePhoneMustBeOpened() {
        #expect(throws: WatchQuickAdd.Refusal.noState) { try note(in: WatchLedger()) }
    }

    @Test func aDrinkThatCannotBeSavedIsRefused() {
        #expect(throws: WatchQuickAdd.Refusal.notSaved) {
            try WatchQuickAdd.note(at: now, in: ledger(state()), calendar: utc) { _ in throw DiskFull() }
        }
    }

    // MARK: - La réponse

    @Test func theAnswerGivesTheNewTotal() throws {
        let answer = try answer(note(in: ledger(state(total: 1_200))))
        #expect(answer.snapshot.currentMl == 1_450)
        #expect(answer.drink.ml == 250)
        #expect(answer.outcome == .added)
    }

    @Test func theAnswerTellsTheGoalOnlyWhenThisDrinkReachesIt() throws {
        #expect(try answer(note(in: ledger(state(total: 1_750)))).outcome == .reachedGoal)
        #expect(try answer(note(in: ledger(state(total: 2_000)))).outcome == .added)
        // Un café de 20 cl compte pour 10 cl.
        #expect(try answer(note(in: ledger(state(total: 1_850, keys: [coffee])))).outcome == .added)
        #expect(try answer(note(in: ledger(state(total: 1_900, keys: [coffee])))).outcome == .reachedGoal)
        #expect(try answer(note(in: ledger(state(total: 2_050, keys: [coffee])))).outcome == .added)
    }

    /// App lancée à froid : l'état de l'iPhone arrive après le geste.
    @Test func theAnswerFollowsAStateReceivedMeanwhile() throws {
        var noted = try note(in: ledger(state(total: 0)))
        noted.ledger.receive(state(total: 1_800, sentAfter: 1))
        let answer = try answer(noted)
        #expect(answer.snapshot.currentMl == 2_050)
        #expect(answer.outcome == .reachedGoal)
    }

    /// Retirée entre-temps, au poignet ou sur l'iPhone : ne pas dire « Ajouté ».
    @Test func aDrinkRemovedMeanwhileIsNotAnnouncedAsAdded() throws {
        var onPhone = try note(in: ledger(state(total: 1_800)))
        onPhone.ledger.receive(state(total: 2_100, acknowledged: [onPhone.drink.id], sentAfter: 1))
        #expect(try answer(onPhone).outcome == .removed)
        var onWatch = try note(in: ledger(state(total: 1_800)))
        onWatch.ledger.remove(drink: onWatch.drink.id)
        let answer = try answer(onWatch)
        #expect(answer.outcome == .removed)
        #expect(answer.snapshot.currentMl == 1_800)
    }

    /// Notée à 23:59:59, confirmée après minuit : l'état du lendemain ne liste
    /// plus la veille, rien ne dit qu'elle est retirée.
    @Test func aDrinkConfirmedAfterMidnightIsAdded() throws {
        let night = utc.date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 23, minute: 59, second: 59))!
        func noted() throws -> (ledger: WatchLedger, drink: WatchDrink) {
            try WatchQuickAdd.note(at: night, in: ledger(state(total: 1_000, at: night)), calendar: utc) { _ in }
        }
        func outcome(_ noted: (ledger: WatchLedger, drink: WatchDrink)) throws -> WatchQuickAdd.Answer.Outcome {
            try #require(WatchQuickAdd.answer(for: noted.drink, in: noted.ledger, at: night, calendar: utc)).outcome
        }
        var confirmed = try noted()
        confirmed.ledger.receive(state(acknowledged: [confirmed.drink.id], at: night.addingTimeInterval(2), sentAfter: 1))
        #expect(!confirmed.ledger.holds(confirmed.drink.id))
        #expect(try outcome(confirmed) == .added)
        // Annulée au poignet, elle reste retirée, quel que soit le jour de l'état.
        var cancelled = try noted()
        cancelled.ledger.remove(drink: cancelled.drink.id)
        cancelled.ledger.receive(state(acknowledged: [cancelled.drink.id], at: night.addingTimeInterval(2), sentAfter: 1))
        #expect(try outcome(cancelled) == .removed)
    }

    // MARK: - Deux demandes à la fois

    /// 1 750 + 250 + 250 sur 2 000 : les deux réponses arrivent après les deux
    /// ajouts, et le premier seul a fait passer l'objectif.
    @Test func oneOfTwoRequestsTellsTheGoal() throws {
        let first = try note(in: ledger(state(total: 1_750)))
        let second = try note(in: first.ledger)
        #expect(try answer((second.ledger, first.drink)).outcome == .reachedGoal)
        #expect(try answer(second).outcome == .added)
        #expect(try answer((second.ledger, first.drink)).snapshot.currentMl == 2_250)
    }

    /// Pareil quand l'iPhone a déjà confirmé les deux, ou le premier seulement.
    @Test(arguments: [1, 2]) func theGoalIsStillToldOnceConfirmed(_ confirmed: Int) throws {
        let first = try note(in: ledger(state(total: 1_750)))
        var second = try note(in: first.ledger)
        let drinks = Array([first.drink, second.drink].prefix(confirmed))
        second.ledger.receive(state(total: 1_750 + 250 * Double(confirmed), drinks: drinks.reversed(),
                                    acknowledged: drinks.map(\.id), sentAfter: 1))
        #expect(try answer((second.ledger, first.drink)).outcome == .reachedGoal)
        #expect(try answer(second).outcome == .added)
    }

    @Test func yesterdaysStateStartsTodayFromZero() throws {
        let answer = try answer(note(in: ledger(state(total: 1_900, at: now.addingTimeInterval(-86_400)))))
        #expect(answer.snapshot.currentMl == 250)
        #expect(answer.outcome == .added)
    }

    // MARK: - L'ordre

    private final class Steps { var names: [String] = [] }

    @MainActor private func run(_ steps: Steps, refusals: [WatchQuickAdd.Refusal]) async throws -> WatchDrink {
        var refusals = refusals
        let drink = try note(in: ledger(state())).drink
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

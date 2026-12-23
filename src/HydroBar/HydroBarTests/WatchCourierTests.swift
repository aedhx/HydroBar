//
//  WatchCourierTests.swift
//  HydroBarTests
//
//  Quand la montre envoie sa file, et par quel canal.
//

import Testing
import Foundation
@testable import HydroBar

struct WatchCourierTests {

    /// `#expect` n'accepte pas d'appel qui modifie sa cible.
    private final class Courier {
        var value = WatchCourier()
    }

    private let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()
    private let now = Date(timeIntervalSince1970: 1_789_466_400)

    /// Un état d'aujourd'hui, sauf `daysAgo`.
    private func state(daysAgo: Int = 0, sentAfter seconds: TimeInterval = 0, acknowledged: [UUID] = []) -> WatchState {
        let date = utc.date(byAdding: .day, value: -daysAgo, to: now)!
        let snapshot = HydrationSnapshot(currentMl: 0, targetMl: 2000, unit: "cl", lastUpdated: date, weekHistory: [])
        return WatchState(version: 1, sentAt: date.addingTimeInterval(seconds), snapshot: snapshot, drinks: [], acknowledged: acknowledged)
    }

    private func ledger(glasses: Int = 0, stateFrom daysAgo: Int = 0) -> WatchLedger {
        var ledger = WatchLedger()
        ledger.receive(state(daysAgo: daysAgo))
        for _ in 0..<glasses { _ = ledger.add(ml: 250, drinkID: nil, now: now) }
        return ledger
    }

    private func link(activated: Bool = true, reachable: Bool = true, onScreen: Bool = true,
                      transfers: [WatchOutbox] = []) -> WatchCourier.Link {
        WatchCourier.Link(isActivated: activated, isReachable: reachable, isOnScreen: onScreen, transfers: transfers)
    }

    private func plan(_ courier: Courier, _ trigger: WatchCourier.Trigger, _ ledger: WatchLedger,
                      _ link: WatchCourier.Link) -> WatchCourier.Sending {
        courier.value.plan(trigger, ledger: ledger, link: link, now: now, calendar: utc)
    }

    private func failed(_ courier: Courier, _ number: Int, _ ledger: WatchLedger, _ link: WatchCourier.Link) -> Bool {
        courier.value.failed(number, ledger: ledger, link: link, now: now, calendar: utc)
    }

    // MARK: - Canal

    @Test func aGestureGoesByMessageWhenThePhoneIsReachable() {
        let courier = Courier()
        let sending = plan(courier, .gesture, ledger(glasses: 1), link())
        #expect(sending.message != nil && !sending.transfer)
    }

    @Test func aGestureGoesByTransferWhenThePhoneIsAway() {
        let courier = Courier()
        let sending = plan(courier, .gesture, ledger(glasses: 1), link(reachable: false))
        #expect(sending.message == nil && sending.transfer)
    }

    /// Siri, bouton Action : l'app peut s'endormir avant la réponse.
    @Test func aGestureOffScreenTakesBothChannels() {
        let courier = Courier()
        let sending = plan(courier, .gesture, ledger(glasses: 1), link(onScreen: false))
        #expect(sending.message != nil && sending.transfer)
    }

    @Test(arguments: WatchCourier.Trigger.allCases)
    func nothingLeavesBeforeTheSessionIsActivated(trigger: WatchCourier.Trigger) {
        let courier = Courier()
        #expect(plan(courier, trigger, ledger(glasses: 1), link(activated: false)) == .nothing)
        #expect(plan(courier, trigger, WatchLedger(), link(activated: false)) == .nothing)
    }

    /// Chaque geste part tout de suite, même si le précédent attend sa réponse.
    @Test func aSecondGestureDoesNotWaitForTheFirstReply() {
        let courier = Courier()
        var ledger = ledger(glasses: 1)
        let first = plan(courier, .gesture, ledger, link())
        _ = ledger.add(ml: 250, drinkID: nil, now: now)
        let second = plan(courier, .gesture, ledger, link())
        #expect(second.message != nil && second.message != first.message)
    }

    // MARK: - Lever de poignet

    @Test func theSameQueueIsNotMessagedTwiceAtOnce() {
        let courier = Courier()
        let ledger = ledger(glasses: 2)
        #expect(plan(courier, .opened, ledger, link()).message != nil)
        #expect(plan(courier, .activated, ledger, link()) == .nothing)
        #expect(plan(courier, .reachable, ledger, link()) == .nothing)
    }

    @Test func theSameQueueIsNotTransferredTwice() {
        let courier = Courier()
        let ledger = ledger(glasses: 2)
        let waiting = link(reachable: false, transfers: [ledger.outbox])
        #expect(plan(courier, .opened, ledger, waiting) == .nothing)
    }

    @Test func aTransferMissingAGestureIsReplaced() {
        let courier = Courier()
        var ledger = ledger(glasses: 1)
        let old = ledger.outbox
        _ = ledger.add(ml: 250, drinkID: nil, now: now)
        #expect(plan(courier, .gesture, ledger, link(reachable: false, transfers: [old])).transfer)
    }

    /// Le transfert attend le bon vouloir du système, le message part tout de suite.
    @Test func aWaitingTransferDoesNotHoldBackAMessage() {
        let courier = Courier()
        let ledger = ledger(glasses: 1)
        let sending = plan(courier, .reachable, ledger, link(transfers: [ledger.outbox]))
        #expect(sending.message != nil && !sending.transfer)
    }

    // MARK: - Mise en veille

    @Test func leavingHandsTheQueueToTheSystemEvenIfAMessageIsOnItsWay() {
        let courier = Courier()
        let ledger = ledger(glasses: 1)
        #expect(plan(courier, .leaving, ledger, link()).message == nil)
        _ = plan(courier, .gesture, ledger, link())
        #expect(plan(courier, .leaving, ledger, link()) == WatchCourier.Sending(message: nil, transfer: true))
        #expect(plan(courier, .leaving, ledger, link(transfers: [ledger.outbox])) == .nothing)
    }

    @Test func leavingWithNothingToSayStaysSilent() {
        let courier = Courier()
        #expect(plan(courier, .leaving, ledger(), link()) == .nothing)
        #expect(plan(courier, .leaving, WatchLedger(), link()) == .nothing)
    }

    // MARK: - Demander l'état

    @Test func withoutAStateAnEmptyQueueAsksOnce() {
        let courier = Courier()
        let ask = plan(courier, .activated, WatchLedger(), link())
        #expect(ask.message != nil && !ask.transfer)
        #expect(plan(courier, .opened, WatchLedger(), link()) == .nothing)
        // Une réponse vide n'ouvre pas droit à une autre demande.
        courier.value.answered(ask.message!)
        #expect(plan(courier, .reachable, WatchLedger(), link()) == .nothing)
    }

    @Test func theNextOpeningAsksAgain() {
        let courier = Courier()
        let ask = plan(courier, .opened, WatchLedger(), link())
        courier.value.answered(ask.message!)
        _ = plan(courier, .leaving, WatchLedger(), link())
        #expect(plan(courier, .opened, WatchLedger(), link()).message != nil)
    }

    /// Hors de portée au lever de poignet, joignable une seconde après : une seule demande.
    @Test func askingWaitsForThePhoneToBeReachable() {
        let courier = Courier()
        #expect(plan(courier, .opened, WatchLedger(), link(reachable: false)) == .nothing)
        #expect(plan(courier, .reachable, WatchLedger(), link()).message != nil)
    }

    @Test func nobodyAsksForAStateOffScreen() {
        let courier = Courier()
        #expect(plan(courier, .activated, WatchLedger(), link(onScreen: false)) == .nothing)
    }

    /// L'objectif d'aujourd'hui peut différer de celui d'hier.
    @Test func aStateFromYesterdayIsRefreshedAndTodaysIsKept() {
        let courier = Courier()
        #expect(plan(courier, .opened, ledger(stateFrom: 1), link()).message != nil)
        let other = Courier()
        #expect(plan(other, .opened, ledger(), link()) == .nothing)
    }

    // MARK: - Échec

    @Test func aFailedMessageBecomesATransfer() {
        let courier = Courier()
        let ledger = ledger(glasses: 1)
        let number = plan(courier, .gesture, ledger, link()).message!
        #expect(failed(courier, number, ledger, link()))
    }

    @Test func aFailedRequestBecomesATransfer() {
        let courier = Courier()
        let number = plan(courier, .opened, WatchLedger(), link()).message!
        #expect(failed(courier, number, WatchLedger(), link()))
    }

    /// Reçu malgré l'erreur : l'état arrivé entre-temps a vidé la file.
    @Test func aFailureAfterTheConfirmationSendsNothing() {
        let courier = Courier()
        var ledger = ledger(glasses: 1)
        let number = plan(courier, .gesture, ledger, link()).message!
        ledger.receive(state(sentAfter: 1, acknowledged: ledger.outbox.commands.map(\.id)))
        #expect(!failed(courier, number, ledger, link()))
    }

    @Test func aFailureCoveredByAnotherSendingWaits() {
        let courier = Courier()
        var ledger = ledger(glasses: 1)
        let first = plan(courier, .gesture, ledger, link()).message!
        _ = ledger.add(ml: 250, drinkID: nil, now: now)
        let second = plan(courier, .gesture, ledger, link()).message!
        #expect(!failed(courier, first, ledger, link()))
        #expect(!failed(courier, second, ledger, link(transfers: [ledger.outbox])))
    }

    @Test func anAnsweredMessageNoLongerHoldsBackTheQueue() {
        let courier = Courier()
        let ledger = ledger(glasses: 1)
        let number = plan(courier, .opened, ledger, link()).message!
        courier.value.answered(number)
        #expect(plan(courier, .opened, ledger, link()).message != nil)
    }

    // MARK: - Relance après un état

    @Test func aStateThatConfirmsNothingSendsTheQueueAgainOnce() {
        let courier = Courier()
        var ledger = ledger(glasses: 1)
        let first = plan(courier, .stateDelivered, ledger, link()).message
        #expect(first != nil)
        courier.value.answered(first!)
        // Le même état, par l'autre canal.
        #expect(plan(courier, .stateDelivered, ledger, link()) == .nothing)
        ledger.receive(state(sentAfter: 1))
        #expect(plan(courier, .stateDelivered, ledger, link()).message != nil)
    }

    @Test func aStateDoesNotRepeatWhatIsOnItsWay() {
        let courier = Courier()
        let ledger = ledger(glasses: 1)
        #expect(plan(courier, .stateDelivered, ledger, link(transfers: [ledger.outbox])) == .nothing)
        _ = plan(courier, .gesture, ledger, link())
        #expect(plan(courier, .stateDelivered, ledger, link(reachable: false)) == .nothing)
    }

    @Test func aStateInTheBackgroundRelaunchesByTransfer() {
        let courier = Courier()
        let sending = plan(courier, .stateDelivered, ledger(glasses: 1), link(reachable: false, onScreen: false))
        #expect(sending == WatchCourier.Sending(message: nil, transfer: true))
    }

    /// Un état ne répond jamais par une demande d'état.
    @Test func aStateWithAnEmptyQueueSendsNothing() {
        let courier = Courier()
        #expect(plan(courier, .stateDelivered, ledger(), link()) == .nothing)
        #expect(plan(courier, .stateDelivered, ledger(stateFrom: 1), link()) == .nothing)
    }
}

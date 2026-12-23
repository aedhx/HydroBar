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
        courier.value.plan(trigger, ledger: ledger, link: link)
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

    /// App lancée par Siri : le geste précède la session, l'activation envoie
    /// la file, et l'intention qui l'attendait n'envoie rien de plus.
    @Test func aGestureBeforeTheActivationIsSentOnce() {
        let courier = Courier(), glass = ledger(glasses: 1)
        #expect(plan(courier, .gesture, glass, link(activated: false, onScreen: false)) == .nothing)
        let sending = plan(courier, .activated, glass, link(onScreen: false))
        #expect(sending.message != nil && sending.transfer)
        #expect(plan(courier, .gesture, glass, link(onScreen: false, transfers: [glass.outbox])) == .nothing)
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

    /// L'app endormie, l'erreur du premier message peut tarder ou ne jamais venir.
    @Test func comingBackDoesNotWaitForADeadMessage() throws {
        let courier = Courier()
        let ledger = ledger(glasses: 1)
        let dead = try #require(plan(courier, .gesture, ledger, link()).message)
        #expect(plan(courier, .leaving, ledger, link()).transfer)
        #expect(plan(courier, .opened, ledger, link()).message != nil)
        // Son échec, enfin : le nouveau message porte déjà tout.
        #expect(!failed(courier, dead, ledger, link()))
    }

    @Test func leavingWithNothingToSayStaysSilent() {
        let courier = Courier()
        #expect(plan(courier, .leaving, ledger(), link()) == .nothing)
        #expect(plan(courier, .leaving, WatchLedger(), link()) == .nothing)
    }

    // MARK: - Demander l'état

    @Test func withoutAStateAnEmptyQueueAsksOnce() throws {
        let courier = Courier()
        let ask = plan(courier, .activated, WatchLedger(), link())
        #expect(!ask.transfer)
        #expect(plan(courier, .opened, WatchLedger(), link()) == .nothing)
        // Une réponse vide n'ouvre pas droit à une autre demande.
        courier.value.answered(try #require(ask.message))
        #expect(plan(courier, .reachable, WatchLedger(), link()) == .nothing)
    }

    @Test func theNextOpeningAsksAgain() throws {
        let courier = Courier()
        let ask = plan(courier, .opened, WatchLedger(), link())
        courier.value.answered(try #require(ask.message))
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

    /// Un verre noté depuis le widget de l'iPhone n'envoie rien : même un état
    /// du jour peut être en retard.
    @Test(arguments: [0, 1])
    func everyOpeningAsksOnceWhateverTheState(daysAgo: Int) throws {
        let courier = Courier()
        for _ in 0..<2 {
            let ledger = ledger(stateFrom: daysAgo)
            let ask = plan(courier, .opened, ledger, link())
            #expect(!ask.transfer)
            courier.value.answered(try #require(ask.message))
            #expect(plan(courier, .activated, ledger, link()) == .nothing)
            #expect(plan(courier, .stateDelivered, ledger, link()) == .nothing)
            #expect(plan(courier, .reachable, ledger, link()) == .nothing)
            #expect(plan(courier, .leaving, ledger, link()) == .nothing)
        }
    }

    /// La réponse à la file porte déjà l'état.
    @Test func aQueueSentOnScreenIsAlsoTheRequest() throws {
        let courier = Courier()
        let number = try #require(plan(courier, .opened, ledger(glasses: 1), link()).message)
        courier.value.answered(number)
        #expect(plan(courier, .reachable, ledger(), link()) == .nothing)
    }

    /// Envoyée par Siri ou une tâche de fond, ou remise au système : personne
    /// n'a encore demandé l'état pour ce passage à l'écran.
    @Test(arguments: [(true, false), (false, true)])
    func aQueueSentOtherwiseIsNotTheRequest(reachable: Bool, onScreen: Bool) {
        let courier = Courier()
        #expect(plan(courier, .gesture, ledger(glasses: 1), link(reachable: reachable, onScreen: onScreen)).transfer)
        #expect(plan(courier, .opened, ledger(), link()).message != nil)
    }

    // MARK: - Échec

    @Test func aFailedMessageBecomesATransfer() throws {
        let courier = Courier()
        let ledger = ledger(glasses: 1)
        let number = try #require(plan(courier, .gesture, ledger, link()).message)
        #expect(failed(courier, number, ledger, link()))
    }

    @Test func aFailedRequestBecomesATransfer() throws {
        let courier = Courier()
        let number = try #require(plan(courier, .opened, WatchLedger(), link()).message)
        #expect(failed(courier, number, WatchLedger(), link()))
    }

    /// L'état d'aujourd'hui suffit : inutile de réveiller l'iPhone plus tard.
    @Test func aFailedRequestIsDroppedOnlyWithTodaysState() throws {
        let courier = Courier()
        let today = try #require(plan(courier, .opened, ledger(), link()).message)
        #expect(!failed(courier, today, ledger(), link()))
        _ = plan(courier, .leaving, ledger(), link())
        let old = try #require(plan(courier, .opened, ledger(stateFrom: 1), link()).message)
        #expect(failed(courier, old, ledger(stateFrom: 1), link()))
    }

    /// Reçu malgré l'erreur : l'état arrivé entre-temps a vidé la file.
    @Test func aFailureAfterTheConfirmationSendsNothing() throws {
        let courier = Courier()
        var ledger = ledger(glasses: 1)
        let number = try #require(plan(courier, .gesture, ledger, link()).message)
        ledger.receive(state(sentAfter: 1, acknowledged: ledger.outbox.commands.map(\.id)))
        #expect(!failed(courier, number, ledger, link()))
    }

    @Test func aFailureCoveredByAnotherSendingWaits() throws {
        let courier = Courier()
        var ledger = ledger(glasses: 1)
        let first = try #require(plan(courier, .gesture, ledger, link()).message)
        _ = ledger.add(ml: 250, drinkID: nil, now: now)
        let second = try #require(plan(courier, .gesture, ledger, link()).message)
        #expect(!failed(courier, first, ledger, link()))
        #expect(!failed(courier, second, ledger, link(transfers: [ledger.outbox])))
    }

    @Test func anAnsweredMessageNoLongerHoldsBackTheQueue() throws {
        let courier = Courier()
        let ledger = ledger(glasses: 1)
        let number = try #require(plan(courier, .opened, ledger, link()).message)
        courier.value.answered(number)
        #expect(plan(courier, .opened, ledger, link()).message != nil)
    }

    // MARK: - Relance après un état

    @Test func aStateThatConfirmsNothingSendsTheQueueAgainOnce() throws {
        let courier = Courier()
        var ledger = ledger(glasses: 1)
        let first = plan(courier, .stateDelivered, ledger, link()).message
        courier.value.answered(try #require(first))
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

/// Une session qui ne s'active pas.
struct WatchActivationTests {
    /// Écran allumé : un seul nouvel essai sans attendre, puis un par passage.
    @Test func aFailureOnScreenIsRetriedOnce() {
        var activation = WatchActivation()
        activation.opened()
        let retries = [activation.completed(isActivated: false, isOnScreen: true),
                       activation.completed(isActivated: false, isOnScreen: true)]
        #expect(retries == [true, false])
        #expect(activation.hasFailed)
        activation.opened()
        let again = activation.completed(isActivated: false, isOnScreen: true)
        #expect(again)
    }

    @Test func aFailureOffScreenWaitsForTheNextVisit() {
        var activation = WatchActivation()
        let offScreen = activation.completed(isActivated: false, isOnScreen: false)
        #expect(!offScreen && activation.hasFailed)
    }

    @Test func aSuccessIsNotRetried() {
        var activation = WatchActivation()
        let first = activation.completed(isActivated: false, isOnScreen: true)
        let second = activation.completed(isActivated: true, isOnScreen: true)
        #expect(first && !second && !activation.hasFailed)
    }

    /// Le nouvel essai est en route : ni l'écran ni une tâche de fond n'en ajoute un.
    @Test func anActivationUnderWayIsNotAFailure() {
        var activation = WatchActivation()
        _ = activation.completed(isActivated: false, isOnScreen: false)
        let first = activation.retry(), second = activation.retry()
        #expect(first && !second)
    }
}

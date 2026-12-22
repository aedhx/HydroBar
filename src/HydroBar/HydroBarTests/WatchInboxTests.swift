//
//  WatchInboxTests.swift
//  HydroBarTests
//
//  Ce que l'iPhone fait d'une file de la montre : chaque envoi porte toute la
//  file, un doublon ou un envoi en retard ne change donc rien.
//

import Testing
import Foundation
@testable import HydroBar

struct WatchInboxTests {

    private let nine = Date(timeIntervalSince1970: 1_789_462_800)
    private let glass = UUID()

    private func add(_ id: UUID, ml: Double = 250, drinkID: String? = nil) -> WatchCommand {
        .add(id: id, date: nine, ml: ml, drinkID: drinkID)
    }

    private func plan(_ commands: [WatchCommand], known: Set<UUID> = [], deleted: Set<UUID> = [],
                      acknowledged: Set<UUID> = []) -> WatchInbox.Plan {
        WatchInbox.plan(WatchOutbox(commands: commands), known: known, deleted: deleted, acknowledged: acknowledged)
    }

    // MARK: - Ajouts

    @Test func aNewDrinkKeepsItsTimeItsDrinkAndItsIdentifier() {
        let other = UUID()
        let result = plan([add(glass, drinkID: "coffee"), add(other, ml: 300)])
        #expect(result.adds == [PendingDrink(date: nine, amountMl: 250, drinkID: "coffee", id: glass),
                                PendingDrink(date: nine, amountMl: 300, id: other)])
        #expect(result.removes.isEmpty)
        #expect(result.acknowledged == [glass, other])
    }

    @Test func aDrinkAlreadyInTheJournalIsConfirmedNotReplayed() {
        #expect(plan([add(glass)], known: [glass]) == .init(adds: [], removes: [], acknowledged: [glass]))
    }

    @Test func aDeletedDrinkIsConfirmedNotReplayed() {
        #expect(plan([add(glass)], deleted: [glass]) == .init(adds: [], removes: [], acknowledged: [glass]))
    }

    @Test(arguments: [0, -250, .nan, .infinity, HydrationSnapshot.maxTapMl + 1])
    func anInvalidVolumeIsConfirmedWithoutEffect(ml: Double) {
        #expect(plan([add(glass, ml: ml)]) == .init(adds: [], removes: [], acknowledged: [glass]))
    }

    @Test func theLargestVolumeIsAccepted() {
        #expect(plan([add(glass, ml: HydrationSnapshot.maxTapMl)]).adds.map(\.id) == [glass])
    }

    @Test func theSameGestureTwiceInOneFileCountsOnce() {
        let result = plan([add(glass), add(glass)])
        #expect(result.adds.map(\.id) == [glass])
        #expect(result.acknowledged == [glass])
    }

    // MARK: - Retraits

    @Test func aDrinkFromTheJournalIsRemoved() {
        let gesture = UUID()
        #expect(plan([.remove(id: gesture, drink: glass)], known: [glass])
                == .init(adds: [], removes: [glass], acknowledged: [gesture]))
    }

    @Test func twoRemovalsOfTheSameDrinkRemoveItOnce() {
        let (first, second) = (UUID(), UUID())
        #expect(plan([.remove(id: first, drink: glass), .remove(id: second, drink: glass)], known: [glass])
                == .init(adds: [], removes: [glass], acknowledged: [first, second]))
    }

    @Test func removingAnUnknownDrinkIsConfirmedWithoutEffect() {
        let gesture = UUID()
        #expect(plan([.remove(id: gesture, drink: glass)]) == .init(adds: [], removes: [], acknowledged: [gesture]))
    }

    @Test func aDrinkAddedThenRemovedInOneFileNeverReachesTheJournal() {
        let (gesture, kept) = (UUID(), UUID())
        let result = plan([add(glass), add(kept), .remove(id: gesture, drink: glass)])
        #expect(result.adds.map(\.id) == [kept])
        #expect(result.removes.isEmpty)
        #expect(result.acknowledged == [glass, kept, gesture])
    }

    /// L'ajout était arrivé, sa confirmation s'est perdue : le retrait compte.
    @Test func aDrinkAddedThenRemovedInOneFileLeavesTheJournalIfItWasThere() {
        let gesture = UUID()
        #expect(plan([add(glass), .remove(id: gesture, drink: glass)], known: [glass])
                == .init(adds: [], removes: [glass], acknowledged: [glass, gesture]))
    }

    // MARK: - Envois rejoués ou en retard

    @Test func aReplayedFileHasNoEffect() {
        let (coffee, gesture, old) = (UUID(), UUID(), UUID())
        let file = [add(glass), add(coffee, drinkID: "coffee"), WatchCommand.remove(id: gesture, drink: old)]
        let first = plan(file, known: [old])
        #expect(first.adds.map(\.id) == [glass, coffee])
        #expect(first.removes == [old])

        let second = plan(file, known: [glass, coffee], deleted: [old], acknowledged: Set(first.acknowledged))
        #expect(second == .init(adds: [], removes: [], acknowledged: first.acknowledged))
    }

    /// Annulé sans passer par le journal, le verre n'est ni connu ni supprimé :
    /// seuls les gestes reçus empêchent l'ancien envoi de le ramener.
    @Test func aLateFileDoesNotBringBackACancelledDrink() {
        let gesture = UUID()
        let first = plan([add(glass), .remove(id: gesture, drink: glass)])
        #expect(first.adds.isEmpty && first.removes.isEmpty)
        let received = WatchInbox.remember(first.acknowledged, in: [])

        #expect(plan([add(glass)], acknowledged: Set(received))
                == .init(adds: [], removes: [], acknowledged: [glass]))
    }

    @Test func aNewRemovalAfterAConfirmedAddStillApplies() {
        let gesture = UUID()
        let expected = WatchInbox.Plan(adds: [], removes: [glass], acknowledged: [gesture])
        #expect(plan([.remove(id: gesture, drink: glass)], known: [glass], acknowledged: [glass]) == expected)
        // Même chose si la montre n'a pas encore lu la confirmation de l'ajout.
        #expect(plan([add(glass), .remove(id: gesture, drink: glass)], known: [glass], acknowledged: [glass]).removes == [glass])
    }

    /// Prise retirée depuis la montre, puis rétablie sur l'iPhone (« Annuler »).
    @Test func aConfirmedRemovalIsNotReplayedOnARestoredDrink() {
        let gesture = UUID()
        #expect(plan([.remove(id: gesture, drink: glass)], known: [glass], acknowledged: [gesture])
                == .init(adds: [], removes: [], acknowledged: [gesture]))
    }

    // MARK: - Gestes reçus

    @Test func rememberKeepsTheLatestAtTheEnd() {
        let ids = (0..<5).map { _ in UUID() }
        #expect(WatchInbox.remember([ids[3], ids[4]], in: Array(ids[0...2]), limit: 4) == Array(ids[1...4]))
        #expect(WatchInbox.remember([], in: ids, limit: 2) == Array(ids[3...4]))
    }

    /// Un geste renvoyé repasse à la fin : sinon sa confirmation pourrait sortir
    /// de la liste avant que la montre la lise.
    @Test func aGestureReceivedAgainBecomesTheLatest() {
        let ids = (0..<3).map { _ in UUID() }
        #expect(WatchInbox.remember([ids[0]], in: ids) == [ids[1], ids[2], ids[0]])
        #expect(WatchInbox.remember([ids[0], ids[0]], in: []) == [ids[0]])
    }

    @Test func twoHundredGesturesAreRememberedByDefault() {
        let ids = (0..<250).map { _ in UUID() }
        #expect(WatchInbox.remember(ids, in: []) == Array(ids.suffix(200)))
    }
}

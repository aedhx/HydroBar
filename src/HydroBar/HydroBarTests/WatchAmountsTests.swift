//
//  WatchAmountsTests.swift
//  HydroBarTests
//
//  La touche de la montre : quantités proposées par la couronne, ce qui reste
//  choisi quand un nouvel état arrive, et le geste qui atteint l'objectif.
//

import Testing
import Foundation
@testable import HydroBar

struct WatchAmountsTests {

    private let coffee = SnapshotDrink(id: "coffee", name: "Café", symbol: "mug.fill", tintHex: 0x8b5a2b, factor: 0.5)

    private func key(_ ml: Double, coffee isCoffee: Bool = false) -> SnapshotPreset {
        isCoffee ? SnapshotPreset(ml: ml, drinkID: "coffee", name: "Café", symbol: "mug.fill", tintHex: 0x8b5a2b, factor: 0.5) : .water(ml)
    }

    private func snapshot(_ keys: [SnapshotPreset], unit: AppUnit = .cl, total: Double = 0, target: Double = 2000,
                          at date: Date = .now) -> HydrationSnapshot {
        HydrationSnapshot(currentMl: total, targetMl: target, unit: unit.rawValue, lastUpdated: date, weekHistory: [],
                          presets: keys, drinks: [coffee])
    }

    private func shown(_ choices: [Double], _ unit: AppUnit) -> [String] {
        choices.map { unit.formattedNumber(ml: $0, locale: Locale(identifier: "en_US")) }
    }

    // MARK: - Quantités

    @Test func theCrownOffersTheKeysAmongTheUsualVolumes() {
        let choices = WatchAmounts.choices(snapshot: snapshot([key(350), key(200), key(1_500)]))
        #expect(choices == [100, 150, 200, 250, 330, 350, 400, 500, 750, 1_000, 1_500])
    }

    @Test func ouncesOfferRoundOunces() {
        let choices = WatchAmounts.choices(snapshot: snapshot([key(AppUnit.oz.toMl(9))], unit: .oz))
        #expect(shown(choices, .oz) == ["4", "6", "8", "9", "10", "12", "16", "20", "24", "32"])
    }

    /// 236 ml et 8 oz s'écrivent tous deux « 8 » : un seul cran, au volume de la touche.
    @Test(arguments: AppUnit.allCases)
    func noAmountIsWrittenTwice(_ unit: AppUnit) {
        let keys = [236, 237, 251, 1_010].map { key($0) }
        let choices = WatchAmounts.choices(snapshot: snapshot(keys, unit: unit))
        let texts = shown(choices, unit)
        #expect(Set(texts).count == texts.count)
        #expect(choices == choices.sorted())
        #expect(choices.contains(236))
    }

    @Test func aVolumeTheWatchWouldRefuseIsNotOffered() {
        let choices = WatchAmounts.choices(snapshot: snapshot([key(250), key(HydrationSnapshot.maxTapMl + 1)]))
        #expect(choices.last == 1_000)
        #expect(choices.allSatisfy(WatchInbox.isValid))
    }

    @Test func anUnknownUnitReadsAsCentilitres() {
        let known = snapshot([key(250)])
        let unknown = HydrationSnapshot(currentMl: 0, targetMl: 2000, unit: "pinte", lastUpdated: .now, weekHistory: [], presets: [key(250)])
        #expect(WatchAmounts.choices(snapshot: unknown) == WatchAmounts.choices(snapshot: known))
    }

    // MARK: - Au départ

    @Test(arguments: [236.0, 330, 1_500])
    func theStartIsTheExactFirstKey(_ ml: Double) {
        for unit in AppUnit.allCases {
            let state = snapshot([key(ml), key(200)], unit: unit)
            let choices = WatchAmounts.choices(snapshot: state)
            #expect(choices[WatchAmounts.startIndex(snapshot: state, choices: choices)] == ml)
        }
    }

    @Test func withoutTheFirstKeyTheStartIsTheClosestAmount() {
        #expect(WatchAmounts.startIndex(snapshot: snapshot([key(260)]), choices: [100, 250, 500]) == 1)
        #expect(WatchAmounts.startIndex(snapshot: snapshot([key(260)]), choices: []) == 0)
    }

    // MARK: - Tourner la couronne

    @Test func turningKeepsTheDrink() {
        let state = snapshot([key(200, coffee: true), key(500)])
        var pick = WatchPick()
        #expect(pick.key(in: state) == key(200, coffee: true))
        pick.turn(to: pick.index(in: state) + 1, in: state)
        #expect(pick.key(in: state) == key(250, coffee: true))
    }

    @Test func untouchedTheKeyFollowsTheApp() {
        var pick = WatchPick()
        let before = snapshot([key(200)])
        // La couronne peut rendre son cran sans avoir bougé : ce n'est pas un choix.
        pick.turn(to: pick.index(in: before), in: before)
        #expect(pick.key(in: snapshot([key(330, coffee: true)])) == key(330, coffee: true))
    }

    @Test func aNewStateKeepsTheChosenAmount() {
        let before = snapshot([key(200), key(350)])
        var pick = WatchPick()
        pick.turn(to: WatchAmounts.choices(snapshot: before).firstIndex(of: 350)!, in: before)
        // Touches changées sur l'iPhone : 350 n'est plus proposé par l'app, et des crans s'ajoutent avant lui.
        let after = snapshot([key(120), key(180)])
        #expect(pick.key(in: after).ml == 350)
        #expect(pick.choices(in: after)[pick.index(in: after)] == 350)
        #expect(pick.index(in: after) != pick.index(in: before))
    }

    @Test func theChosenAmountSurvivesAnotherUnit() {
        let before = snapshot([key(200)])
        var pick = WatchPick()
        pick.turn(to: WatchAmounts.choices(snapshot: before).firstIndex(of: 500)!, in: before)
        let after = snapshot([key(AppUnit.oz.toMl(8))], unit: .oz)
        #expect(pick.key(in: after).ml == 500)
        #expect(Set(shown(pick.choices(in: after), .oz)).count == pick.choices(in: after).count)
    }

    /// Écrite comme une nouvelle touche, la quantité choisie garde son volume exact.
    @Test func theChosenAmountWinsOverAKeyWrittenTheSame() {
        let before = snapshot([key(200)], unit: .oz)
        var pick = WatchPick()
        let eight = AppUnit.oz.toMl(8)
        pick.turn(to: WatchAmounts.choices(snapshot: before).firstIndex(of: eight)!, in: before)
        #expect(pick.key(in: snapshot([key(236)], unit: .oz)).ml == eight)
    }

    @Test func anIndexOutsideTheChoicesChangesNothing() {
        let state = snapshot([key(200)])
        var pick = WatchPick()
        pick.turn(to: 99, in: state)
        pick.turn(to: -1, in: state)
        #expect(pick == WatchPick())
    }

    // MARK: - Quitter et rouvrir l'écran

    private let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    /// La quantité de la touche après une sortie, puis un retour.
    private func amount(leftAt left: DateComponents, openedAt opened: DateComponents) -> Double {
        let state = snapshot([key(200), key(350)])
        var pick = WatchPick()
        pick.turn(to: WatchAmounts.choices(snapshot: state).firstIndex(of: 500)!, in: state)
        pick.screenChanged(isActive: false, at: utc.date(from: left)!, calendar: utc)
        pick.screenChanged(isActive: true, at: utc.date(from: opened)!, calendar: utc)
        return pick.key(in: state).ml
    }

    private func at(_ hour: Int, _ minute: Int, _ second: Int = 0, day: Int = 15) -> DateComponents {
        DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute, second: second)
    }

    @Test func theChosenAmountIsKeptForAnHour() {
        #expect(amount(leftAt: at(9, 0), openedAt: at(9, 1)) == 500)
        #expect(amount(leftAt: at(9, 0), openedAt: at(10, 0)) == 500)
        #expect(amount(leftAt: at(9, 0), openedAt: at(10, 0, 1)) == 200)
    }

    @Test func anotherDayStartsFromTheFirstKey() {
        #expect(amount(leftAt: at(23, 50), openedAt: at(0, 5, day: 16)) == 200)
        #expect(amount(leftAt: at(9, 0), openedAt: at(9, 0, day: 17)) == 200)
    }

    /// Une horloge remise à l'heure de quelques minutes ne fait rien perdre ;
    /// un grand recul ne dit plus combien de temps a passé.
    @Test func aClockSetBackKeepsTheAmountOnlyWithinTheHour() {
        #expect(amount(leftAt: at(9, 30), openedAt: at(9, 20)) == 500)
        #expect(amount(leftAt: at(9, 30), openedAt: at(8, 0)) == 200)
        #expect(amount(leftAt: at(0, 5, day: 16), openedAt: at(23, 50)) == 200)
    }

    /// Chaque retour repart de la dernière sortie, pas de la première.
    @Test func onlyTheLastExitCounts() {
        let state = snapshot([key(200)])
        var pick = WatchPick()
        pick.turn(to: WatchAmounts.choices(snapshot: state).firstIndex(of: 500)!, in: state)
        for minutes in [(0, 5), (50, 55)] {
            pick.screenChanged(isActive: false, at: utc.date(from: at(9, minutes.0))!, calendar: utc)
            pick.screenChanged(isActive: true, at: utc.date(from: at(9, minutes.1))!, calendar: utc)
        }
        // Sans nouvelle sortie, le temps passé à l'écran ne compte pas.
        pick.screenChanged(isActive: true, at: utc.date(from: at(15, 0))!, calendar: utc)
        #expect(pick.key(in: state).ml == 500)
    }

    /// L'écran quitte d'abord `.active`, puis passe en arrière-plan : la
    /// première étape compte. Au retour, la touche a déjà sa nouvelle quantité
    /// quand elle redevient utilisable.
    @Test func theAmountIsBackBeforeTheKeyCanBeUsed() {
        let state = snapshot([key(200)])
        var pick = WatchPick()
        pick.turn(to: WatchAmounts.choices(snapshot: state).firstIndex(of: 500)!, in: state)
        #expect(!pick.isAway)
        pick.screenChanged(isActive: false, at: utc.date(from: at(9, 0))!, calendar: utc)
        pick.screenChanged(isActive: false, at: utc.date(from: at(9, 2))!, calendar: utc)
        #expect(pick.isAway && pick.key(in: state).ml == 500)
        pick.screenChanged(isActive: false, at: utc.date(from: at(10, 1))!, calendar: utc)
        #expect(pick.isAway && pick.key(in: state).ml == 200)
        pick.screenChanged(isActive: true, at: utc.date(from: at(10, 1))!, calendar: utc)
        #expect(!pick.isAway && pick.key(in: state).ml == 200)
    }

    // MARK: - Un état reçu pendant la rotation

    @Test func aStateReceivedWhileTurningDoesNotMoveTheSteps() {
        let before = snapshot([key(200)]), after = snapshot([key(120), key(180)])
        var pick = WatchPick()
        let start = pick.index(in: before)
        pick.crownTurned(in: before)
        pick.turn(to: start + 1, in: before)
        #expect(pick.choices(in: after) == WatchAmounts.choices(snapshot: before))
        pick.crownTurned(in: after)
        pick.turn(to: start + 2, in: after)
        #expect(pick.key(in: after).ml == 330)
        // Au repos, les nouvelles touches entrent dans la liste ; le choix reste.
        pick.crownRested()
        #expect(pick.choices(in: after).contains(120))
        #expect(pick.key(in: after).ml == 330)
    }

    /// Première touche changée avant le premier cran : la couronne ne saute pas.
    @Test func aStateReceivedBeforeTheFirstStepWaitsForTheCrownToRest() {
        let before = snapshot([key(200)]), after = snapshot([key(500)])
        var pick = WatchPick()
        pick.crownTurned(in: before)
        #expect(pick.index(in: after) == pick.index(in: before))
        #expect(pick.key(in: after).ml == 200)
        pick.crownRested()
        #expect(pick.key(in: after).ml == 500)
    }

    /// Le café sous le doigt ne devient pas de l'eau en pleine rotation.
    @Test func aStateReceivedWhileTurningDoesNotChangeTheDrink() {
        let before = snapshot([key(200, coffee: true)]), after = snapshot([key(200), key(120)])
        var pick = WatchPick()
        pick.crownTurned(in: before)
        #expect(pick.key(in: after) == key(200, coffee: true))
        pick.turn(to: pick.index(in: after) + 1, in: after)
        pick.crownTurned(in: after)
        #expect(pick.key(in: after) == key(250, coffee: true))
        pick.crownRested()
        #expect(pick.key(in: after) == key(250))
    }

    @Test func leavingTheScreenReleasesTheList() {
        let before = snapshot([key(200)]), after = snapshot([key(120)])
        var pick = WatchPick()
        pick.crownTurned(in: before)
        pick.screenChanged(isActive: false, at: .now, calendar: utc)
        #expect(pick.key(in: after).ml == 120)
    }

    // MARK: - Écran Boissons

    @Test func theDrinksAreTheKeysInTheOrderOfTheApp() {
        let keys = [key(500), key(200, coffee: true), key(330), key(150), key(750), key(1_000)]
        #expect(WatchAmounts.keys(snapshot: snapshot(keys)) == keys)
    }

    /// Un volume que la montre refuserait n'est pas proposé : le tap ne noterait rien.
    @Test func aKeyTheWatchWouldRefuseIsNotListed() {
        let keys = [key(250), key(0), key(HydrationSnapshot.maxTapMl + 1)]
        #expect(WatchAmounts.keys(snapshot: snapshot(keys)) == [key(250)])
    }

    @Test func withoutKeysOnTheIPhoneTheListIsEmpty() {
        #expect(WatchAmounts.keys(snapshot: snapshot([])).isEmpty)
    }

    @Test func anOldSnapshotListsItsVolumes() {
        let old = HydrationSnapshot(currentMl: 0, targetMl: 2000, unit: "cl", lastUpdated: .now, weekHistory: [], presetsMl: [300, 600])
        #expect(WatchAmounts.keys(snapshot: old) == [key(300), key(600)])
    }

    // MARK: - Objectif atteint par ce geste

    /// Avant et après un geste, lus comme la montre les lit.
    private func reaches(total: Double, target: Double = 2000, adding ml: Double, _ drinkID: String? = nil) -> Bool {
        let now = Date()
        var ledger = WatchLedger()
        ledger.receive(WatchState(version: 1, sentAt: now, snapshot: snapshot([key(250)], total: total, target: target, at: now),
                                  drinks: [], acknowledged: []))
        let before = ledger.snapshot(at: now, calendar: .current)!
        _ = ledger.add(ml: ml, drinkID: drinkID, now: now)
        return WatchAmounts.reachesGoal(from: before, to: ledger.snapshot(at: now, calendar: .current)!)
    }

    @Test func onlyTheGestureThatCrossesTheGoalReachesIt() {
        #expect(reaches(total: 1_800, adding: 250))
        #expect(reaches(total: 1_750, adding: 250))
        #expect(!reaches(total: 1_700, adding: 250))
        #expect(!reaches(total: 2_000, adding: 250))
        #expect(!reaches(total: 2_100, adding: 250))
    }

    @Test func aDrinkIsJudgedOnWhatItCounts() {
        #expect(!reaches(total: 1_800, adding: 250, "coffee"))
        #expect(reaches(total: 1_900, adding: 250, "coffee"))
    }

    /// Dix verres de 8 oz tombent un cheveu sous 80 oz : l'app dit 100 %.
    @Test func ouncesReachTheGoalDespiteRounding() {
        let glass = AppUnit.oz.toMl(8)
        let nine = (0..<9).reduce(0.0) { total, _ in total + glass }
        #expect(reaches(total: nine, target: AppUnit.oz.toMl(80), adding: glass))
    }
}

//
//  ChallengeDrinkTests.swift
//  HydroBarTests
//
//  Les défis sur ce qu'on boit (spec Défis « sans X » § 3 à § 5) : règles
//  lues dans les traits, jour sans prise non compté, jugement en fin de
//  journée, départ le lendemain après un écart, ordre des listes, indice
//  de « Sans alcool », valeurs brutes synchronisées.
//

import Testing
import Foundation
@testable import HydroBar

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func at(_ hour: Int, _ minute: Int = 0, day: Int = 14) -> Date {
    paris.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
}

/// Heures actives 8 h – 22 h, objectif 2 L.
private let workDay = Challenge.Day(startHour: 8, endHour: 22, goalMl: 2_000)
private let epoch = Date(timeIntervalSince1970: 0)
private let beer = DrinkKind(id: "beer", name: "Bière", symbol: "mug.fill", tint: DrinkPalette.amber, factor: 0.9,
                             archived: false, modifiedAt: epoch, traits: .alcoholic)
private let cola = DrinkKind(id: "cola", name: "Cola", symbol: "takeoutbag.and.cup.and.straw.fill", tint: DrinkPalette.red,
                             factor: 0.6, archived: false, modifiedAt: epoch, traits: [.caffeinated, .sugary])
private let infusion = DrinkKind(id: "infusion", name: "Infusion", symbol: "leaf.fill", tint: DrinkPalette.sage,
                                 factor: 1, archived: false, modifiedAt: epoch)
private let customDrinks = [beer, cola, infusion]

private func sip(_ date: Date, _ drinkID: String? = nil) -> IntakeEvent {
    IntakeEvent(date: date, amountMl: 250, drinkID: drinkID)
}

private func week(_ id: ChallengeID, _ events: [IntakeEvent], now: Date) -> [ChallengeDayState] {
    Challenge.evaluate(id, log: IntakeLog(events: events, customDrinks: customDrinks), start: at(0), now: now,
                       activeHours: { _ in workDay }, calendar: paris)
}

/// Le 14 décembre, vu le lendemain matin.
private func judged(_ id: ChallengeID, _ events: [IntakeEvent]) -> ChallengeDayState {
    week(id, events, now: at(9, day: 15))[0]
}

private func firstDay(_ id: ChallengeID, _ events: [IntakeEvent], now: Date) -> Date {
    Challenge.startDay(for: id, log: IntakeLog(events: events, customDrinks: customDrinks), now: now,
                       activeHours: { _ in workDay }, calendar: paris)
}

@Test func challengeLessAfternoonCoffeeCountsCaffeinatedCustomDrinks() {
    // Le café du matin ne compte pas ; une perso sans trait non plus.
    #expect(judged(.lessAfternoonCoffee, [sip(at(9), "coffee"), sip(at(15), "infusion")]) == .done)
    // Changement : une perso marquée « Caféine » compte après 14 h.
    #expect(judged(.lessAfternoonCoffee, [sip(at(9)), sip(at(15), "cola")]) == .missed)
    #expect(judged(.lessAfternoonCoffee, [sip(at(9)), sip(at(14, 30), "tea")]) == .missed)
    #expect(judged(.lessAfternoonCoffee, []) == .missed)
}

@Test func challengeNoSodaOnlyLooksAtTheBuiltInSoda() {
    #expect(judged(.noSoda, [sip(at(9)), sip(at(12), "juice")]) == .done)
    #expect(judged(.noSoda, [sip(at(9)), sip(at(20), "soda")]) == .missed)
    // Un cola perso n'est pas « le soda » : il compte pour « Moins de sucre ».
    #expect(judged(.noSoda, [sip(at(9), "cola")]) == .done)
    // Un jour sans prise ne compte pas : ne pas ouvrir l'app ne « gagne » pas.
    #expect(judged(.noSoda, []) == .missed)
}

@Test func challengeLessSugarRefusesSodaJuiceAndSugaryCustomDrinks() {
    #expect(judged(.lessSugar, [sip(at(9)), sip(at(13), "coffee"), sip(at(16), "milk")]) == .done)
    #expect(judged(.lessSugar, [sip(at(9)), sip(at(10), "juice")]) == .missed)
    #expect(judged(.lessSugar, [sip(at(9), "soda")]) == .missed)
    #expect(judged(.lessSugar, [sip(at(9)), sip(at(19), "cola")]) == .missed)
    #expect(judged(.lessSugar, []) == .missed)
}

@Test func challengeCoffeeCapAllowsTwoCaffeinatedDrinks() {
    #expect(judged(.coffeeCap, [sip(at(8), "coffee"), sip(at(16), "tea")]) == .done)
    // Deux cafés et rien d'autre : il y a bien une prise, la limite tient.
    #expect(judged(.coffeeCap, [sip(at(8), "coffee"), sip(at(10), "coffee")]) == .done)
    #expect(judged(.coffeeCap, [sip(at(8), "coffee"), sip(at(9), "infusion"), sip(at(10), "coffee")]) == .done)
    // La troisième, perso caféinée comprise, dépasse.
    #expect(judged(.coffeeCap, [sip(at(8), "coffee"), sip(at(10), "tea"), sip(at(17), "cola")]) == .missed)
    #expect(judged(.coffeeCap, []) == .missed)
}

@Test func challengeNoAlcoholReadsTheAlcoholTrait() {
    #expect(judged(.noAlcohol, [sip(at(9)), sip(at(19), "cola")]) == .done)
    #expect(judged(.noAlcohol, [sip(at(9)), sip(at(20), "beer")]) == .missed)
    #expect(judged(.noAlcohol, []) == .missed)
}

@Test func challengeDrinkRulesWaitForTheEndOfTheDay() {
    let water = [sip(at(10))]
    for id in ChallengeID.drinks {
        #expect(Challenge.waitsForEndOfDay(id))
        // Une prise plus tardive pourrait encore défaire la journée.
        #expect(week(id, water, now: at(16))[0] == .open)
        #expect(week(id, water, now: at(22, 5))[0] == .done)
    }
    // Après un écart, le jour ne peut plus être réussi : non compté tout
    // de suite (« missed », affiché gris), sans attendre minuit.
    let excess = water + [sip(at(11), "soda")]
    #expect(week(.noSoda, excess, now: at(10, 30))[0] == .open)
    #expect(week(.noSoda, excess, now: at(16))[0] == .missed)
    #expect(week(.noSoda, excess, now: at(9, day: 15))[0] == .missed)
}

@Test func challengeDrinkRulesStartTomorrowAfterAnExcessToday() {
    let today = at(0)
    let tomorrow = at(0, day: 15)
    // Pas d'écart : aujourd'hui, même tard (une prise d'eau suffira).
    #expect(firstDay(.noSoda, [sip(at(9), "juice")], now: at(21)) == today)
    #expect(firstDay(.noSoda, [sip(at(9), "soda")], now: at(21)) == tomorrow)
    #expect(firstDay(.lessSugar, [sip(at(9), "juice")], now: at(10)) == tomorrow)
    #expect(firstDay(.noAlcohol, [sip(at(19), "beer")], now: at(20)) == tomorrow)
    #expect(firstDay(.coffeeCap, [sip(at(8), "coffee"), sip(at(11), "tea")], now: at(12)) == today)
    #expect(firstDay(.coffeeCap, [sip(at(8), "coffee"), sip(at(11), "tea"), sip(at(14), "cola")], now: at(15)) == tomorrow)
    // Une prise datée après maintenant (horloge d'un autre appareil) ne compte pas encore.
    #expect(firstDay(.noSoda, [sip(at(22), "soda")], now: at(21)) == today)
}

@Test func challengeListsShowTheRhythmThenWhatYouDrink() {
    #expect(ChallengeID.rhythm == [.wakeGlass, .waterFirst, .spread, .noEveningCatchUp, .regularDays])
    #expect(ChallengeID.drinks == [.lessAfternoonCoffee, .coffeeCap, .noSoda, .lessSugar, .noAlcohol])
    #expect(ChallengeID.allCases == ChallengeID.rhythm + ChallengeID.drinks)
    // L'indice de « Sans alcool » tant qu'aucune perso proposée n'est alcoolisée.
    var archivedBeer = beer
    archivedBeer.archived = true
    #expect(Challenge.needsDrinkTagHint(.noAlcohol, customDrinks: []))
    #expect(Challenge.needsDrinkTagHint(.noAlcohol, customDrinks: [cola, infusion, archivedBeer]))
    #expect(!Challenge.needsDrinkTagHint(.noAlcohol, customDrinks: customDrinks))
    #expect(!ChallengeID.allCases.contains { $0 != .noAlcohol && Challenge.needsDrinkTagHint($0, customDrinks: []) })
}

@Test func challengeDrinkIDsTravelAndScreenshot() throws {
    // Valeurs brutes synchronisées. Une version précédente qui ne les connaît
    // pas lit `nil` (aucun défi affiché), jamais un plantage.
    #expect(ChallengeID.drinks.map(\.rawValue) == ["lessAfternoonCoffee", "coffeeCap", "noSoda", "lessSugar", "noAlcohol"])
    for id in ChallengeID.drinks {
        let active = ActiveChallenge(id: id, start: at(10), calendar: paris)
        #expect(active.encoded() == #"{"id":"\#(id.rawValue)","start":"2026-12-14"}"#)
        #expect(ActiveChallenge.decode(active.encoded()) == active)
    }
    #expect(ActiveChallenge.decode(#"{"id":"noJuggling","start":"2026-12-14"}"#) == nil)
    // Historique : la réussite d'un défi inconnu reste une chaîne, comptée pour aucun.
    let records = [ChallengeRecord(id: "noAlcohol", end: "2026-12-20", days: 6),
                   ChallengeRecord(id: "noJuggling", end: "2026-12-27", days: 5)]
    #expect(ChallengeHistory.decode(ChallengeHistory.encode(records)) == records)
    #expect(ChallengeHistory.successCount(of: .noAlcohol, in: records) == 1)
    // Captures : `-HBChallenge noAlcohol:3`.
    let progress = try #require(SanteDebug.challengeProgress(arguments: ["app", "-HBChallenge", "noAlcohol:3"],
                                                             now: at(15), calendar: paris))
    #expect(progress.id == .noAlcohol && progress.dayNumber == 3)
}

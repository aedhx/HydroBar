//
//  TodayDrinksTests.swift
//  HydroBarTests
//
//  La ligne « Boissons du jour » sous l'anneau (spec Boissons sous
//  l'anneau § 2) : apparition, ordre, plafond, somme de la légende.
//

import Testing
import Foundation
@testable import HydroBar

/// Une prise du jour. Coefficients exacts en binaire (0,5, 0,75) : les
/// parts se comparent sans tolérance.
private func todayDrinksEvent(_ ml: Double, _ drinkID: String? = nil, factor: Double? = nil,
                              isAggregate: Bool = false) -> IntakeEvent {
    IntakeEvent(date: Date(timeIntervalSince1970: 1_800_000_000), amountMl: ml, isAggregate: isAggregate,
                drinkID: drinkID, factor: factor)
}

@Test func todayDrinksStaysHiddenOnAWaterOnlyDay() {
    #expect(TodayDrinks.parts(of: []).isEmpty)
    #expect(TodayDrinks.parts(of: [todayDrinksEvent(250), todayDrinksEvent(500)]).isEmpty)
    // Une prise écrite avec l'identifiant de l'eau (fichier importé) reste de l'eau.
    #expect(TodayDrinks.parts(of: [todayDrinksEvent(250, DrinkCatalog.waterID)]).isEmpty)
}

@Test func todayDrinksPutsWaterFirstThenTheCountedParts() {
    let events = [todayDrinksEvent(100), todayDrinksEvent(500, "coffee", factor: 0.75),
                  todayDrinksEvent(300, "tea", factor: 0.5), todayDrinksEvent(200, "sparkling")]
    let parts = TodayDrinks.parts(of: events)
    // L'eau d'abord, même plus petite ; puis les parts comptées (375, 200,
    // 150), pas les volumes bus (500, 300, 200).
    #expect(parts.map(\.drinkID) == ["water", "coffee", "sparkling", "tea"])
    #expect(parts.map(\.hydratedMl) == [100, 375, 200, 150])
}

@Test func todayDrinksGroupsTheRestIntoOthersBeyondFour() {
    let four = [todayDrinksEvent(300), todayDrinksEvent(400, "coffee"), todayDrinksEvent(200, "tea"),
                todayDrinksEvent(200, "juice")]
    // Égalité : par identifiant (« juice » avant « tea »). Quatre boissons :
    // toutes montrées, jamais d'« Autres » pour une seule.
    #expect(TodayDrinks.parts(of: four).map(\.drinkID) == ["water", "coffee", "juice", "tea"])
    let parts = TodayDrinks.parts(of: four + [todayDrinksEvent(100, "soda")])
    #expect(parts.count == TodayDrinks.maxSegments)
    #expect(parts.map(\.drinkID) == ["water", "coffee", "juice", nil])
    #expect(parts.last?.hydratedMl == 300)
}

@Test func todayDrinksSumToTheRingTotal() {
    // La légende de l'anneau additionne les parts comptées de toutes les
    // prises du jour : total repris de la v1 et boisson inconnue compris.
    let events = [todayDrinksEvent(400, isAggregate: true), todayDrinksEvent(250),
                  todayDrinksEvent(500, "coffee", factor: 0.75), todayDrinksEvent(330, "future-drink", factor: 0.5),
                  todayDrinksEvent(250, "tea", factor: 0.5), todayDrinksEvent(330, "juice", factor: 0.75),
                  todayDrinksEvent(200, "soda", factor: 0.5)]
    let parts = TodayDrinks.parts(of: events)
    #expect(parts.count == TodayDrinks.maxSegments)
    #expect(parts.first == TodayDrinks.Part(drinkID: DrinkCatalog.waterID, hydratedMl: 650))
    #expect(parts.map(\.hydratedMl).reduce(0, +) == events.totalHydratedMl)
}

@Test func todayDrinksIgnoresDrinksCountingZero() {
    // Une boisson qui compte 0 ml seule ne montre pas la ligne ; avec d'autres,
    // elle n'a pas de segment « 0 ml ».
    #expect(TodayDrinks.parts(of: [todayDrinksEvent(100), todayDrinksEvent(200, "zero", factor: 0)]).isEmpty)
    let parts = TodayDrinks.parts(of: [todayDrinksEvent(100), todayDrinksEvent(200, "zero", factor: 0),
                                       todayDrinksEvent(200, "tea", factor: 0.5)])
    #expect(parts.map(\.drinkID) == [DrinkCatalog.waterID, "tea"])
}

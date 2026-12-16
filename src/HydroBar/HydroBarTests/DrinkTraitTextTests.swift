//
//  DrinkTraitTextTests.swift
//  HydroBarTests
//
//  Les traits en mots (spec Défis « sans X » § 6) : trois noms, le détail
//  de la liste des boissons, le pied de section de l'éditeur. Indépendant
//  de la langue du Mac hôte.
//

import Testing
import Foundation
@testable import HydroBar

@Test func drinkTraitTextNamesTheTraitsAndListsThem() throws {
    let names = DrinkTraits.all.map(DrinkTraitText.name)
    #expect(Set(names).count == 3)
    #expect(names.allSatisfy { !$0.isEmpty })
    // Eau : le coefficient seul. Café : le coefficient, puis « Caféine ».
    #expect(!DrinkTraitText.detail(of: DrinkCatalog.water).contains("·"))
    let coffee = try #require(DrinkCatalog.builtIn("coffee"))
    #expect(DrinkTraitText.detail(of: coffee).hasSuffix(" · " + DrinkTraitText.name(.caffeinated)))
    // Plusieurs traits : dans l'ordre de l'éditeur.
    var cola = coffee
    cola.traits = [.sugary, .caffeinated]
    let suffix = " · " + DrinkTraitText.name(.caffeinated) + " · " + DrinkTraitText.name(.sugary)
    #expect(DrinkTraitText.detail(of: cola).hasSuffix(suffix))
    #expect(DrinkTraitText.footer.contains(ChallengeText.name(.lessSugar)))
    #expect(DrinkTraitText.footer.contains(ChallengeText.name(.noAlcohol)))
}

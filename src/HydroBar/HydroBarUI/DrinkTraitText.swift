//
//  DrinkTraitText.swift
//  HydroBar
//
//  Les traits d'une boisson en mots (spec Défis « sans X » § 6), communs à
//  l'iPhone et au Mac : l'éditeur de boisson et la liste Réglages › Boissons.
//

import Foundation

enum DrinkTraitText {
    static func name(_ trait: DrinkTraits) -> String {
        switch trait {
        case .caffeinated: String(localized: "Caffeine", comment: "Drink trait: the drink contains caffeine (drink editor, drinks list)")
        case .sugary: String(localized: "Sugar", comment: "Drink trait: the drink is sugary (drink editor, drinks list)")
        case .alcoholic: String(localized: "Alcohol", comment: "Drink trait: the drink contains alcohol (drink editor, drinks list)")
        default: ""
        }
    }

    /// Sous la section « Contient » de l'éditeur.
    static var footer: String {
        String(format: String(localized: "Challenges like “%1$@” or “%2$@” take this into account.",
                              comment: "Drink editor: footer under Contains; %1$@ and %2$@ are challenge names (Less Sugar, No Alcohol)"),
               ChallengeText.name(.lessSugar), ChallengeText.name(.noAlcohol))
    }

    /// Sous le nom dans Réglages › Boissons : « Compte pour 80 % », puis les
    /// traits dans l'ordre de l'éditeur (« Compte pour 80 % · Caféine »).
    static func detail(of drink: DrinkKind) -> String {
        let counts = String(format: String(localized: "Counts as %@", comment: "Drink factor, e.g. Counts as 80 %"),
                            drink.factor.formatted(.percent.precision(.fractionLength(0))))
        return ([counts] + DrinkTraits.all.filter { drink.traits.contains($0) }.map(name)).joined(separator: " · ")
    }
}

//
//  Challenge+Drinks.swift
//  HydroBar
//
//  Les défis sur ce qu'on boit (spec Défis « sans X » § 3) : « Moins de café
//  l'après-midi », « Café plafonné », « Sans soda », « Moins de sucre »,
//  « Sans alcool ». Ils lisent les traits des boissons (`DrinkTraits`) au
//  moment du calcul, demandent au moins une prise réelle dans la journée
//  (un jour sans prise ne « gagne » pas) et se jugent en fin de journée
//  (`waitsForEndOfDay`). Pur.
//

import Foundation

extension ChallengeID {
    /// Défi sur ce qu'on boit plutôt que sur le rythme : second groupe des listes.
    var isAboutDrinks: Bool {
        switch self {
        case .lessAfternoonCoffee, .coffeeCap, .noSoda, .lessSugar, .noAlcohol: true
        case .wakeGlass, .waterFirst, .spread, .noEveningCatchUp, .regularDays: false
        }
    }

    /// « Votre rythme », dans l'ordre des listes.
    static var rhythm: [ChallengeID] { allCases.filter { !$0.isAboutDrinks } }
    /// « Ce que vous buvez », dans l'ordre des listes.
    static var drinks: [ChallengeID] { allCases.filter(\.isAboutDrinks) }
}

extension Challenge {
    /// « Café plafonné » : au plus deux prises caféinées dans la journée
    /// (en nombre de prises, pas en volume).
    static let caffeineCap = 2
    /// « Sans soda » vise le soda intégré : aucun trait ne dit « soda ».
    static let sodaID = "soda"

    /// La règle d'un défi sur ce qu'on boit : au moins une prise, et la limite tenue.
    static func isDrinkRuleMet(_ id: ChallengeID, events: [IntakeEvent], context: DayContext) -> Bool {
        !events.isEmpty && isWithinDrinkLimit(id, events: events, context: context)
    }

    /// Vrai tant que la limite tient : aucune prise interdite, ou au plus
    /// `caffeineCap` pour « Café plafonné ». Une prise à venir ne peut que la
    /// dépasser : c'est aussi « peut encore réussir » (`canStillSucceed`).
    static func isWithinDrinkLimit(_ id: ChallengeID, events: [IntakeEvent], context: DayContext) -> Bool {
        offending(id, events: events, context: context).count <= (id == .coffeeCap ? caffeineCap : 0)
    }

    /// Les prises du jour qui comptent contre le défi ; aucune pour un défi du rythme.
    static func offending(_ id: ChallengeID, events: [IntakeEvent], context: DayContext) -> [IntakeEvent] {
        func has(_ trait: DrinkTraits, _ event: IntakeEvent) -> Bool {
            DrinkCatalog.traits(of: event.drinkID, custom: context.customDrinks).contains(trait)
        }
        switch id {
        case .lessAfternoonCoffee:
            guard let afternoon = ActiveWindow.wallClock(hour: afternoonHour, on: context.day, calendar: context.calendar)
            else { return [] }
            return events.filter { $0.date >= afternoon && has(.caffeinated, $0) }
        case .coffeeCap: return events.filter { has(.caffeinated, $0) }
        case .noSoda: return events.filter { $0.drinkID == sodaID }
        case .lessSugar: return events.filter { has(.sugary, $0) }
        case .noAlcohol: return events.filter { has(.alcoholic, $0) }
        case .wakeGlass, .waterFirst, .spread, .noEveningCatchUp, .regularDays: return []
        }
    }

    /// « Sans alcool » quand aucune boisson perso proposée n'est marquée
    /// « Alcool » : une ligne sous sa règle renvoie à l'éditeur de boisson.
    static func needsDrinkTagHint(_ id: ChallengeID, customDrinks: [DrinkKind]) -> Bool {
        id == .noAlcohol && !DrinkCatalog.hasCustomDrink(with: .alcoholic, in: customDrinks)
    }
}

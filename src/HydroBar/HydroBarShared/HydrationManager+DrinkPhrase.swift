//
//  HydrationManager+DrinkPhrase.swift
//  HydroBar
//
//  La phrase du formulaire d'une boisson oubliée, lue avec les boissons, les
//  touches et la langue de la personne. Elle n'est jamais gardée.
//

import Foundation

extension HydrationManager {
    /// Celle des textes de l'app, et non de l'appareil.
    static var textLanguage: String { Bundle.main.preferredLocalizations.first ?? "en" }

    func drinkPhraseParser(now: Date) -> DrinkPhraseParser {
        DrinkPhraseParser(language: Self.textLanguage, customDrinks: customDrinks.filter { !$0.archived }, presets: quickPresets,
                          now: now, calendar: .current, locale: .current)
    }
}

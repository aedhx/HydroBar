//
//  PresetSuggestionText.swift
//  HydroBar
//
//  Les textes de la plaque « Suggestion de touche » de l'iPhone.
//

import Foundation

enum PresetSuggestionText {
    /// « 33 cl revient souvent ».
    static func title(amount: String) -> String {
        String(format: String(localized: "%@ comes up often", comment: "Preset suggestion plate title; %@ is an amount"),
               amount)
    }

    /// « En faire une touche à la place de 25 cl ? ».
    static func question(replacing: String) -> String {
        String(format: String(localized: "Make it a key instead of %@?",
                              comment: "Preset suggestion plate sentence; %@ is the amount of the key it would replace"),
               replacing)
    }

    /// Le bouton : « Remplacer 25 cl ».
    static func action(replacing: String) -> String {
        String(format: String(localized: "Replace %@", comment: "Preset suggestion: replace this preset; %@ is an amount"),
               replacing)
    }
}

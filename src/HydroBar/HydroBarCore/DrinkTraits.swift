//
//  DrinkTraits.swift
//  HydroBar
//
//  Ce que contient une boisson (spec Défis « sans X » § 2) : caféine, sucre,
//  alcool. Fixes pour les boissons intégrées, choisis dans l'éditeur pour
//  une perso. Les défis sur ce qu'on boit les lisent au moment du calcul :
//  ils ne sont jamais figés dans les prises. Pur.
//

import Foundation

/// Masque de bits : un seul entier dans le fichier JSON et dans la fiche
/// `Drink` (champ `traits`), dans un ordre stable. Un bit inconnu, écrit
/// par une version plus récente, est gardé tel quel.
struct DrinkTraits: OptionSet, Hashable, Codable {
    let rawValue: Int

    static let caffeinated = DrinkTraits(rawValue: 1 << 0)
    static let sugary = DrinkTraits(rawValue: 1 << 1)
    static let alcoholic = DrinkTraits(rawValue: 1 << 2)

    /// Les traits de l'éditeur, dans l'ordre d'affichage.
    static let all: [DrinkTraits] = [.caffeinated, .sugary, .alcoholic]

    /// Le symbole de l'interrupteur d'un trait seul, dans l'éditeur.
    var symbol: String {
        switch self {
        case .caffeinated: "cup.and.heat.waves.fill"
        case .sugary: "cube.fill"
        case .alcoholic: "wineglass.fill"
        default: "circle"
        }
    }
}

extension DrinkCatalog {
    /// Traits fixes des boissons intégrées. Le soda n'est pas caféiné :
    /// beaucoup ne le sont pas, et les défis du café parlent de café et de
    /// thé (un cola se crée en boisson perso). Le thé l'est, infusion
    /// comprise, comme avant. Aucune intégrée n'est alcoolisée.
    static let builtInTraits: [String: DrinkTraits] = [
        "tea": .caffeinated, "coffee": .caffeinated, "juice": .sugary, "soda": .sugary,
    ]

    /// Les traits de la boisson d'une prise : `nil` (l'eau) et un
    /// identifiant inconnu n'en ont aucun ; une perso archivée garde les siens.
    static func traits(of drinkID: String?, custom: [DrinkKind]) -> DrinkTraits {
        resolve(drinkID, custom: custom).traits
    }

    /// Une boisson perso encore proposée (non archivée) porte-t-elle ce trait ?
    static func hasCustomDrink(with trait: DrinkTraits, in custom: [DrinkKind]) -> Bool {
        custom.contains { !$0.archived && $0.traits.contains(trait) }
    }
}

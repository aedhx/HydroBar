//
//  TodayDrinks.swift
//  HydroBarCore
//
//  La ligne « Boissons du jour » sous l'anneau de l'iPhone (spec Boissons
//  sous l'anneau § 2) : la part comptée de chaque boisson du jour, l'eau
//  d'abord, puis de la plus grande part à la plus petite. Les parts somment
//  au total de l'anneau (`currentMl`, hors maintien en cours) : la ligne
//  explique la légende « 1,8 L / 2 L ». Pur.
//

import Foundation

enum TodayDrinks {
    struct Part: Equatable, Identifiable {
        /// La boisson (`"water"` pour l'eau) ; `nil` : « Autres », la somme
        /// des boissons au-delà des trois premières.
        let drinkID: String?
        /// Part comptée, celle de l'anneau et de sa légende. Jamais le volume bu.
        let hydratedMl: Double

        var id: String { drinkID ?? "" }
    }

    /// Segments affichés au plus : jusqu'à 4 boissons, toutes ; au-delà, les
    /// 3 premières puis « Autres ». Jamais d'« Autres » pour une seule boisson.
    static let maxSegments = 4

    /// Les parts du jour, ordonnées. Vide si seule l'eau a été bue, ou rien :
    /// la ligne ne s'affiche pas (même règle que la carte « Boissons »).
    static func parts(of events: [IntakeEvent]) -> [Part] {
        let ranked = Dictionary(grouping: events) { $0.drinkID ?? DrinkCatalog.waterID }
            .mapValues(\.totalHydratedMl)
            .sorted { lhs, rhs in
                let (leftIsWater, rightIsWater) = (lhs.key == DrinkCatalog.waterID, rhs.key == DrinkCatalog.waterID)
                if leftIsWater != rightIsWater { return leftIsWater }
                // La plus grande part d'abord ; à égalité, par identifiant (ordre stable).
                return (lhs.value, rhs.key) > (rhs.value, lhs.key)
            }
            .map { Part(drinkID: $0.key, hydratedMl: $0.value) }
        // Une boisson qui ne compte rien n'a pas de segment « 0 ml », et ne
        // suffit pas à montrer la ligne.
        let counted = ranked.filter { $0.hydratedMl > 0 }
        guard counted.contains(where: { $0.drinkID != DrinkCatalog.waterID }) else { return [] }
        return grouped(counted)
    }

    private static func grouped(_ ranked: [Part]) -> [Part] {
        guard ranked.count > maxSegments else { return ranked }
        let others = ranked.dropFirst(maxSegments - 1).map(\.hydratedMl).reduce(0, +)
        return Array(ranked.prefix(maxSegments - 1)) + [Part(drinkID: nil, hydratedMl: others)]
    }
}

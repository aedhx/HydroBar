//
//  QuickPresetEditing.swift
//  HydroBarCore
//
//  Touches rapides de 3 à 6 (spec Personnalisation § 3.1) : ajouter une
//  touche, en retirer une, et les répartir en rangées (iPhone et popover
//  Mac). Seuls les gestes d'édition respectent les bornes : une liste reçue
//  hors bornes (ancienne version, import, synchro) s'affiche telle quelle.
//

import Foundation

extension QuickPresetStorage {
    /// Nombre de touches permis par les éditeurs.
    static let countRange = 3...6

    /// Volumes proposés à une nouvelle touche : le premier absent des
    /// touches est pris (25 cl, 33 cl, 15 cl, 1 L, 40 cl, 60 cl, 10 cl).
    static let newKeyCandidatesMl: [Double] = [250, 330, 150, 1_000, 400, 600, 100]

    /// Les touches et une touche d'eau de plus, à la fin ; `nil` à 6 touches.
    /// Les autres touches restent telles qu'écrites.
    static func appendingKey(to presets: [QuickPreset]) -> [QuickPreset]? {
        guard presets.count < countRange.upperBound else { return nil }
        let used = Set(presets.map(\.ml))
        let ml = newKeyCandidatesMl.first { !used.contains($0) } ?? newKeyCandidatesMl[0]
        return presets + [.water(ml)]
    }

    /// Les touches sans celle de rang `index` ; `nil` à 3 touches ou pour un
    /// rang invalide.
    static func removingKey(at index: Int, from presets: [QuickPreset]) -> [QuickPreset]? {
        guard presets.count > countRange.lowerBound, presets.indices.contains(index) else { return nil }
        var result = presets
        result.remove(at: index)
        return result
    }
}

/// Répartition des touches en rangées : une seule jusqu'à `maxPerRow`,
/// sinon des rangées équilibrées, les plus longues en haut.
enum QuickPresetLayout {
    /// L'iPhone tient 4 touches par rangée ; le popover Mac (320 pt), 3.
    static let phoneMaxPerRow = 4
    static let macMaxPerRow = 3

    static func rows(count: Int, maxPerRow: Int) -> [Range<Int>] {
        guard count > 0 else { return [] }
        let perRow = max(maxPerRow, 1)
        let rowCount = (count + perRow - 1) / perRow
        let base = count / rowCount
        let extra = count % rowCount
        var rows: [Range<Int>] = []
        var start = 0
        for row in 0..<rowCount {
            let length = base + (row < extra ? 1 : 0)
            rows.append(start..<(start + length))
            start += length
        }
        return rows
    }
}

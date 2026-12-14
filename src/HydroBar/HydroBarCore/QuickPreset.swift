//
//  QuickPreset.swift
//  HydroBar
//
//  Touches rapides typées (spec § 3.4) : « boisson + volume », eau par
//  défaut. La clé `quickPresets` (JSON) remplace `presetsMl` ([Double]),
//  qui est lue une fois puis laissée en place pour pouvoir revenir en arrière.
//

import Foundation

struct QuickPreset: Codable, Hashable {
    var ml: Double
    var drinkID: String

    var isWater: Bool { drinkID == DrinkCatalog.waterID }

    static func water(_ ml: Double) -> QuickPreset {
        QuickPreset(ml: ml, drinkID: DrinkCatalog.waterID)
    }
}

enum QuickPresetStorage {
    static let key = "quickPresets"
    /// Ancien format : volumes d'eau en ml.
    static let legacyKey = "presetsMl"
    static let defaults: [QuickPreset] = [200, 500, 750].map(QuickPreset.water)

    /// `nil` pour une valeur absente, illisible ou vide.
    static func decode(_ raw: String?) -> [QuickPreset]? {
        guard let data = raw?.data(using: .utf8),
              let presets = try? JSONDecoder().decode([QuickPreset].self, from: data)
        else { return nil }
        let valid = presets.filter { $0.ml.isFinite && $0.ml > 0 }
        return valid.isEmpty ? nil : valid
    }

    /// Lit l'ancienne clé : chaque volume devient une touche d'eau.
    static func legacyDecode(_ raw: String?) -> [QuickPreset]? {
        guard let data = raw?.data(using: .utf8),
              let values = try? JSONDecoder().decode([Double].self, from: data)
        else { return nil }
        let valid = values.filter { $0.isFinite && $0 > 0 }
        return valid.isEmpty ? nil : valid.map(QuickPreset.water)
    }

    /// JSON à clés triées : la synchro compare des valeurs JSON, elles doivent
    /// être identiques d'un appareil à l'autre.
    static func encode(_ presets: [QuickPreset]) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(presets), let raw = String(data: data, encoding: .utf8) else { return "[]" }
        return raw
    }

    /// La nouvelle clé, sinon l'ancienne, sinon les valeurs par défaut.
    static func load(quickRaw: String?, legacyRaw: String?) -> [QuickPreset] {
        decode(quickRaw) ?? legacyDecode(legacyRaw) ?? defaults
    }

    /// Une touche dont la boisson perso est archivée ou inconnue revient à
    /// l'eau, au même volume (spec § 3.2).
    static func resolvingArchived(_ presets: [QuickPreset], custom: [DrinkKind]) -> [QuickPreset] {
        presets.map { preset in
            if DrinkCatalog.builtIn(preset.drinkID) != nil { return preset }
            if let drink = custom.first(where: { $0.id == preset.drinkID }), !drink.archived { return preset }
            return .water(preset.ml)
        }
    }

    /// Les touches telles qu'écrites, celles de la boisson archivée revenues
    /// à l'eau, au même volume. Les autres restent telles quelles, même si
    /// leur boisson est encore inconnue ici (synchro).
    static func archiving(_ drinkID: String, in presets: [QuickPreset]) -> [QuickPreset] {
        presets.map { $0.drinkID == drinkID ? .water($0.ml) : $0 }
    }

    /// Les touches, avec le volume de l'une d'elles changé. Elles ne sont pas
    /// résolues : la boisson d'une autre touche, encore inconnue ici (synchro),
    /// reste telle quelle. `nil` si l'indice ou le volume sont invalides.
    static func settingVolume(_ ml: Double, at index: Int, in presets: [QuickPreset]) -> [QuickPreset]? {
        guard presets.indices.contains(index), ml.isFinite, ml > 0 else { return nil }
        var result = presets
        result[index].ml = ml
        return result
    }

    static func settingDrink(_ drinkID: String, at index: Int, in presets: [QuickPreset]) -> [QuickPreset]? {
        guard presets.indices.contains(index) else { return nil }
        var result = presets
        result[index].drinkID = drinkID
        return result
    }

    /// Valeur à écrire dans la nouvelle clé pour reprendre l'ancienne, une
    /// seule fois ; `nil` s'il n'y a rien à migrer.
    static func migratedRaw(quickRaw: String, defaults: UserDefaults) -> String? {
        guard quickRaw.isEmpty, let legacy = legacyDecode(defaults.string(forKey: legacyKey)) else { return nil }
        return encode(legacy)
    }

    /// Des touches ont-elles déjà été réglées (accueil à ne pas imposer) ?
    static func hasStored(in defaults: UserDefaults) -> Bool {
        defaults.object(forKey: key) != nil || defaults.object(forKey: legacyKey) != nil
    }
}

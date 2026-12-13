//
//  HydrationManager+Drinks.swift
//  HydroBar
//
//  Boissons et touches typées (spec § 3) : la logique vit ici, les réglages
//  (@AppStorage) restent dans la classe.
//

import Foundation

extension HydrationManager {

    // MARK: - Boissons

    /// Boissons perso, archivées comprises.
    var customDrinks: [DrinkKind] { log.customDrinks }

    /// Boissons intégrées masquées. L'eau ne se masque pas.
    var hiddenDrinks: Set<String> {
        get {
            guard let data = hiddenDrinksRaw.data(using: .utf8),
                  let ids = try? JSONDecoder().decode([String].self, from: data)
            else { return [] }
            return Set(ids).subtracting([DrinkCatalog.waterID])
        }
        set {
            objectWillChange.send()
            let ids = newValue.subtracting([DrinkCatalog.waterID]).sorted()
            hiddenDrinksRaw = (try? String(data: JSONEncoder().encode(ids), encoding: .utf8)) ?? "[]"
            syncToAppGroup()
        }
    }

    /// Les pastilles : intégrées non masquées, puis perso non archivées.
    var visibleDrinks: [DrinkKind] {
        DrinkCatalog.visible(custom: log.customDrinks, hidden: hiddenDrinks)
    }

    /// La liste complète du choix « Toutes… ».
    var selectableDrinks: [DrinkKind] {
        DrinkCatalog.selectable(custom: log.customDrinks)
    }

    func drink(withID id: String?) -> DrinkKind {
        DrinkCatalog.resolve(id, custom: log.customDrinks)
    }

    func drinkName(_ drink: DrinkKind) -> String {
        DrinkCatalog.displayName(drink)
    }

    /// Crée ou modifie une boisson perso.
    @discardableResult
    func saveCustomDrink(_ drink: DrinkKind) -> DrinkKind? {
        guard let saved = journal.saveCustomDrink(drink) else { return nil }
        publishJournal()
        syncToAppGroup()
        return saved
    }

    /// Archive une boisson perso. Les touches qui la portaient reviennent à
    /// l'eau, au même volume, et c'est écrit.
    func archiveCustomDrink(id: String) {
        guard journal.archiveCustomDrink(id: id) != nil else { return }
        publishJournal()
        quickPresets = quickPresets
    }

    // MARK: - Touches typées

    /// Ajoute la boisson d'une touche.
    func add(_ preset: QuickPreset) {
        addDrink(amount: preset.ml, drink: drink(withID: preset.drinkID))
    }

    func setPresetVolume(_ ml: Double, at index: Int) {
        var presets = quickPresets
        guard presets.indices.contains(index), ml.isFinite, ml > 0 else { return }
        presets[index].ml = ml
        quickPresets = presets
    }

    func setPresetDrink(_ drinkID: String, at index: Int) {
        var presets = quickPresets
        guard presets.indices.contains(index) else { return }
        presets[index].drinkID = drinkID
        quickPresets = presets
    }

    /// « 25 cl » pour l'eau, « 25 cl de café » sinon.
    func presetTitle(_ preset: QuickPreset) -> String {
        let amount = displayValue(for: preset.ml)
        guard !preset.isWater else { return amount }
        return String(format: String(localized: "%1$@ of %2$@",
                                     comment: "An amount of a drink: the amount, then the drink name"),
                      amount, drinkName(drink(withID: preset.drinkID)))
    }

    /// Recopie une fois les anciens volumes (`presetsMl`) en touches d'eau,
    /// sans toucher à l'ancienne clé.
    func migrateLegacyPresetsIfNeeded() {
        guard quickPresetsRaw.isEmpty,
              let legacy = QuickPresetStorage.legacyDecode(UserDefaults.standard.string(forKey: QuickPresetStorage.legacyKey))
        else { return }
        quickPresetsRaw = QuickPresetStorage.encode(legacy)
    }

    // MARK: - Instantané du widget

    func snapshotPreset(_ preset: QuickPreset) -> SnapshotPreset {
        let drink = drink(withID: preset.drinkID)
        return SnapshotPreset(ml: preset.ml, drinkID: drink.id, name: drinkName(drink), symbol: drink.symbol,
                              tintHex: DrinkPalette.tint(at: drink.tint).hex, factor: drink.factor)
    }

    /// Boissons visibles, puis celles des touches qui seraient masquées.
    var snapshotDrinks: [SnapshotDrink] {
        var drinks = visibleDrinks
        for preset in quickPresets where !drinks.contains(where: { $0.id == preset.drinkID }) {
            drinks.append(drink(withID: preset.drinkID))
        }
        return drinks.map { drink in
            SnapshotDrink(id: drink.id, name: drinkName(drink), symbol: drink.symbol,
                          tintHex: DrinkPalette.tint(at: drink.tint).hex, factor: drink.factor)
        }
    }
}

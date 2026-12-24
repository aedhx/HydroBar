//
//  HydrationManager+TodayEdit.swift
//  HydroBar
//
//  Personnalisation (spec Personnalisation § 3, 4.3 et 7) : touches de 3 à
//  6 et leur ordre (spec Correctifs perso § 2), boisson de « Maintenir pour ajouter », texte de la plaque « Annuler »
//  après un ajout. Les touches restent le réglage synchronisé `quickPresets`.
//

import Foundation

extension HydrationManager {

    // MARK: - Touches de 3 à 6

    var canAddQuickPreset: Bool {
        QuickPresetStorage.appendingKey(to: storedQuickPresets) != nil
    }

    var canRemoveQuickPreset: Bool {
        storedQuickPresets.count > QuickPresetStorage.countRange.lowerBound
    }

    /// Ajoute une touche d'eau à la fin.
    /// - Returns: son rang, pour ouvrir aussitôt son éditeur ; `nil` à 6 touches.
    @discardableResult
    func appendQuickPreset() -> Int? {
        guard let presets = QuickPresetStorage.appendingKey(to: storedQuickPresets) else { return nil }
        quickPresets = presets
        return presets.count - 1
    }

    /// Retire la touche de rang `index` ; rien à 3 touches.
    func removeQuickPreset(at index: Int) {
        guard let presets = QuickPresetStorage.removingKey(at: index, from: storedQuickPresets) else { return }
        quickPresets = presets
    }

    /// La flèche ou l'action VoiceOver qui déplace la touche est-elle active ?
    func canMoveQuickPreset(at index: Int, by offset: Int) -> Bool {
        QuickPresetStorage.canMoveKey(at: index, by: offset, count: storedQuickPresets.count)
    }

    /// Place la touche de rang `source` au rang `destination` (spec
    /// Correctifs perso § 2). L'ordre part avec `quickPresets` : synchro,
    /// widget, notifications (les 3 premières).
    /// - Returns: son nouveau rang, pour que l'éditeur la suive ; `nil` si rien n'a bougé.
    @discardableResult
    func moveQuickPreset(from source: Int, to destination: Int) -> Int? {
        let stored = storedQuickPresets
        guard let presets = QuickPresetStorage.movingKey(from: source, to: destination, in: stored) else { return nil }
        quickPresets = presets
        return min(max(destination, 0), stored.count - 1)
    }

    // MARK: - Boisson du maintien (iPhone, réglage local)

    /// La boisson de « Maintenir pour ajouter » pour la valeur brute de
    /// `TodayLayout.holdDrinkKey` : l'eau par défaut ou si elle est archivée.
    func holdDrink(raw: String?) -> DrinkKind {
        drink(withID: TodayLayout.holdDrinkID(raw, custom: log.customDrinks))
    }

    /// La liste du menu de la boisson du maintien (panneau et bouton).
    func holdDrinkChoices(raw: String?) -> [DrinkKind] {
        TodayLayout.holdDrinkChoices(visible: visibleDrinks, current: holdDrink(raw: raw))
    }

    // MARK: - Plaque « Annuler » après un ajout

    /// « +20 cl », jamais coupé entre le nombre et l'unité.
    func addedAmount(for event: IntakeEvent) -> String {
        "+" + displayValue(for: event.amountMl).replacingOccurrences(of: " ", with: "\u{00A0}")
    }

    /// « +20 cl » pour l'eau, « +20 cl · Café » sinon (volume bu).
    func addedText(for event: IntakeEvent) -> String {
        let amount = addedAmount(for: event)
        guard let id = event.drinkID, id != DrinkCatalog.waterID else { return amount }
        return String(format: String(localized: "%1$@ · %2$@", comment: "A key: the amount, then the drink name"),
                      amount, drinkName(drink(withID: id)))
    }
}

//
//  HydrationManager+Features.swift
//  HydroBar
//
//  Mode gourde et preset suggéré : la logique vit ici, les réglages
//  (@AppStorage) restent dans la classe.
//

import Foundation

extension HydrationManager {

    // MARK: - Mode gourde

    // `journal.log`, pas `log` : pendant une réception, le journal est déjà à
    // jour quand la contenance change, et publié ensuite seulement.
    var currentBottle: Int {
        let now = Date()
        let stored = bottleDayKey == IntakeLog.dayKey(for: now, calendar: .current) ? bottleNumber : 1
        return Bottle.current(stored: stored, events: journal.log.events, on: now, calendar: .current)
    }

    /// Quantité déjà bue dans la gourde en cours.
    var bottleDrunkMl: Double {
        Bottle.drunkMl(events: journal.log.events, bottle: currentBottle, on: Date(), calendar: .current)
    }

    /// Enregistre ce qui manque pour que la gourde soit à `fraction`. Finie,
    /// elle laisse place à la suivante.
    func setBottleLevel(_ fraction: Double) {
        guard let next = Bottle.next(toward: fraction, bottle: currentBottle, drunkMl: bottleDrunkMl,
                                     capacityMl: bottleCapacityMl) else { return }
        addWater(amount: next.amountMl, bottle: next.bottle)
    }

    /// Contenance réglée ici ou reçue d'iCloud. Une gourde finie qui ne l'est
    /// plus laisse place à une neuve.
    func bottleCapacityDidChange() {
        let old = knownBottleCapacityMl
        knownBottleCapacityMl = bottleCapacityMl
        if Bottle.isOutgrown(drunkMl: bottleDrunkMl, from: old, to: bottleCapacityMl) { startNewBottle() }
    }

    func startNewBottle() {
        objectWillChange.send()
        let next = currentBottle + 1
        bottleDayKey = IntakeLog.dayKey(for: Date(), calendar: .current)
        bottleNumber = next
    }

    // MARK: - Preset suggéré

    private var dismissedSuggestions: Set<String> {
        PresetSuggestion.dismissedTokens(dismissedSuggestionsRaw)
    }

    var presetSuggestion: (preset: QuickPreset, replacingIndex: Int)? {
        #if DEBUG
        // `-HBSuggestion on` : « 33 cl d'eau » à la place de la dernière
        // touche, tant qu'il n'est pas refusé (captures et recette, spec
        // Boissons sous l'anneau § 5).
        if UserDefaults.standard.string(forKey: "HBSuggestion") == "on",
           !dismissedSuggestions.contains(PresetSuggestion.token(drinkID: DrinkCatalog.waterID, ml: 330)) {
            return (QuickPreset.water(330), max(quickPresets.count - 1, 0))
        }
        #endif
        return PresetSuggestion.suggest(events: log.events, presets: quickPresets, now: Date(),
                                        dismissed: dismissedSuggestions, allowedDrinkIDs: allowedPresetDrinkIDs)
    }

    func acceptPresetSuggestion() {
        guard let suggestion = presetSuggestion else { return }
        var presets = storedQuickPresets
        guard presets.indices.contains(suggestion.replacingIndex) else { return }
        presets[suggestion.replacingIndex] = suggestion.preset
        quickPresets = presets
    }

    func dismissPresetSuggestion() {
        guard let suggestion = presetSuggestion else { return }
        objectWillChange.send()
        let token = PresetSuggestion.token(drinkID: suggestion.preset.drinkID, ml: suggestion.preset.ml)
        dismissedSuggestionsRaw = dismissedSuggestions.union([token]).sorted().joined(separator: ",")
    }
}

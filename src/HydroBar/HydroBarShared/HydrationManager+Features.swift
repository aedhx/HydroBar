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

    var currentBottle: Int {
        bottleDayKey == IntakeLog.dayKey(for: Date(), calendar: .current) ? bottleNumber : 1
    }

    /// Quantité déjà bue dans la gourde en cours.
    var bottleDrunkMl: Double {
        Bottle.drunkMl(events: log.events, bottle: currentBottle, on: Date(), calendar: .current)
    }

    /// Enregistre ce qui manque pour que la gourde soit à `fraction`.
    func setBottleLevel(_ fraction: Double) {
        guard let amount = Bottle.amountToReach(fraction: fraction, drunkMl: bottleDrunkMl,
                                                capacityMl: bottleCapacityMl) else { return }
        addWater(amount: amount, bottle: currentBottle)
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

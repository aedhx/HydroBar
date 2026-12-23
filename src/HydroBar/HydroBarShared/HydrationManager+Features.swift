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

    // `journal.log`, pas `log` : pendant une réception, le journal est à jour
    // avant d'être publié, et la contenance se juge entre les deux.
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

    /// Contenance réglée ici, maintenant. Reçue d'iCloud, elle a déjà été
    /// jugée à sa date (`SyncReception.apply`) : rien ne change alors.
    func bottleCapacityDidChange() {
        bottleCapacityDidChange(to: bottleCapacityMl, at: Date())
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

    /// La suggestion avec la touche qu'elle remplace. Lit 30 jours de journal :
    /// ne pas appeler depuis un `body`.
    func presetOffer() -> PresetOffer? {
        guard let suggestion = presetSuggestion, quickPresets.indices.contains(suggestion.replacingIndex) else { return nil }
        return PresetOffer(preset: suggestion.preset, replaced: quickPresets[suggestion.replacingIndex], index: suggestion.replacingIndex)
    }

    func acceptPresetSuggestion() {
        if let offer = presetOffer() { accept(offer) }
    }

    /// Les touches ont changé depuis l'affichage : rien n'est remplacé.
    func accept(_ offer: PresetOffer) {
        var presets = storedQuickPresets
        guard offer.isValid(in: quickPresets), presets.indices.contains(offer.index) else { return }
        presets[offer.index] = offer.preset
        quickPresets = presets
    }

    func dismissPresetSuggestion() {
        if let suggestion = presetSuggestion { dismissSuggestion(of: suggestion.preset) }
    }

    func dismissSuggestion(of preset: QuickPreset) {
        objectWillChange.send()
        let token = PresetSuggestion.token(drinkID: preset.drinkID, ml: preset.ml)
        dismissedSuggestionsRaw = dismissedSuggestions.union([token]).sorted().joined(separator: ",")
    }
}

//
//  PresetSuggestionPlate.swift
//  HydroBariOS
//
//  La plaque « Suggestion de touche » de l'iPhone (spec Cartes et plaques
//  § 6) : une quantité revient souvent sans avoir de touche ; la plaque
//  propose de remplacer la touche la moins utilisée, que l'écran met en
//  évidence derrière. Remplace PresetSuggestionBanner sur iPhone.
//

import SwiftUI

struct PresetSuggestionPlate: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        if let suggestion = manager.presetSuggestion,
           manager.quickPresets.indices.contains(suggestion.replacingIndex) {
            let replaced = manager.presetTitle(manager.quickPresets[suggestion.replacingIndex])
            PlateView(symbol: "sparkles", symbolColor: Brand.waterLight,
                      title: PresetSuggestionText.title(amount: manager.presetTitle(suggestion.preset)),
                      message: PresetSuggestionText.question(replacing: replaced),
                      actionTitle: PresetSuggestionText.action(replacing: replaced),
                      onAction: { manager.acceptPresetSuggestion() },
                      onDismiss: { manager.dismissPresetSuggestion() })
                .transition(.opacity)
        }
    }
}

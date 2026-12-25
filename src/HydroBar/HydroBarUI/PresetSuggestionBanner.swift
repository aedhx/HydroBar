//
//  PresetSuggestionBanner.swift
//  HydroBar
//
//  « Vous ajoutez souvent 33 cl : en faire un preset ? » — proposé quand une
//  quantité revient au moins cinq fois en 30 jours sans correspondre à aucun
//  preset. Elle remplace le preset le moins utilisé. Un refus est retenu.
//  Des textes, pas le manager : chercher la quantité lit 30 jours de journal,
//  ce que `PopoverPlateClock` fait hors du rendu.
//

#if os(macOS)
import SwiftUI

struct PresetSuggestionBanner: View {
    /// La quantité proposée et celle de la touche remplacée, avec leur unité.
    let amount: String
    let replaced: String
    let onAccept: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label {
                Text(String(format: String(localized: "You often log %@. Make it a preset?",
                                           comment: "Preset suggestion; %@ is an amount"), amount))
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "sparkles")
                    .foregroundStyle(Theme.mark)
            }
            .font(Theme.Font.callout)

            HStack(spacing: 8) {
                Button(String(format: String(localized: "Replace %@", comment: "Preset suggestion: replace this preset; %@ is an amount"),
                              replaced), action: onAccept)
                    .popoverButton()
                Button(String(localized: "No Thanks", comment: "Preset suggestion: dismiss"), action: onDismiss)
                    .popoverButton()
            }
            .controlSize(.small)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(PopoverPlate())
    }
}
#endif

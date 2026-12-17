//
//  AppearanceSettingsCard.swift
//  HydroBar
//
//  Carte « Apparence » de la page Général : le style des cartes
//  (spec 2026-12-17 § 5).
//

import SwiftUI

struct AppearanceSettingsCard: View {
    @AppStorage(CardStyle.storageKey) private var stored = CardStyle.glass.rawValue
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        SettingsCard(
            title: Text("Appearance", comment: "Settings section: look of the app"),
            footer: reduceTransparency ? Text(verbatim: CardStyleText.reducedTransparencyFooter) : nil
        ) {
            Picker(selection: Binding(
                get: { CardStyle.selectable(stored: stored, supportsLiquidGlass: LiquidGlass.isSupported).rawValue },
                set: { stored = $0 }
            )) {
                ForEach(CardStyle.available(supportsLiquidGlass: LiquidGlass.isSupported), id: \.self) { style in
                    Text(verbatim: CardStyleText.name(style)).tag(style.rawValue)
                }
            } label: {
                Text("Card Style", comment: "Appearance settings section: how cards look")
            }
            .pickerStyle(.radioGroup)
        }
    }
}

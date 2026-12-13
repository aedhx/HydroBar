// AddWaterControl.swift
// Target Membership: HydroBarWidget ONLY
//
// Bouton du Centre de contrôle (macOS 26 et iOS 18, roadmap F10) : ajoute le premier
// preset sans ouvrir HydroBar. Il passe par le même intent que les boutons du
// widget, donc par la même synchronisation avec l'app (delta en attente +
// notification Darwin).

import WidgetKit
import SwiftUI
import AppIntents

// ControlWidget n'existe sur macOS qu'à partir du SDK 26 (Xcode 26, Swift 6.2).
// Avec un Xcode plus ancien, le projet compile sans ce bouton plutôt que pas du tout.
#if compiler(>=6.2)
@available(macOS 26.0, iOS 18.0, *)
struct AddWaterControl: ControlWidget {
    static let kind = "com.adxcool.HydroBar.AddWaterControl"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            let snapshot = AppGroupStore.read()
            let preset = snapshot.widgetPresets.first ?? .water(HydrationSnapshot.defaultPresetsMl[0])
            let unit = AppUnit(rawValue: snapshot.unit) ?? .cl
            ControlWidgetButton(action: AddWaterIntent(preset: preset)) {
                Label("+" + unit.format(ml: preset.ml), systemImage: preset.symbol)
            }
        }
        .displayName("Add Water")
        .description("Log your first HydroBar preset.")
    }
}
#endif

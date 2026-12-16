//
//  HapticsSettingsSection.swift
//  HydroBariOS
//
//  « Vibrations » et « Sentir l'eau » (spec Sensations § 7) : réglages de
//  cet iPhone, jamais synchronisés.
//

import SwiftUI

struct HapticsSettingsSection: View {
    @AppStorage(HapticSettings.enabledKey) private var isEnabled = true
    @AppStorage(HapticSettings.waterKey) private var feelsWater = true

    var body: some View {
        Section {
            Toggle(isOn: $isEnabled) {
                Label { Text("Haptics", comment: "Settings: toggle for custom vibrations on iPhone") }
                    icon: { Image(systemName: "iphone.radiowaves.left.and.right") }
            }
            Toggle(isOn: $feelsWater) {
                Label { Text("Feel the Water", comment: "Settings: toggle to feel the water move in your hand on Today (iPhone)") }
                    icon: { Image(systemName: "water.waves") }
            }
            .disabled(!isEnabled)
        } footer: {
            Text("Vibrations accompany adding a drink, reaching your goal and undoing. Feel the Water lets you feel the water move in your hand on Today.",
                 comment: "Settings: footer of the haptics section (iPhone)")
        }
        .onChange(of: isEnabled) { if !isEnabled { HapticsService.shared.stopContinuous() } }
        .onChange(of: feelsWater) { if !feelsWater { HapticsService.shared.stopWater() } }
    }
}

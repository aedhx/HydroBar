//
//  UsageReasonPicker.swift
//  HydroBar
//
//  « Pourquoi HydroBar » dans les Réglages, sur iPhone et sur Mac : les 5
//  raisons et « Non précisé ». Décide de la phrase de rappel et, pour un avis
//  médical, de ne plus proposer d'objectif plus haut.
//

import SwiftUI

struct UsageReasonPicker: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        Picker(selection: Binding(get: { manager.usageReason }, set: { manager.setUsageReason($0) })) {
            Text(verbatim: UsageReasonText.notSpecified).tag(UsageReason?.none)
            ForEach(UsageReason.allCases, id: \.self) { reason in
                Text(verbatim: reason.label).tag(UsageReason?.some(reason))
            }
        } label: {
            Text(verbatim: UsageReasonText.settingsLabel)
        }
    }
}

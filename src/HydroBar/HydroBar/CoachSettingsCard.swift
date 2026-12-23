//
//  CoachSettingsCard.swift
//  HydroBar
//
//  « Coach » dans la page Hydratation des réglages (spec Coach § A2) :
//  l'interrupteur, ce qu'il fait, et les conseils arrêtés après trois refus.
//  En pause ou en congé : une phrase de plus.
//  Suivi médical : une phrase à la place de l'interrupteur ; coupé depuis un
//  autre appareil : une note neutre.
//

import SwiftUI

struct CoachSettingsCard: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        if manager.isMedicalProfile {
            SettingsCard { Text(verbatim: CoachSettingsText.medicalNote) }
        } else if manager.showsSuggestionsOffNote {
            SettingsCard(footer: Text(verbatim: CoachSettingsText.offHint)) { Text(verbatim: CoachSettingsText.offNote) }
        } else {
            SettingsCard(footer: Text(verbatim: CoachSettingsText.explanation(unit: manager.selectedUnit))) {
                Toggle(isOn: Binding(get: { manager.coachEnabled }, set: { manager.setCoachEnabled($0) })) {
                    Text(verbatim: CoachSettingsText.title)
                }
                if manager.coachEnabled, manager.isCoachPaused() {
                    Text(verbatim: CoachSettingsText.pausedNote)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            let stopped = manager.coachEnabled ? manager.stoppedCoachKinds : []
            if !stopped.isEmpty {
                SettingsCard(title: Text(verbatim: CoachSettingsText.stoppedTitle),
                             footer: Text(verbatim: CoachSettingsText.stoppedNote)) {
                    ForEach(stopped, id: \.self) { kind in
                        LabeledContent {
                            Button { manager.resumeCoach(kind) } label: { Text(verbatim: CoachSettingsText.turnBackOn) }
                                .accessibilityHint(Text(verbatim: CoachText.name(kind)))
                        } label: {
                            Text(verbatim: CoachText.name(kind))
                        }
                    }
                }
            }
        }
    }
}

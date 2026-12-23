//
//  CoachSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Coach (spec Coach § A2) : l'interrupteur, ce qu'il fait, et les
//  conseils arrêtés après trois refus. En pause ou en congé : une phrase de
//  plus. Profil médical : une phrase à la place de l'interrupteur ; coupé
//  depuis un autre appareil : une note neutre.
//

import SwiftUI

struct CoachSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Form {
            if manager.isMedicalProfile {
                Section {
                    Text(verbatim: CoachSettingsText.medicalNote)
                }
            } else if manager.showsSuggestionsOffNote {
                Section {
                    Text(verbatim: CoachSettingsText.offNote)
                } footer: {
                    Text(verbatim: CoachSettingsText.offHint)
                }
            } else {
                toggleSection
                if manager.coachEnabled { stoppedSection }
            }
        }
        .navigationTitle(Text(verbatim: CoachSettingsText.title))
    }

    private var toggleSection: some View {
        Section {
            Toggle(isOn: Binding(get: { manager.coachEnabled }, set: { manager.setCoachEnabled($0) })) {
                Text(verbatim: CoachSettingsText.title)
            }
            if manager.coachEnabled, manager.isCoachPaused() {
                Text(verbatim: CoachSettingsText.pausedNote)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } footer: {
            Text(verbatim: CoachSettingsText.explanation(unit: manager.selectedUnit))
        }
    }

    @ViewBuilder
    private var stoppedSection: some View {
        let stopped = manager.stoppedCoachKinds
        if !stopped.isEmpty {
            Section {
                ForEach(stopped, id: \.self) { kind in
                    // En très grand texte, le bouton passe sous le nom.
                    let layout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: 12))
                    layout {
                        Text(verbatim: CoachText.name(kind))
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button { manager.resumeCoach(kind) } label: {
                            Text(verbatim: CoachSettingsText.turnBackOn)
                                .fixedSize(horizontal: !dynamicTypeSize.isAccessibilitySize, vertical: true)
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.borderless)
                        .accessibilityHint(Text(verbatim: CoachText.name(kind)))
                    }
                }
            } header: {
                Text(verbatim: CoachSettingsText.stoppedTitle)
            } footer: {
                Text(verbatim: CoachSettingsText.stoppedNote)
            }
        }
    }
}

#Preview {
    NavigationStack { CoachSettingsForm(manager: .shared) }
}

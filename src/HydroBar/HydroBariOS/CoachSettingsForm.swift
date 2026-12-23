//
//  CoachSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Coach (spec Coach § A2) : l'interrupteur, ce qu'il fait, et les
//  conseils arrêtés après trois refus. Profil médical : une phrase à la place
//  de l'interrupteur ; coupé depuis un autre appareil : une note neutre.
//

import SwiftUI

struct CoachSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Form {
            if manager.isMedicalProfile {
                Section {
                    Text("The coach stays quiet, because you follow a doctor's advice.",
                         comment: "Coach settings with a medical reason chosen on this device; replaces the toggle")
                }
            } else if manager.showsSuggestionsOffNote {
                Section {
                    Text("The coach is off.", comment: "Coach settings, turned off from another device; never say why")
                } footer: {
                    Text("To turn it back on, choose another answer for “Why HydroBar” in Settings › Hydration.",
                         comment: "Coach settings footer when it was turned off from another device; quotes the “Why HydroBar” picker label")
                }
            } else {
                toggleSection
                if manager.coachEnabled { stoppedSection }
            }
        }
        .navigationTitle(Text("Coach", comment: "Settings section: one gentle tip at a time"))
    }

    private var toggleSection: some View {
        Section {
            Toggle(isOn: Binding(get: { manager.coachEnabled }, set: { manager.setCoachEnabled($0) })) {
                Text("Coach", comment: "Settings section: one gentle tip at a time")
            }
        } footer: {
            Text(verbatim: String(format: String(localized: """
                                                 The coach looks at what you drank over the last 4 weeks, on this device, \
                                                 and gives one tip at a time on Today. \
                                                 Never more than %@, and nothing in the last two hours of your active hours.
                                                 """,
                                                 comment: "Coach settings: what it does, in two sentences; %@ is an amount (30 cl)"),
                                  manager.displayValue(for: Coach.maxAmountMl)))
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
                            Text("Turn Back On", comment: "Coach settings: button next to a stopped tip")
                                .fixedSize(horizontal: !dynamicTypeSize.isAccessibilitySize, vertical: true)
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.borderless)
                        .accessibilityHint(Text(verbatim: CoachText.name(kind)))
                    }
                }
            } header: {
                Text("Stopped Tips", comment: "Coach settings: tips refused three times in a row")
            } footer: {
                Text("After three refusals in a row, a tip stops.", comment: "Coach settings: footer under the stopped tips")
            }
        }
    }
}

#Preview {
    NavigationStack { CoachSettingsForm(manager: .shared) }
}

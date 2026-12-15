//
//  ProgramsSettingsCard.swift
//  HydroBar
//
//  Carte « Programmes » de la page Rappels (Mac, spec Santé § 5) : « Au
//  réveil » et « Avant de dormir », synchronisés avec l'iPhone. « Après le
//  sport » n'existe que sur iPhone.
//

import SwiftUI

struct ProgramsSettingsCard: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        let programs = manager.reminderPrograms
        SettingsCard(title: Text("Programs", comment: "Settings section: reminder programs"),
                     footer: manager.remindersActive ? nil
                         : Text("Programs are reminders: turn on reminders to receive them.",
                                comment: "Programs footer when reminders are off")) {
            Toggle(isOn: Binding(get: { programs.wake }, set: { manager.setWakeProgram($0) })) {
                Text("When you wake up", comment: "Program toggle: reminder at the start of active hours")
                Text("A glass of water at the start of your active hours, unless you've already had a drink. Active hours are set in Reminders.",
                     comment: "Explanation of the wake-up program, with where to change its time")
            }
            Toggle(isOn: Binding(get: { programs.bedtime }, set: { manager.setBedtimeProgram($0) })) {
                Text("Before bed", comment: "Program toggle: reminder before the end of active hours")
                Text("One last glass before your day ends, unless your goal is already reached.",
                     comment: "Explanation of the bedtime program")
            }
            if programs.bedtime {
                LabeledContent {
                    Picker(selection: Binding(get: { programs.bedtimeLeadMinutes },
                                              set: { manager.setBedtimeLead(minutes: $0) })) {
                        ForEach(ReminderPrograms.leadChoices, id: \.self) { minutes in
                            Text(verbatim: ReminderPrograms.leadText(minutes: minutes)).tag(minutes)
                        }
                    } label: {
                        EmptyView()
                    }
                    .labelsHidden()
                    .fixedSize()
                } label: {
                    Text("Time", comment: "Picker label: when the bedtime reminder comes")
                }
            }
        }
    }
}

//
//  ProgramsSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Programmes (spec Santé § 5) : « Au réveil » et « Avant de
//  dormir » (synchronisés avec le Mac), « Après le sport » (iPhone). Tous
//  éteints par défaut.
//

import SwiftUI

struct ProgramsSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    @State private var request: Task<Void, Never>?

    var body: some View {
        let programs = manager.reminderPrograms
        SettingsForm {
            Section {
                Toggle(isOn: Binding(get: { programs.wake }, set: { manager.setWakeProgram($0) })) {
                    Text("When you wake up", comment: "Program toggle: reminder at the start of active hours")
                    Text("A glass of water at the start of your active hours, unless you've already had a drink. Active hours are set in Reminders.",
                         comment: "Explanation of the wake-up program, with where to change its time")
                        .toggleNote()
                }
                Toggle(isOn: Binding(get: { programs.bedtime }, set: { manager.setBedtimeProgram($0) })) {
                    Text("Before bed", comment: "Program toggle: reminder before the end of active hours")
                    Text("One last glass before your day ends, unless your goal is already reached.",
                         comment: "Explanation of the bedtime program")
                        .toggleNote()
                }
                if programs.bedtime {
                    Picker(selection: Binding(get: { programs.bedtimeLeadMinutes },
                                              set: { manager.setBedtimeLead(minutes: $0) })) {
                        ForEach(ReminderPrograms.leadChoices, id: \.self) { minutes in
                            Text(verbatim: ReminderPrograms.leadText(minutes: minutes)).tag(minutes)
                        }
                    } label: {
                        Text("Time", comment: "Picker label: when the bedtime reminder comes")
                    }
                }
            } footer: {
                if let note = ProgramsNote.text(allowed: manager.remindersAllowed, onThisDevice: manager.remindersOnThisDevice) {
                    Text(verbatim: note)
                }
            }

            Section {
                Toggle(isOn: Binding(get: { manager.workoutProgramEnabled }, set: setWorkout)) {
                    Text("After a workout", comment: "Program toggle: reminder after a workout from Health")
                    Text("When a workout from Health ends, a reminder to drink. iOS may deliver it a little later.",
                         comment: "Explanation of the after-workout program")
                        .toggleNote()
                }
                .disabled(!HealthAccess.isAvailable)
                if !HealthAccess.isAvailable {
                    Text("Health isn't available in this version of HydroBar.",
                         comment: "Health settings footer in builds without HealthKit")
                        .settingsNote()
                }
            }
        }
        .navigationTitle(Text("Programs", comment: "Settings section: reminder programs"))
    }

    /// « Après le sport » demande la lecture des entraînements à l'activation.
    /// Éteindre l'interrupteur pendant la demande l'annule : il ne se rallume pas.
    private func setWorkout(_ isOn: Bool) {
        request?.cancel()
        guard isOn else {
            request = nil
            manager.workoutProgramEnabled = false
            WorkoutObserver.shared.updateObservation()
            return
        }
        request = Task {
            let granted = await HealthAccess.requestWorkoutAccess()
            guard !Task.isCancelled else { return }
            manager.workoutProgramEnabled = granted
            WorkoutObserver.shared.updateObservation()
        }
    }
}

#Preview {
    NavigationStack { ProgramsSettingsForm(manager: .shared) }
}

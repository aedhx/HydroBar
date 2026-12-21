//
//  PauseForm.swift
//  HydroBariOS
//
//  Mettre la série en pause : malade, en voyage, repos. De 1 à 90 jours, à
//  partir d'aujourd'hui ou d'hier (pour rattraper un jour manqué). Gratuit,
//  illimité.
//

import SwiftUI

struct PauseForm: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss
    @State private var reason: StreakPause.Reason = .rest
    @State private var start: StreakPauses.Start = .today
    @State private var days = 3
    @State private var failed = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(selection: $reason) {
                        ForEach(StreakPause.Reason.allCases, id: \.self) { reason in
                            Text(verbatim: reason.title).tag(reason)
                        }
                    } label: {
                        Text("Reason", comment: "Streak pause form: reason picker")
                    }
                    Picker(selection: $start) {
                        Text("Today", comment: "Streak pause starts today").tag(StreakPauses.Start.today)
                        Text("Yesterday", comment: "Streak pause starts yesterday").tag(StreakPauses.Start.yesterday)
                    } label: {
                        Text("Starting", comment: "Streak pause form: start day")
                    }
                    Stepper(value: $days, in: 1...StreakPauses.maxDays) {
                        Text("\(days) days", comment: "Streak pause length")
                    }
                } footer: {
                    Text("Your streak waits for you. A regular day during the pause still counts.",
                         comment: "Streak pause form explanation")
                }
                if failed {
                    Text("A pause already covers these days.", comment: "Streak pause overlap error")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(Text("Pause streak", comment: "Streak pause form title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel", comment: "Cancel button")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Pause", comment: "Confirms the streak pause")) {
                        if manager.declarePause(reason: reason, start: start, days: days) {
                            dismiss()
                        } else {
                            failed = true
                        }
                    }
                }
            }
        }
    }
}

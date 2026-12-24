//
//  PauseForm.swift
//  HydroBariOS
//
//  Mettre la série en pause, sans dire pourquoi. De 1 à 90 jours, à
//  partir d'aujourd'hui ou d'hier (pour rattraper un jour manqué). Gratuit,
//  illimité.
//

import SwiftUI

struct PauseForm: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss
    @State private var start: StreakPauses.Start = .today
    @State private var days = 3
    @State private var failed = false

    /// Un mot : la phrase entière ne tenait pas entre les deux boutons.
    private static var title: String {
        String(localized: "pause.title", defaultValue: "Pause", comment: "Title of the streak pause form: one short word, between two buttons")
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        Picker(selection: $start) {
                            Text("Today", comment: "Streak pause starts today").tag(StreakPauses.Start.today)
                            Text("Yesterday", comment: "Streak pause starts yesterday").tag(StreakPauses.Start.yesterday)
                        } label: {
                            Text("Starting", comment: "Streak pause form: start day").feltText(\.ink)
                        }
                        Stepper(value: $days, in: 1...StreakPauses.maxDays) {
                            Text("\(days) days", comment: "Streak pause length").feltText(\.ink)
                        }
                    } footer: {
                        Text("Your streak waits for you. A regular day during the pause still counts.",
                             comment: "Streak pause form explanation")
                            .feltText(\.skyInk2)
                    }
                    if failed {
                        Text("A pause already covers these days.", comment: "Streak pause overlap error")
                            .feltSecondary()
                    }
                }
                .feltRows()
            }
            .feltForm()
            .feltTitle(Text(verbatim: Self.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel", comment: "Cancel button")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Pause", comment: "Confirms the streak pause")) {
                        if manager.declarePause(start: start, days: days) {
                            dismiss()
                        } else {
                            failed = true
                        }
                    }
                }
            }
        }
        .feltSheet()
    }
}

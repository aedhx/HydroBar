//
//  StreakSettingsForm.swift
//  HydroBariOS
//
//  Réglages de la série : l'afficher ou non (rien n'est perdu), les règles,
//  et la pause en cours.
//

import SwiftUI

struct StreakSettingsForm: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        SettingsForm {
            Section {
                Toggle(isOn: Binding(get: { manager.showStreak }, set: setShowStreak)) {
                    Text("Show streak and milestones", comment: "Settings toggle for the streak")
                }
            } footer: {
                Text("Hidden, nothing is lost: HydroBar keeps counting quietly.",
                     comment: "Footer of the show-streak toggle")
            }
            Section {
                Text("A day counts once you reach half of your goal.", comment: "Streak rule 1")
                Text("If you miss one, a grace day covers it. You keep up to 2 and earn one back every 7 regular days.",
                     comment: "Streak rule 2")
                Text("Nothing is ever celebrated beyond your goal.", comment: "Streak rule 3")
            } header: {
                Text("How it works", comment: "Streak settings section header")
            }
            if let pause = manager.streakStatus.activePause {
                Section {
                    Text(verbatim: StreakText.pausedUntil(pause))
                    Button(String(localized: "Resume now", comment: "Ends the streak pause today")) {
                        manager.resumeStreak()
                    }
                }
            }
        }
        .navigationTitle(Text("Streak", comment: "Streak title: section, sheet or KPI label"))
    }

    /// Sans quoi l'interrupteur resterait sans effet sur Aujourd'hui, bloc
    /// masqué. Une série rallumée par iCloud ne passe pas ici.
    private func setShowStreak(_ isOn: Bool) {
        manager.setShowStreak(isOn)
        if isOn { TodayLayout.reveal(.streak, in: .standard) }
    }
}

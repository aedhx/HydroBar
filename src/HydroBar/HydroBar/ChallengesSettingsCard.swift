//
//  ChallengesSettingsCard.swift
//  HydroBar
//
//  Carte « Défis » de la page Hydratation (Mac, spec Santé § 6.2–6.3) : les
//  six défis, « Commencer » (un seul à la fois), « Réussi 2 fois », et la
//  suggestion dans le popover. Le défi est synchronisé avec l'iPhone.
//

import SwiftUI

struct ChallengesSettingsCard: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        let running = manager.isChallengeRunning()
        let current = manager.activeChallenge?.id
        SettingsCard(title: Text("Challenges", comment: "Settings section: calm challenges"),
                     footer: running
                         ? Text("Give up the current challenge to choose another.",
                                comment: "Challenges footer while a challenge runs")
                         : Text("One challenge at a time, for a week: 5 days out of 7 and it's done.",
                                comment: "Challenges footer")) {
            ForEach(ChallengeID.allCases) { id in
                LabeledContent {
                    if running && current == id {
                        Group {
                            if manager.isChallengeScheduled() {
                                Text(verbatim: ChallengeText.startsTomorrow)
                            } else {
                                Text("In progress", comment: "Challenge day state, or the challenge being followed")
                            }
                        }
                        .foregroundStyle(.secondary)
                    } else {
                        Button { manager.startChallenge(id) } label: {
                            Text("Start", comment: "Button: start a challenge today")
                        }
                        .disabled(running)
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: ChallengeText.name(id))
                        Text(verbatim: [ChallengeText.rule(id), ChallengeText.successCount(manager.challengeSuccessCount(id))]
                            .compactMap { $0 }.joined(separator: " · "))
                            .font(Theme.Font.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            Toggle(isOn: Binding(get: { manager.showsChallengeSuggestion },
                                 set: { manager.showsChallengeSuggestion = $0 })) {
                Text("Show a Challenge Suggestion on Today", comment: "Toggle: show a challenge suggestion card")
            }
        }
    }
}

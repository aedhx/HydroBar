//
//  ChallengesSettingsCard.swift
//  HydroBar
//
//  Carte « Défis » de la page Hydratation (Mac, spec Santé § 6.2–6.3, spec
//  Défis « sans X » § 4) : les dix défis en deux groupes (votre rythme, ce que
//  vous buvez), « Commencer » (un seul à la fois), « Réussi 2 fois », l'indice
//  de « Sans alcool », et la suggestion dans le popover. Le défi est
//  synchronisé avec l'iPhone.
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
            groupTitle(ChallengeText.rhythmGroup)
            ForEach(ChallengeID.rhythm) { id in row(id, running: running, current: current) }
            groupTitle(ChallengeText.drinksGroup)
            ForEach(ChallengeID.drinks) { id in row(id, running: running, current: current) }
            Toggle(isOn: Binding(get: { manager.showsChallengeSuggestion },
                                 set: { manager.showsChallengeSuggestion = $0 })) {
                Text("Show a Challenge Suggestion on Today", comment: "Toggle: show a challenge suggestion card")
            }
        }
    }

    /// Titre d'un groupe : une ligne de la carte, sans contrôle.
    private func groupTitle(_ title: String) -> some View {
        Text(verbatim: title)
            .font(Theme.Font.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
    }

    private func row(_ id: ChallengeID, running: Bool, current: ChallengeID?) -> some View {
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
                if Challenge.needsDrinkTagHint(id, customDrinks: manager.customDrinks) {
                    Text(verbatim: ChallengeText.alcoholTagHint)
                        .font(Theme.Font.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

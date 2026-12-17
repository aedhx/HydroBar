//
//  ChallengesSettingsCard.swift
//  HydroBar
//
//  Carte « Défis » de la page Hydratation (Mac, spec Santé § 6.2–6.3, spec
//  Défis « sans X » § 4) : les dix défis en deux groupes (votre rythme, ce que
//  vous buvez), « Commencer » (un seul à la fois), « Réussi 2 fois », l'indice
//  de « Sans alcool », et la suggestion dans le popover. Le défi en cours
//  s'abandonne ici aussi ; « Commencer » sur un autre le remplace après
//  confirmation. Le défi est synchronisé avec l'iPhone.
//

import SwiftUI

struct ChallengesSettingsCard: View {
    @ObservedObject var manager: HydrationManager
    @State private var confirmsGiveUp = false
    @State private var pendingSwitch: ChallengeID?

    var body: some View {
        let running = manager.isChallengeRunning()
        let current = manager.activeChallenge?.id
        SettingsCard(title: Text("Challenges", comment: "Settings section: calm challenges"),
                     footer: Text("One challenge at a time, for a week: 5 days out of 7 and it's done.",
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
        // Comme la carte du popover : jamais « Abandonner » seul, toujours « Annuler ».
        .confirmationDialog(Text("Give up this challenge?", comment: "Confirmation title before giving up a challenge"),
                            isPresented: $confirmsGiveUp) {
            Button(role: .destructive) { manager.abandonChallenge() } label: {
                Text("Give Up", comment: "Button: give up the current challenge")
            }
            Button(role: .cancel) {} label: { Text("Cancel", comment: "Cancel button") }
        } message: {
            Text("Nothing from this try is kept.", comment: "Confirmation message before giving up a challenge")
        }
        .confirmationDialog(Text(verbatim: switchTitle(current: current)),
                            isPresented: Binding(get: { pendingSwitch != nil }, set: { if !$0 { pendingSwitch = nil } }),
                            presenting: pendingSwitch) { next in
            Button { manager.switchChallenge(to: next) } label: {
                Text("Switch Challenge", comment: "Button: give up the running challenge and start the chosen one")
            }
            Button(role: .cancel) {} label: { Text("Cancel", comment: "Cancel button") }
        } message: { _ in
            Text("Nothing from this try is kept.", comment: "Confirmation message before giving up a challenge")
        }
    }

    private func switchTitle(current: ChallengeID?) -> String {
        guard let current, let next = pendingSwitch else { return "" }
        return ChallengeText.switchTitle(from: current, to: next)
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
                HStack(spacing: 8) {
                    Group {
                        if manager.isChallengeScheduled() {
                            Text(verbatim: ChallengeText.startsTomorrow)
                        } else {
                            Text("In progress", comment: "Challenge day state, or the challenge being followed")
                        }
                    }
                    .foregroundStyle(.secondary)
                    Button(role: .destructive) { confirmsGiveUp = true } label: {
                        Text("Give Up", comment: "Button: give up the current challenge")
                            .foregroundStyle(.red)
                    }
                }
            } else {
                Button {
                    if running { pendingSwitch = id } else { manager.startChallenge(id) }
                } label: {
                    Text("Start", comment: "Button: start a challenge today")
                }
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

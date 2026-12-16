//
//  ChallengesSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Défis (spec Santé § 6.2–6.3, spec Défis « sans X » § 4) : les
//  dix défis en deux groupes (votre rythme, ce que vous buvez), leur règle et
//  « Réussi 2 fois » ; un seul défi à la fois. Sous « Sans alcool », un indice
//  tant qu'aucune boisson n'est marquée « Alcool ». Et la suggestion sur
//  Aujourd'hui, éteinte par défaut.
//

import SwiftUI

struct ChallengesSettingsForm: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        let running = manager.isChallengeRunning()
        let current = manager.activeChallenge?.id
        Form {
            Section {
                ForEach(ChallengeID.rhythm) { id in
                    row(id, running: running, isCurrent: running && current == id)
                }
            } header: {
                Text(verbatim: ChallengeText.rhythmGroup)
            }
            Section {
                ForEach(ChallengeID.drinks) { id in
                    row(id, running: running, isCurrent: running && current == id)
                }
            } header: {
                Text(verbatim: ChallengeText.drinksGroup)
            } footer: {
                if running {
                    Text("Give up the current challenge to choose another.",
                         comment: "Challenges footer while a challenge runs")
                } else {
                    Text("One challenge at a time, for a week: 5 days out of 7 and it's done.",
                         comment: "Challenges footer")
                }
            }
            Section {
                Toggle(isOn: Binding(get: { manager.showsChallengeSuggestion },
                                     set: { manager.showsChallengeSuggestion = $0 })) {
                    Text("Show a Challenge Suggestion on Today", comment: "Toggle: show a challenge suggestion card")
                }
            }
        }
        .navigationTitle(Text("Challenges", comment: "Settings section: calm challenges"))
    }

    private func row(_ id: ChallengeID, running: Bool, isCurrent: Bool) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: ChallengeText.name(id))
                    .layoutPriority(1)
                Text(verbatim: ChallengeText.rule(id))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if Challenge.needsDrinkTagHint(id, customDrinks: manager.customDrinks) {
                    Text(verbatim: ChallengeText.alcoholTagHint)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if let count = ChallengeText.successCount(manager.challengeSuccessCount(id)) {
                    Text(verbatim: count)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            if isCurrent {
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
                        .font(.subheadline)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .controlSize(.small)
                .fixedSize()
                .disabled(running)
            }
        }
    }
}

#Preview {
    NavigationStack { ChallengesSettingsForm(manager: .shared) }
}

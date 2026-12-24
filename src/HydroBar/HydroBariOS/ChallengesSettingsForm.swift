//
//  ChallengesSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Défis (spec Santé § 6.2–6.3, spec Défis « sans X » § 4) : les
//  dix défis en deux groupes (votre rythme, ce que vous buvez), leur règle et
//  « Réussi 2 fois » ; un seul défi à la fois. Sous « Sans alcool », un indice
//  tant qu'aucune boisson n'est marquée « Alcool ». Le défi en cours
//  s'abandonne ici aussi ; « Commencer » sur un autre le remplace après
//  confirmation. Et la suggestion sur Aujourd'hui, éteinte par défaut.
//

import SwiftUI

struct ChallengesSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    @State private var confirmsGiveUp = false
    @State private var pendingSwitch: ChallengeID?

    var body: some View {
        let running = manager.isChallengeRunning()
        let current = manager.activeChallenge?.id
        Form {
            Group {
                Section {
                    ForEach(ChallengeID.rhythm) { id in
                        row(id, running: running, isCurrent: running && current == id)
                    }
                } header: {
                    Text(verbatim: ChallengeText.rhythmGroup).feltText(\.skyInk2)
                }
                Section {
                    ForEach(ChallengeID.drinks) { id in
                        row(id, running: running, isCurrent: running && current == id)
                    }
                } header: {
                    Text(verbatim: ChallengeText.drinksGroup).feltText(\.skyInk2)
                } footer: {
                    Text("One challenge at a time, for a week: 5 days out of 7 and it's done.",
                         comment: "Challenges footer")
                        .feltText(\.skyInk2)
                }
                Section {
                    Toggle(isOn: Binding(get: { manager.showsChallengeSuggestion },
                                         set: { manager.showsChallengeSuggestion = $0 })) {
                        Text("Show a Challenge Suggestion on Today", comment: "Toggle: show a challenge suggestion card")
                            .feltText(\.ink)
                    }
                }
            }
            .feltRows()
        }
        .feltForm()
        .navigationTitle(Text("Challenges", comment: "Settings section: calm challenges"))
        // Des alertes, comme le détail du défi : les deux boutons toujours visibles.
        .alert(Text("Give up this challenge?", comment: "Confirmation title before giving up a challenge"),
               isPresented: $confirmsGiveUp) {
            Button(role: .cancel) {} label: { Text("Cancel", comment: "Cancel button") }
            Button(role: .destructive) { manager.abandonChallenge() } label: {
                Text("Give Up", comment: "Button: give up the current challenge")
            }
        } message: {
            Text("Nothing from this try is kept.", comment: "Confirmation message before giving up a challenge")
        }
        .alert(Text(verbatim: switchTitle(current: current)),
               isPresented: Binding(get: { pendingSwitch != nil }, set: { if !$0 { pendingSwitch = nil } }),
               presenting: pendingSwitch) { next in
            Button(role: .cancel) {} label: { Text("Cancel", comment: "Cancel button") }
            Button { manager.switchChallenge(to: next) } label: {
                Text("Switch Challenge", comment: "Button: give up the running challenge and start the chosen one")
            }
        } message: { _ in
            Text("Nothing from this try is kept.", comment: "Confirmation message before giving up a challenge")
        }
    }

    private func switchTitle(current: ChallengeID?) -> String {
        guard let current, let next = pendingSwitch else { return "" }
        return ChallengeText.switchTitle(from: current, to: next)
    }

    private func row(_ id: ChallengeID, running: Bool, isCurrent: Bool) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: ChallengeText.name(id))
                    .feltText(\.ink)
                    .layoutPriority(1)
                Text(verbatim: ChallengeText.rule(id))
                    .font(.footnote)
                    .feltSecondary()
                if Challenge.needsDrinkTagHint(id, customDrinks: manager.customDrinks) {
                    Text(verbatim: ChallengeText.alcoholTagHint)
                        .font(.footnote)
                        .feltSecondary()
                }
                if let count = ChallengeText.successCount(manager.challengeSuccessCount(id)) {
                    Text(verbatim: count)
                        .font(.footnote)
                        .feltSecondary()
                }
            }
            Spacer(minLength: 8)
            if isCurrent {
                VStack(alignment: .trailing, spacing: 6) {
                    Group {
                        if manager.isChallengeScheduled() {
                            Text(verbatim: ChallengeText.startsTomorrow)
                        } else {
                            Text("In progress", comment: "Challenge day state, or the challenge being followed")
                        }
                    }
                    .font(.footnote)
                    .feltText(\.ink2)
                    .foregroundStyle(.secondary)
                    Button(role: .destructive) { confirmsGiveUp = true } label: {
                        Text("Give Up", comment: "Button: give up the current challenge")
                            .font(.subheadline)
                    }
                    .rowButton(\.danger)
                    // Rouge comme toute action destructive : la ligne prend sinon la teinte de l'app.
                    .tint(.red)
                    .fixedSize()
                }
            } else {
                Button {
                    if running { pendingSwitch = id } else { manager.startChallenge(id) }
                } label: {
                    Text("Start", comment: "Button: start a challenge today")
                        .font(.subheadline)
                }
                .rowButton()
                .fixedSize()
            }
        }
    }
}

#Preview {
    NavigationStack { ChallengesSettingsForm(manager: .shared) }
}

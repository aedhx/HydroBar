//
//  ChallengeCardMac.swift
//  HydroBar
//
//  Sous l'anneau du popover, la carte compacte du défi (spec Santé § 6.3).
//  Un clic déplie le détail dans le popover : la règle, puis « Abandonner »
//  ou, après la semaine, « Recommencer », « En choisir un autre » et
//  « Fermer ». Sans défi, la suggestion (si demandée) est un menu.
//
//  Le manager publie 20 fois par seconde pendant l'ajout maintenu : la carte
//  ne l'observe pas (`.equatable()` sur le manager seul), garde sa
//  progression en état et la relit une fois le manager calmé.
//

import SwiftUI
import Combine

struct ChallengeCardMac: View, Equatable {
    let manager: HydrationManager
    @State private var progress: ChallengeProgress?
    @State private var showsSuggestion = false
    @State private var isExpanded = false
    @State private var confirmsGiveUp = false

    nonisolated static func == (lhs: ChallengeCardMac, rhs: ChallengeCardMac) -> Bool {
        lhs.manager === rhs.manager
    }

    var body: some View {
        content
            .onAppear { refresh() }
            // Une fois le manager calmé (jamais pendant l'ajout maintenu).
            .onReceive(manager.objectWillChange.debounce(for: .milliseconds(400), scheduler: DispatchQueue.main)) { _ in
                refresh()
            }
    }

    private func refresh() {
        let latest = manager.cardChallengeProgress()
        if latest != progress { progress = latest }
        let suggestion = manager.showsChallengeSuggestion
        if suggestion != showsSuggestion { showsSuggestion = suggestion }
    }

    @ViewBuilder
    private var content: some View {
        if let progress {
            VStack(alignment: .leading, spacing: 10) {
                Button { isExpanded.toggle() } label: { header(progress) }
                    .popoverPlainButton()
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: ChallengeText.accessibility(progress)))
                    .accessibilityAddTraits(.isButton)
                if isExpanded { detail(progress) }
            }
            .padding(12)
            .modifier(GlassSurface(cornerRadius: 12))
            .padding(.horizontal, 20)
            .confirmationDialog(Text("Give up this challenge?", comment: "Confirmation title before giving up a challenge"),
                                isPresented: $confirmsGiveUp) {
                Button(role: .destructive) { manager.abandonChallenge() } label: {
                    Text("Give Up", comment: "Button: give up the current challenge")
                }
                // Explicite, comme sur l'iPhone : jamais « Abandonner » seul.
                Button(role: .cancel) {} label: {
                    Text("Cancel", comment: "Cancel button")
                }
            } message: {
                Text("Nothing from this try is kept.", comment: "Confirmation message before giving up a challenge")
            }
        } else if showsSuggestion {
            chooser { Label { Text("Choose a Challenge", comment: "Button: pick a calm challenge") } icon: { Image(systemName: "flag") } }
                .menuStyle(.borderlessButton)
                .fixedSize()
        }
    }

    private func header(_ progress: ChallengeProgress) -> some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: ChallengeText.name(progress.id))
                    .font(Theme.Font.bodyMedium)
                ChallengeDots(days: progress.days, size: 9)
            }
            Spacer(minLength: 6)
            Text(verbatim: ChallengeText.status(progress))
                .font(Theme.Font.caption)
                .foregroundStyle(Theme.note)
                .multilineTextAlignment(.trailing)
            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                .font(Theme.Font.caption)
                .foregroundStyle(Theme.note)
        }
        .contentShape(Rectangle())
    }

    private func detail(_ progress: ChallengeProgress) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: ChallengeText.rule(progress.id))
                .font(Theme.Font.caption)
                .foregroundStyle(Theme.note)
                .fixedSize(horizontal: false, vertical: true)
            if let margin = ChallengeText.margin(progress) {
                Text(verbatim: margin)
                    .font(Theme.Font.caption)
                    .foregroundStyle(Theme.note)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                if progress.phase == .summary {
                    Button { manager.startChallenge(progress.id) } label: {
                        Text("Do It Again", comment: "Button: restart the same challenge")
                    }
                    .popoverButton()
                    chooser { Text("Choose Another", comment: "Button: pick another challenge") }
                        .fixedSize()
                    Button { manager.closeChallengeSummary() } label: {
                        Text("Close", comment: "Button: close the challenge summary")
                    }
                    .popoverButton()
                } else {
                    Button { confirmsGiveUp = true } label: {
                        Text("Give Up", comment: "Button: give up the current challenge")
                    }
                    .popoverButton()
                }
            }
            .controlSize(.small)
        }
    }

    /// Les dix défis en menu, en deux sections : en choisir un le commence
    /// aujourd'hui (ou demain, `Challenge.startDay`).
    private func chooser<ChooserLabel: View>(@ViewBuilder label: () -> ChooserLabel) -> some View {
        Menu {
            Section {
                ForEach(ChallengeID.rhythm) { id in
                    Button { manager.startChallenge(id) } label: { Text(verbatim: ChallengeText.name(id)) }
                }
            } header: {
                Text(verbatim: ChallengeText.rhythmGroup)
            }
            Section {
                ForEach(ChallengeID.drinks) { id in
                    Button { manager.startChallenge(id) } label: { Text(verbatim: ChallengeText.name(id)) }
                }
            } header: {
                Text(verbatim: ChallengeText.drinksGroup)
            }
        } label: {
            label()
        }
    }
}

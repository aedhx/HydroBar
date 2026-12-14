//
//  ChallengeCard.swift
//  HydroBariOS
//
//  Sur Aujourd'hui, la carte discrète du défi en cours (spec Santé § 6.3) :
//  son nom, 7 pastilles et le jour en cours, ou le bilan. Toucher ouvre le
//  détail. Sans défi, rien, sauf si la suggestion est demandée dans
//  Réglages › Défis. Dernière de la vitre : juste au-dessus des touches.
//
//  Le manager publie 20 fois par seconde pendant l'ajout maintenu : la carte
//  ne l'observe pas (`.equatable()` sur le manager seul). Elle garde sa
//  progression en état et la relit une fois le manager calmé, au retour au
//  premier plan et à l'apparition.
//

import SwiftUI
import Combine

struct ChallengeCard: View, Equatable {
    let manager: HydrationManager
    @State private var progress: ChallengeProgress?
    @State private var showsSuggestion = false
    @State private var showsDetail = false
    @State private var showsChooser = false
    @Environment(\.scenePhase) private var scenePhase

    nonisolated static func == (lhs: ChallengeCard, rhs: ChallengeCard) -> Bool {
        lhs.manager === rhs.manager
    }

    var body: some View {
        Group {
            if let progress {
                Button { showsDetail = true } label: { card(progress) }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: ChallengeText.accessibility(progress)))
                    .accessibilityAddTraits(.isButton)
            } else if showsSuggestion {
                Button { showsChooser = true } label: { suggestion }
                    .buttonStyle(.plain)
            }
        }
        .task { refresh() }
        .onChange(of: scenePhase) { _, phase in if phase == .active { refresh() } }
        // Une fois le manager calmé (jamais pendant l'ajout maintenu).
        .onReceive(manager.objectWillChange.debounce(for: .milliseconds(400), scheduler: DispatchQueue.main)) { _ in
            refresh()
        }
        .sheet(isPresented: $showsDetail) { ChallengeDetailSheet(manager: manager) }
        .sheet(isPresented: $showsChooser) {
            NavigationStack {
                ChallengesSettingsForm(manager: manager)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button { showsChooser = false } label: { Text("Done", comment: "Button to close a sheet") }
                        }
                    }
            }
        }
    }

    private func refresh() {
        let latest = manager.cardChallengeProgress()
        if latest != progress { progress = latest }
        let suggestion = manager.showsChallengeSuggestion
        if suggestion != showsSuggestion { showsSuggestion = suggestion }
    }

    private func card(_ progress: ChallengeProgress) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(verbatim: ChallengeText.name(progress.id))
                    .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(BrandFonts.text(13, weight: .semibold, relativeTo: .footnote))
                    .foregroundStyle(Brand.labelOnDark2)
            }
            ChallengeDots(days: progress.days)
            Text(verbatim: ChallengeText.status(progress))
                .font(BrandFonts.text(13, weight: .medium, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
        }
        .modifier(ChallengeCardSurface())
    }

    private var suggestion: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label { Text("Choose a Challenge", comment: "Button: pick a calm challenge") }
                icon: { Image(systemName: "flag.fill") }
                .font(BrandFonts.text(15, weight: .semibold, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark)
            Text("A calm one-week challenge, whenever you like.", comment: "Challenge suggestion card on Today")
                .font(BrandFonts.text(13, weight: .medium, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
        }
        .modifier(ChallengeCardSurface())
    }
}

/// La vitre intérieure, comme la gourde.
private struct ChallengeCardSurface: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Brand.inset))
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

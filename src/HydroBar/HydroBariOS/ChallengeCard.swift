//
//  ChallengeCard.swift
//  HydroBariOS
//
//  Sur Aujourd'hui, la pastille compacte du défi (spec Santé § 6.3, revue
//  en recette) : juste sous la légende de l'anneau, toujours visible sans
//  défiler. Un petit anneau de progression (jours validés sur 7), le nom,
//  « Jour 3 sur 7 » (ou « Commence demain », ou le bilan), un chevron ;
//  toucher ouvre le détail. Sans défi, rien, sauf si la suggestion est
//  demandée dans Réglages › Défis : une pastille « Choisir un défi ».
//
//  Le manager publie 20 fois par seconde pendant l'ajout maintenu : la
//  pastille ne l'observe pas (`.equatable()` sur le manager seul). Elle garde
//  sa progression en état et la relit une fois le manager calmé, au retour
//  au premier plan et à l'apparition.
//

import SwiftUI
import Combine

struct ChallengeCard: View, Equatable {
    let manager: HydrationManager
    @State private var progress: ChallengeProgress?
    @State private var showsSuggestion = false
    @State private var showsDetail = ChallengeCard.opensDetailAtLaunch
    @State private var showsChooser = false
    @Environment(\.scenePhase) private var scenePhase
    @ScaledMetric(relativeTo: .footnote) private var ringSize: CGFloat = 18
    @ScaledMetric(relativeTo: .footnote) private var chevronSize: CGFloat = 12

    /// Debug : `-HBChallengeDetail on` ouvre le détail du défi au lancement
    /// (captures). Toujours faux en Release.
    private static var opensDetailAtLaunch: Bool {
        #if DEBUG
        ["on", "large"].contains(UserDefaults.standard.string(forKey: "HBChallengeDetail"))
        #else
        false
        #endif
    }

    nonisolated static func == (lhs: ChallengeCard, rhs: ChallengeCard) -> Bool {
        lhs.manager === rhs.manager
    }

    var body: some View {
        Group {
            if let progress {
                Button { showsDetail = true } label: { pill(progress) }
                    .buttonStyle(PressableStyle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: ChallengeText.accessibility(progress)))
                    .accessibilityAddTraits(.isButton)
            } else if showsSuggestion {
                Button { showsChooser = true } label: { suggestion }
                    .buttonStyle(PressableStyle())
                    .accessibilityHint(Text("A calm one-week challenge, whenever you like.",
                                            comment: "Challenge suggestion card on Today"))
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

    /// Nom et état côte à côte ; l'un sous l'autre si la ligne ne tient pas
    /// (nom long, bilan, Dynamic Type).
    private func pill(_ progress: ChallengeProgress) -> some View {
        let name = Text(verbatim: ChallengeText.name(progress.id))
            .font(BrandFonts.text(14, weight: .semibold, relativeTo: .footnote))
            .foregroundStyle(Brand.labelOnDark)
        let status = Text(verbatim: ChallengeText.status(progress))
            .font(BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
            .foregroundStyle(Brand.labelOnDark2)
            .monospacedDigit()
        return PillSurface(chevronSize: chevronSize) {
            ProgressRing(progress: progress)
                .frame(width: ringSize, height: ringSize)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) {
                    name.lineLimit(1)
                    Text(verbatim: "·").foregroundStyle(Brand.labelOnDark2)
                    status.lineLimit(1)
                }
                VStack(alignment: .leading, spacing: 1) {
                    name
                    status
                }
                .multilineTextAlignment(.leading)
            }
        }
    }

    private var suggestion: some View {
        PillSurface(chevronSize: chevronSize) {
            Image(systemName: "flag.fill")
                .font(BrandFonts.text(14, weight: .semibold, relativeTo: .footnote))
                .foregroundStyle(Brand.waterLight)
            Text("Choose a Challenge", comment: "Button: pick a calm challenge")
                .font(BrandFonts.text(14, weight: .semibold, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark)
        }
    }
}

/// La capsule en verre, comme la pastille du type de jour, avec son chevron.
private struct PillSurface<Content: View>: View {
    let chevronSize: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 8) {
            content
            Image(systemName: "chevron.right")
                .font(.system(size: chevronSize, weight: .semibold))
                .foregroundStyle(Brand.labelOnDark2)
                .accessibilityHidden(true)
        }
        .padding(.leading, 12)
        .padding(.trailing, 14)
        .padding(.vertical, 6)
        .frame(minHeight: 44)
        .cardSurface(.pill)
        .contentShape(Capsule())
    }
}

/// Jours validés sur 7, en petit anneau. Vide avant le départ ; vert au
/// bilan d'une semaine réussie. Jamais de rouge.
private struct ProgressRing: View {
    let progress: ChallengeProgress

    var body: some View {
        let fraction = Double(progress.validated) / Double(Challenge.length)
        let accent = progress.isFinished && progress.succeeded ? Brand.goal : Brand.waterLight
        ZStack {
            Circle().stroke(Brand.labelOnDark2.opacity(0.3), lineWidth: 3)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(accent, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(1.5)
        .accessibilityHidden(true)
    }
}

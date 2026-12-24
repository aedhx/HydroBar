//
//  ChallengeDetailSheet.swift
//  HydroBariOS
//
//  Le détail du défi (spec Santé § 6.2–6.3) : sa règle, ses 7 jours,
//  « Abandonner » avec une confirmation légère ; après la semaine, le bilan
//  avec « Recommencer », « En choisir un autre » et « Fermer ».
//

import SwiftUI

struct ChallengeDetailSheet: View {
    @ObservedObject var manager: HydrationManager
    @Environment(\.dismiss) private var dismiss
    @State private var confirmsGiveUp = false
    @State private var showsChooser = false
    /// Debug `-HBChallengeDetail large` : la feuille s'ouvre en grand (captures).
    @State private var detent: PresentationDetent = ChallengeDetailSheet.launchDetent

    var body: some View {
        NavigationStack {
            Group {
                if let progress = manager.cardChallengeProgress() {
                    form(progress)
                } else {
                    Color.clear
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Text("Done", comment: "Button to close a sheet") }
                }
            }
            .navigationDestination(isPresented: $showsChooser) { ChallengesSettingsForm(manager: manager) }
        }
        .feltSheet()
        .presentationDetents([.medium, .large], selection: $detent)
        .onChange(of: hasNothingToShow, initial: true) { if hasNothingToShow { dismiss() } }
    }

    /// Le défi n'est plus là (abandonné sur le Mac) : la feuille se ferme au
    /// lieu de rester vide. Pas sous le choix des défis, où l'on peut justement
    /// abandonner pour en prendre un autre.
    private var hasNothingToShow: Bool {
        !showsChooser && manager.cardChallengeProgress() == nil
    }

    private static var launchDetent: PresentationDetent {
        #if DEBUG
        UserDefaults.standard.string(forKey: "HBChallengeDetail") == "large" ? .large : .medium
        #else
        .medium
        #endif
    }

    private func form(_ progress: ChallengeProgress) -> some View {
        Form {
            Group {
                Section {
                    Text(verbatim: ChallengeText.rule(progress.id)).feltText(\.ink)
                    ChallengeDots(days: progress.days, size: 16)
                        .padding(.vertical, 4)
                    Text(verbatim: ChallengeText.status(progress))
                        .feltSecondary()
                    if let margin = ChallengeText.margin(progress) {
                        Text(verbatim: margin)
                            .feltSecondary()
                    }
                }
                Section {
                    ForEach(Array(progress.days.enumerated()), id: \.offset) { index, state in
                        LabeledContent {
                            Text(verbatim: ChallengeText.dayState(state)).feltText(\.ink2)
                        } label: {
                            Text(dayDate(index, from: progress.start), format: .dateTime.weekday(.wide).day().month()).feltText(\.ink)
                        }
                    }
                }
                Section {
                    if progress.phase == .summary {
                        Button { manager.startChallenge(progress.id) } label: {
                            Text("Do It Again", comment: "Button: restart the same challenge")
                        }
                        Button { showsChooser = true } label: {
                            Text("Choose Another", comment: "Button: pick another challenge")
                        }
                        Button {
                            manager.closeChallengeSummary()
                            dismiss()
                        } label: {
                            Text("Close", comment: "Button: close the challenge summary")
                        }
                    } else {
                        Button(role: .destructive) { confirmsGiveUp = true } label: {
                            Text("Give Up", comment: "Button: give up the current challenge").feltText(\.danger)
                        }
                    }
                }
            }
            .feltRows()
        }
        .feltForm()
        .navigationTitle(Text(verbatim: ChallengeText.name(progress.id)))
        // Une alerte et non une feuille d'actions : rattachée au bouton, la
        // feuille d'actions d'iOS masque son bouton Annuler (recette : seul
        // « Abandonner » s'affichait). L'alerte montre toujours les deux.
        .alert(Text("Give up this challenge?", comment: "Confirmation title before giving up a challenge"),
               isPresented: $confirmsGiveUp) {
            Button(role: .cancel) {} label: {
                Text("Cancel", comment: "Cancel button")
            }
            Button(role: .destructive) {
                manager.abandonChallenge()
                dismiss()
            } label: {
                Text("Give Up", comment: "Button: give up the current challenge")
            }
        } message: {
            Text("Nothing from this try is kept.", comment: "Confirmation message before giving up a challenge")
        }
    }

    private func dayDate(_ index: Int, from start: Date) -> Date {
        Calendar.current.date(byAdding: .day, value: index, to: start) ?? start
    }
}

//
//  StreakLine.swift
//  HydroBar
//
//  La série dans le popover de la barre des menus : une ligne discrète, un
//  bandeau quand un jalon est atteint, et la note de sécurité. Personne ne
//  gamifie sur Mac ; ici, on informe sans interrompre.
//

import SwiftUI

struct StreakLine: View {
    @ObservedObject var manager: HydrationManager
    let openStatistics: () -> Void

    var body: some View {
        if manager.showStreak {
            Button(action: openStatistics) {
                HStack(spacing: 5) {
                    Image(systemName: manager.streakStatus.today == .regular ? "drop.fill" : "drop")
                        .foregroundStyle(Theme.mark)
                    Text(verbatim: StreakText.summary(manager.streakStatus))
                        .monospacedDigit()
                }
                .font(Theme.Font.captionMedium)
                .foregroundStyle(Theme.note)
            }
            .popoverPlainButton()
            .accessibilityLabel(Text(verbatim: StreakText.accessibility(manager.streakStatus)))
        }
    }
}

struct MilestoneBanner: View {
    @ObservedObject var milestones: MilestoneTracker

    var body: some View {
        if let milestone = milestones.pending {
            HStack(spacing: 10) {
                MilestoneBadge(milestone: milestone, earned: true, size: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: milestone.title).font(Theme.Font.captionMedium)
                    Text(verbatim: milestone.subtitle)
                        .font(Theme.Font.captionMedium)
                        .foregroundStyle(Theme.note)
                }
                Spacer(minLength: 0)
                Button { milestones.markCelebrated(milestone) } label: {
                    Image(systemName: "xmark")
                }
                .popoverPlainButton()
                .foregroundStyle(Theme.note)
                .accessibilityLabel(Text("Close", comment: "Close button for a celebration or a note"))
            }
            .padding(10)
            .background {
                PieceFill(RoundedRectangle(cornerRadius: Theme.Radius.card), Theme.water.opacity(0.08),
                          felt: FeltFill(.rounded(FeltPopover.plate), \.plate))
            }
        }
    }
}

struct SafetyLine: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        if let note = manager.safetyNote {
            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "info.circle").foregroundStyle(Theme.mark)
                Text(verbatim: note.message)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button { manager.dismissSafetyNote() } label: { Image(systemName: "xmark") }
                    .popoverPlainButton()
                    .accessibilityLabel(Text("Close", comment: "Close button for a celebration or a note"))
            }
            .font(Theme.Font.captionMedium)
            .foregroundStyle(Theme.note)
        }
    }
}

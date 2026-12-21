//
//  ChallengeDayHaptic.swift
//  HydroBariOS
//
//  La double tape du jour de défi réussi, jouée au passage pendant que
//  l'écran est visible, après le versement, et jamais sur le médaillon de
//  jalon (`ChallengeHapticQueue`, spec Accueil « Et aussi » § 7 c). Sorti de
//  TodayView pour la limite de longueur du lint.
//

import SwiftUI

struct ChallengeDayHaptic: ViewModifier {
    @ObservedObject var manager: HydrationManager
    @ObservedObject var milestones: MilestoneTracker
    let isHidden: Bool

    /// Le jour du défi était déjà réussi : la double tape ne se joue qu'au passage.
    @State private var doneToday = false
    @State private var queue = ChallengeHapticQueue()

    /// Un médaillon attend ou est à l'écran : `MilestonePresenter` le montre
    /// tant que `pending` n'est pas fêté, série affichée.
    private var milestoneActive: Bool { manager.showStreak && milestones.pending != nil }

    func body(content: Content) -> some View {
        content
            .task { doneToday = Challenge.isTodayDone(manager.challengeProgress()) }
            .onChange(of: manager.currentMl) { noteChallengeDay() }
            .onChange(of: milestoneActive) { _, active in
                if let delay = queue.milestoneChanged(active: active) { play(after: delay) }
            }
    }

    private func noteChallengeDay() {
        let done = Challenge.isTodayDone(manager.challengeProgress())
        defer { doneToday = done }
        guard done, !doneToday, !isHidden else { return }
        if let delay = queue.challengeDayReached(milestoneActive: milestoneActive) { play(after: delay) }
    }

    private func play(after delay: TimeInterval) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard Challenge.isTodayDone(manager.challengeProgress()),
                  queue.shouldPlay(milestoneActive: milestoneActive) else { return }
            HapticsService.shared.play(HapticPatterns.challengeDay)
        }
    }
}

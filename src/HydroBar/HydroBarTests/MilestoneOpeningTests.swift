//
//  MilestoneOpeningTests.swift
//  HydroBarTests
//
//  Quand la carte d'un jalon s'ouvre sur Aujourd'hui.
//

import Testing
@testable import HydroBar

struct MilestoneOpeningTests {
    private func opening(pending: Milestone? = .days7, presented: Milestone? = nil,
                         covers: Set<TodayCover> = [], showStreak: Bool = true) -> MilestoneOpening {
        MilestoneOpening(pending: pending, presented: presented, covers: covers, showStreak: showStreak)
    }

    @Test func aPendingMilestoneOpensOnAClearScreen() {
        #expect(opening().step == .open(.days7))
    }

    @Test func nothingPendingDoesNothing() {
        #expect(opening(pending: nil).step == .wait)
    }

    /// Aucune feuille ne laisse la carte s'ouvrir derrière elle ; refermée, la carte s'ouvre.
    @Test(arguments: TodayCover.allCases)
    func everyCoverHoldsTheCardBack(cover: TodayCover) {
        let covered = opening(covers: [cover])
        #expect(covered.step == .wait)
        #expect(covered != opening(), "la tâche doit repartir quand \(cover) se referme")
    }

    @Test func aHiddenStreakOpensNothing() {
        #expect(opening(showStreak: false).step == .wait)
    }

    /// Une carte à l'écran n'est jamais remplacée ; à sa fermeture, la suivante s'ouvre.
    @Test func theNextMilestoneOpensOnceTheFirstIsClosed() {
        let celebrated = opening(pending: .days30, presented: .days7)
        #expect(celebrated.step == .wait)
        let closed = opening(pending: .days30, presented: nil)
        #expect(closed.step == .open(.days30))
        // La valeur identifie la tâche : fermer la carte suffit à la relancer.
        #expect(celebrated != closed)
    }

    /// Le jalon fêté sur un autre appareil : la carte n'a plus lieu d'être, même couverte.
    @Test func aCardWithNothingPendingIsCleared() {
        #expect(opening(pending: nil, presented: .days7).step == .clear)
        #expect(opening(pending: nil, presented: .days7, covers: [.settings]).step == .clear)
    }

    /// Série éteinte depuis un autre appareil, carte à l'écran : elle est
    /// retirée. Gardée sans se voir, elle bloquerait la demande d'avis.
    @Test func turningTheStreakOffClearsTheCard() {
        #expect(opening(presented: .days7, showStreak: false).step == .clear)
        #expect(opening(presented: .days7, covers: [.settings], showStreak: false).step == .clear)
        #expect(opening(pending: nil, presented: .days7, showStreak: false).step == .clear)
    }
}

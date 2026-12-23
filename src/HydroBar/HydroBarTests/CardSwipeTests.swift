//
//  CardSwipeTests.swift
//  HydroBarTests
//
//  Le glissé vers le bas qui ferme la carte d'un jalon, comme « Fermer ».
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct CardSwipeTests {
    /// Assez loin, même lentement ; ou plus court, d'un coup sec.
    @Test(arguments: [(120.0, 0.0), (300, 40), (40, 900)])
    func aLongOrFastSwipeDownClosesTheCard(distance: Double, velocity: Double) {
        #expect(CardSwipe.closes(translation: CGSize(width: 0, height: distance), velocity: velocity))
    }

    /// Un petit glissé lent, ou un tremblement rapide au moment de toucher un bouton.
    @Test(arguments: [(119.0, 0.0), (39, 3_000), (60, 899)])
    func aShortSwipeKeepsTheCard(distance: Double, velocity: Double) {
        #expect(!CardSwipe.closes(translation: CGSize(width: 0, height: distance), velocity: velocity))
    }

    /// Descendue, puis renvoyée vers le haut : la personne s'est ravisée.
    @Test func aCardThrownBackUpStays() {
        #expect(!CardSwipe.closes(translation: CGSize(width: 0, height: 200), velocity: -400))
        #expect(CardSwipe.closes(translation: CGSize(width: 0, height: 200), velocity: -100))
    }

    @Test(arguments: [CGSize(width: 0, height: -300), CGSize(width: 200, height: 150), CGSize(width: -200, height: 150)])
    func onlyADownwardSwipeCounts(translation: CGSize) {
        #expect(!CardSwipe.closes(translation: translation, velocity: 2_000))
        #expect(CardSwipe.offset(for: translation) == 0)
    }

    @Test func theCardFollowsTheFinger() {
        #expect(CardSwipe.offset(for: CGSize(width: 12, height: 80)) == 80)
    }

    /// La carte rouverte dans la feuille Série : le balayage ne ferme plus la
    /// feuille entière, et la carte le reçoit. Relu dans la source.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func theStreakSheetLeavesTheSwipeToTheCard() {
        #expect(SourceCatalog.source("HydroBariOS/StreakSheet.swift").contains(".interactiveDismissDisabled(reopened != nil)"))
        let swipe = SourceCatalog.declaration("var swipeDown: some Gesture", in: "HydroBariOS/MilestoneOverlay.swift")
        #expect(swipe.contains("CardSwipe.closes("))
        #expect(swipe.contains("close()"))
    }
}

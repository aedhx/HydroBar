import Foundation
import Testing
@testable import HydroBar

@Suite struct ProgressPercentTests {
    /// Tronqué : « 100 % » ne s'affiche qu'une fois l'objectif atteint.
    @Test(arguments: [(0, 0), (0.29, 29), (0.995, 99), (0.99999, 99), (1, 100), (1.256, 125), (-0.2, 0)] as [(Double, Int)])
    func theSamePercentEverywhere(_ ratio: Double, _ expected: Int) {
        #expect(ProgressPercent.whole(ratio) == expected)
    }

    @Test func inASentenceItFollowsTheLanguage() {
        let french = Locale(identifier: "fr_FR"), english = Locale(identifier: "en_US")
        #expect(ProgressPercent.localized(0.9999, locale: french) == 0.99.formatted(.percent.locale(french)))
        #expect(ProgressPercent.localized(0.29, locale: english) == "29%")
        #expect(ProgressPercent.localized(1.256, locale: english) == "125%")
    }

    @Test func aMissingGoalIsZero() {
        #expect(ProgressPercent.whole(.nan) == 0)
        #expect(ProgressPercent.whole(.infinity) == 0)
    }
}

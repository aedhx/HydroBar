import Testing
@testable import HydroBar

@Suite struct CardStyleTextTests {
    @Test func everyStyleHasADistinctName() {
        let names = CardStyle.allCases.map { CardStyleText.name($0) }
        #expect(names.allSatisfy { !$0.isEmpty })
        #expect(Set(names).count == names.count)
    }
    @Test func reducedTransparencyFooterIsNotEmpty() {
        #expect(!CardStyleText.reducedTransparencyFooter.isEmpty)
    }
}

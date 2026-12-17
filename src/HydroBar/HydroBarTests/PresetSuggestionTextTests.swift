import Testing
@testable import HydroBar

@Suite struct PresetSuggestionTextTests {
    @Test func titleMentionsTheAmount() {
        #expect(PresetSuggestionText.title(amount: "33 cl").contains("33 cl"))
    }
    @Test func questionMentionsTheReplacedAmount() {
        #expect(PresetSuggestionText.question(replacing: "25 cl").contains("25 cl"))
    }
    @Test func actionMentionsTheReplacedAmount() {
        #expect(PresetSuggestionText.action(replacing: "25 cl").contains("25 cl"))
    }
}

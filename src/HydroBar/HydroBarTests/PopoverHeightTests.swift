//
//  PopoverHeightTests.swift
//  HydroBarTests
//
//  Le popover Mac sur un petit écran : le journal cède sa hauteur d'abord.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct PopoverHeightTests {
    @Test func onATallScreenTheLogKeepsItsHeight() {
        #expect(PopoverHeight.logList(available: 1200, rest: 700) == PopoverHeight.logList)
        #expect(PopoverHeight.logList(available: 850, rest: 700) == PopoverHeight.logList)
    }

    @Test func theLogGivesUpWhatIsMissing() {
        #expect(PopoverHeight.logList(available: 800, rest: 700) == 100)
    }

    /// En dessous, la liste ne se lit plus : c'est Aujourd'hui qui défile.
    @Test func theLogKeepsAFewLines() {
        #expect(PopoverHeight.logList(available: 700, rest: 700) == PopoverHeight.smallestLogList)
        #expect(PopoverHeight.logList(available: 300, rest: 700) == PopoverHeight.smallestLogList)
    }

    /// Avant la première mesure, la hauteur habituelle.
    @Test func withoutAMeasureNothingShrinks() {
        #expect(PopoverHeight.logList(available: 700, rest: 0) == PopoverHeight.logList)
    }

    @Test func theHeaderAndTheArrowAreSetAside() {
        #expect(PopoverHeight.content(screen: 867) == 867 - PopoverHeight.chrome)
    }
}

import Testing
import Foundation
@testable import HydroBar

@Suite struct CardStyleTests {
    @Test func defaultsToGlass() {
        #expect(CardStyle.effective(stored: nil, theme: .glass, reduceTransparency: false, supportsLiquidGlass: true) == .glass)
        #expect(CardStyle.effective(stored: "chrome", theme: .glass, reduceTransparency: false, supportsLiquidGlass: true) == .glass)
    }
    @Test func keepsTheStoredStyle() {
        #expect(CardStyle.effective(stored: "outline", theme: .glass, reduceTransparency: false, supportsLiquidGlass: false) == .outline)
        #expect(CardStyle.effective(stored: "liquid", theme: .glass, reduceTransparency: false, supportsLiquidGlass: true) == .liquid)
    }
    @Test func reduceTransparencyForcesSolid() {
        for style in CardStyle.allCases {
            #expect(CardStyle.effective(stored: style.rawValue, theme: .glass, reduceTransparency: true, supportsLiquidGlass: true) == .solid)
        }
    }
    @Test func liquidFallsBackToGlassWithoutLiquidGlass() {
        #expect(CardStyle.effective(stored: "liquid", theme: .glass, reduceTransparency: false, supportsLiquidGlass: false) == .glass)
    }
    @Test func availableHidesLiquidWithoutSupport() {
        #expect(CardStyle.available(supportsLiquidGlass: false) == [.glass, .solid, .outline])
        #expect(CardStyle.available(supportsLiquidGlass: true) == [.glass, .liquid, .solid, .outline])
    }
    @Test func theStyleStaysOnTheDevice() {
        #expect(SyncedSettings.registry[CardStyle.storageKey] == nil)
    }
    @Test func selectableKeepsAnAvailableValue() {
        #expect(CardStyle.selectable(stored: "outline", supportsLiquidGlass: false) == .outline)
        #expect(CardStyle.selectable(stored: "liquid", supportsLiquidGlass: true) == .liquid)
    }
    @Test func selectableFallsBackToGlass() {
        #expect(CardStyle.selectable(stored: "liquid", supportsLiquidGlass: false) == .glass)
        #expect(CardStyle.selectable(stored: "chrome", supportsLiquidGlass: true) == .glass)
        #expect(CardStyle.selectable(stored: nil, supportsLiquidGlass: true) == .glass)
    }
}

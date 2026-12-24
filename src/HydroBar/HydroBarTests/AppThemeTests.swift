import Foundation
import SwiftUI
import Testing
@testable import HydroBar

/// Le thème de l'app (spec 2026-12-24 § 1) : un choix, propre à l'appareil.
@Suite struct AppThemeTests {
    @Test func glassUnlessFeltIsStored() {
        #expect(AppTheme.effective(stored: nil) == .glass)
        #expect(AppTheme.effective(stored: "") == .glass)
        #expect(AppTheme.effective(stored: "velours") == .glass)
        #expect(AppTheme.effective(stored: "glass") == .glass)
        #expect(AppTheme.effective(stored: "felt") == .felt)
    }

    @Test func storedNamesNeverChange() {
        #expect(AppTheme.allCases.map(\.rawValue) == ["glass", "felt"])
        #expect(AppTheme.storageKey == "appTheme")
        #expect(AppTheme.debugKey == "HBTheme")
    }

    @Test func theThemeStaysOnTheDevice() {
        #expect(SyncedSettings.registry[AppTheme.storageKey] == nil)
    }

    /// Feutrine : la même surface, quel que soit le style de cartes gardé pour
    /// le Verre, et même avec « Réduire la transparence ».
    @Test(arguments: [nil, "glass", "liquid", "solid", "outline", "felt", "chrome"], [true, false])
    func feltIgnoresTheCardStyle(stored: String?, reduceTransparency: Bool) {
        for liquid in [true, false] {
            #expect(CardStyle.effective(stored: stored, theme: .felt, reduceTransparency: reduceTransparency,
                                        supportsLiquidGlass: liquid) == .felt)
        }
    }

    /// Verre : la matrice d'avant ; « felt » enregistré comme style n'existe pas.
    @Test func glassKeepsItsStyles() {
        func style(_ stored: String?, reduce: Bool = false, liquid: Bool = true) -> CardStyle {
            CardStyle.effective(stored: stored, theme: .glass, reduceTransparency: reduce, supportsLiquidGlass: liquid)
        }
        #expect(style(nil) == .glass)
        #expect(style("outline") == .outline)
        #expect(style("liquid") == .liquid)
        #expect(style("liquid", liquid: false) == .glass)
        #expect(style("outline", reduce: true) == .solid)
        #expect(style("felt") == .glass)
        #expect(style("felt", reduce: true) == .solid)
    }

    @Test func feltIsNeverACardStyleToChoose() {
        for liquid in [true, false] {
            #expect(!CardStyle.available(supportsLiquidGlass: liquid).contains(.felt))
            #expect(CardStyle.selectable(stored: "felt", supportsLiquidGlass: liquid) == .glass)
        }
    }

    /// Les encres à deux thèmes, dont celles d'un champ des Réglages partagé avec le Mac :
    /// hors de la Feutrine, les couleurs du système, au pixel.
    @Test(arguments: [true, false])
    @MainActor func glassKeepsTheSystemInks(dark: Bool) throws {
        func pixels(_ label: some ShapeStyle, _ second: some ShapeStyle, _ warning: some ShapeStyle) throws -> ScreenPixels {
            try ScreenPixels(VStack {
                Text(verbatim: "Objectif").foregroundStyle(label)
                Text(verbatim: "cl").foregroundStyle(second)
                Text(verbatim: "50 à 500").foregroundStyle(warning)
            }.font(.body), dark: dark)
        }
        let themed = try pixels(Theme.label, Theme.label2, SettingsWarningStyle())
        #expect(themed == (try pixels(.primary, .secondary, Color.orange)))
        #expect(themed != (try pixels(.primary, .primary, Color.orange)), "le banc voit la différence")
    }
}

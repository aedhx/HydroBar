//
//  DrinkTintTests.swift
//  HydroBarTests
//
//  Lisibilité des teintes de boissons : l'icône teintée sur fond clair et
//  le glyphe blanc sur la pastille assombrie (touches de l'iPhone).
//

import Testing
import Foundation
@testable import HydroBar

private let white = DrinkTint(hex: 0xffffff)

@Test func whiteHasFullLuminanceAndBlackNone() {
    #expect(abs(white.relativeLuminance - 1) < 0.000_1)
    #expect(DrinkTint(hex: 0x000000).relativeLuminance == 0)
    #expect(abs(white.contrastRatio(with: DrinkTint(hex: 0x000000)) - 21) < 0.01)
}

@Test func everyBadgeDiscCarriesAWhiteGlyph() {
    for tint in DrinkPalette.tints {
        #expect(white.contrastRatio(with: tint.badgeDisc) >= 4, "\(String(tint.hex, radix: 16))")
    }
    // L'eau assombrie n'est plus le bleu de l'eau (jamais de blanc sur #0a84ff).
    #expect(DrinkPalette.tints[DrinkPalette.water].badgeDisc != DrinkPalette.tints[DrinkPalette.water])
}

@Test func lightTintsAreDarkenedOnLightBackgroundsOnly() {
    for tint in DrinkPalette.tints {
        #expect(tint.legible(on: white).contrastRatio(with: white) >= 3, "\(String(tint.hex, radix: 16))")
    }
    // Une teinte déjà lisible sur blanc reste telle quelle.
    let brown = DrinkPalette.tints[DrinkPalette.brown]
    #expect(brown.legible(on: white) == brown)
    let cream = DrinkPalette.tints[DrinkPalette.cream]
    #expect(cream.legible(on: white) != cream)
}

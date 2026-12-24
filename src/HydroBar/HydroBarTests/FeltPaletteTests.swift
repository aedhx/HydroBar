import Foundation
import Testing
@testable import HydroBar

/// Les couleurs de la Feutrine (spec 2026-12-24 § 4) : ce qui se lit se lit,
/// de jour, de nuit, et avec les cinq couleurs d'anneau.
@Suite struct FeltPaletteTests {
    private static let palettes = [FeltPalette.day, .night]
    private static let text = 4.5, mark = 3.0

    private func name(_ palette: FeltPalette) -> String { palette.isNight ? "nuit" : "jour" }

    private func expect(_ tone: FeltTone, on background: FeltTone, atLeast ratio: Double, _ what: String) {
        let contrast = tone.contrast(with: background)
        #expect(contrast >= ratio, "\(what) : \((contrast * 100).rounded() / 100) au lieu de \(ratio)")
    }

    /// Les valeurs de référence de la formule WCAG.
    @Test func theFormulaIsWCAG() {
        #expect(abs(FeltTone(0x000000).contrast(with: 0xFFFFFF) - 21) < 0.001)
        #expect(FeltTone(0x767676).contrast(with: 0xFFFFFF) >= 4.5)
        #expect(FeltTone(0x777777).contrast(with: 0xFFFFFF) < 4.5)
        #expect(FeltTone(0x000000, alpha: 0.5).over(0xFFFFFF) == 0x808080)
    }

    /// Les textes sur la carte, la plaque et la touche, à même la pièce ou sur un voile.
    @Test func everyTextReads() {
        for palette in Self.palettes {
            let pieces = ["carte": palette.card, "plaque": palette.plate, "touche": palette.key]
            let veils = ["nu": FeltTone(0, alpha: 0), "contrôle": palette.control, "creux": palette.inset,
                         "pastille": palette.pill, "champ": palette.well]
            for (piece, color) in pieces {
                for (veil, tone) in veils {
                    let background = tone.over(color), place = "\(piece), \(veil), \(name(palette))"
                    expect(palette.ink, on: background, atLeast: Self.text, "texte, \(place)")
                    expect(palette.ink2, on: background, atLeast: Self.text, "texte secondaire, \(place)")
                    expect(palette.accent, on: background, atLeast: Self.text, "accent, \(place)")
                }
                expect(palette.goal, on: color, atLeast: Self.text, "vert, \(piece), \(name(palette))")
                expect(palette.warning, on: color, atLeast: Self.text, "avertissement, \(piece), \(name(palette))")
            }
        }
    }

    @Test func textOnTheSkyReads() {
        for palette in Self.palettes {
            for veil in [FeltTone(0, alpha: 0), palette.control] {
                let background = veil.over(palette.sky)
                expect(palette.ink, on: background, atLeast: Self.text, "texte, ciel, \(name(palette))")
                expect(palette.skyInk2, on: background, atLeast: Self.text, "secondaire, ciel, \(name(palette))")
            }
            expect(palette.accent, on: palette.sky, atLeast: Self.mark, "accent, ciel, \(name(palette))")
            expect(palette.ink, on: palette.skyControl, atLeast: Self.text, "bouton rond, \(name(palette))")
            expect(palette.glassWall.over(palette.sky), on: palette.sky, atLeast: Self.mark, "verre, \(name(palette))")
        }
    }

    /// Le bouton principal porte un texte blanc, même enfoncé ; la pastille ✓, sa coche.
    @Test func fullPiecesCarryTheirText() {
        for palette in Self.palettes {
            for color in [palette.action, palette.actionPressed] {
                expect(0xFFFFFF, on: color, atLeast: Self.text, "bouton, \(name(palette))")
            }
            expect(palette.onGoal, on: palette.goal, atLeast: Self.mark, "coche, \(name(palette))")
        }
    }

    /// Le boudin sur son rail et sur la carte, le pourcentage sur l'eau et
    /// au-dessus d'elle, le bouton d'allure sur le boudin et sur le rail.
    @Test(arguments: RingTheme.allCases)
    func theRingReads(theme: RingTheme) {
        for palette in Self.palettes {
            let ring = palette.ringFelt(for: theme)
            for (state, set) in ["eau": ring.water, "objectif": ring.goal] {
                let place = "\(state), \(theme), \(name(palette))"
                #expect(set.waves.count == 3)
                expect(set.tube, on: palette.rail, atLeast: Self.mark, "boudin sur le rail, \(place)")
                expect(set.tube, on: palette.card, atLeast: Self.mark, "boudin sur la carte, \(place)")
                expect(set.tube, on: set.secondLap, atLeast: 1.5, "second tour, \(place)")
                expect(palette.onWater, on: set.waves[2], atLeast: Self.text, "pourcentage, vague de devant, \(place)")
                expect(palette.onWater, on: set.waves[1], atLeast: 3.4, "pourcentage, vague du milieu, \(place)")
                for color in [set.tube, set.secondLap, palette.rail] {
                    let seen = max(palette.pace.contrast(with: color), palette.paceHoles.contrast(with: color))
                    #expect(seen >= Self.mark, "allure, \(place) : \(seen)")
                }
            }
            #expect(ring.water.tube != ring.goal.tube, "\(theme), \(name(palette))")
            expect(palette.ink, on: palette.hole, atLeast: Self.text, "pourcentage au-dessus de l'eau, \(name(palette))")
        }
        #expect(FeltPalette.day.pace.contrast(with: FeltPalette.day.paceHoles) >= Self.mark)
    }

    /// Les icônes des boissons, dans leur teinte, sur la carte.
    @Test func everyDrinkIconReads() {
        for tint in DrinkPalette.tints {
            let day = DrinkTint(hex: FeltPalette.day.card.hex), night = DrinkTint(hex: FeltPalette.night.card.hex)
            #expect(tint.legible(on: day).contrastRatio(with: day) >= Self.mark, "jour : \(tint)")
            #expect(tint.contrastRatio(with: night) >= Self.mark, "nuit : \(tint)")
        }
    }

    /// Un jour sans eau : visible, sans peser. Les cases pleines s'en détachent.
    @Test func theCalendarReads() {
        for palette in Self.palettes {
            let empty = palette.emptyCell.over(palette.card)
            #expect((1.1...1.6).contains(empty.contrast(with: palette.card)), "\(name(palette))")
            expect(palette.accent, on: empty, atLeast: Self.mark, "case pleine, \(name(palette))")
            expect(palette.goal, on: empty, atLeast: Self.mark, "case objectif, \(name(palette))")
            expect(palette.goalLight, on: palette.card, atLeast: Self.mark, "case au-delà, \(name(palette))")
            expect(palette.goalLight, on: palette.goal, atLeast: 1.4, "au-delà et objectif, \(name(palette))")
        }
    }

    /// Les valeurs de la spec § 4 ; la vague du milieu est un peu plus sombre, pour le pourcentage.
    @Test func thePiecesAreTheMockups() {
        let day = FeltPalette.day, night = FeltPalette.night
        #expect([day.sky, day.card, day.plate, day.key, day.action] == [0xF79A63, 0xFBF3E1, 0xFFE3A1, 0xCBE6F1, 0x1C67D0])
        #expect([night.sky, night.card, night.plate, night.key, night.action] == [0x232B66, 0x19204F, 0x28326C, 0x28397F, 0x1F6BD6])
        #expect([day.ink, day.ink2, night.ink, night.ink2] == [0x14255C, 0x475385, 0xFBF3E1, 0xC3CDF0])
        #expect([day.rail, day.railStitch, day.hole, day.cardStitch] == [0xD5E6EA, 0x7FB4CF, 0xC3E2EE, 0xF2A077])
        #expect([night.rail, night.railStitch, night.hole, night.cardStitch] == [0x2C3674, 0x6F7FCF, 0x10163B, 0x4C5AA8])
        #expect(day.sea == [0x4AA9EA, 0x2B87E3, 0x1C67D0] && night.sea == [0x2B57A8, 0x1F438C, 0x163370])
        #expect(day.ringFelt(for: .ocean).water.waves == [0x74C6EE, 0x2982DC, 0x1C67D0])
        #expect(night.ringFelt(for: .ocean).water.waves == [0x5FB6EC, 0x2B80D8, 0x1C67D0])
    }
}

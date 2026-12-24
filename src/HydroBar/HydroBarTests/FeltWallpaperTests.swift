//
//  FeltWallpaperTests.swift
//  HydroBarTests
//
//  Le fond de la Feutrine : du feutre uni, la mer seulement sous un écran où
//  rien ne défile, et rien d'illisible dessus.
//

import SwiftUI
import Testing
@testable import HydroBar

@Suite @MainActor struct FeltWallpaperTests {
    private static let palettes = [FeltPalette.day, .night]

    private func screen(_ palette: FeltPalette, hasSea: Bool, felt: Bool = true, width: CGFloat = 402, _ note: some View = EmptyView()) throws -> ScreenPixels {
        let view = FeltWallpaperView(hasSea: hasSea).frame(width: width, height: 420).overlay(alignment: .bottom) { note }
            .environment(\.isFelt, true)
        return try ScreenPixels(view, dark: palette.isNight, scale: 2, felt: felt)
    }

    private func mean(_ image: ScreenPixels, x: ClosedRange<CGFloat>, y: ClosedRange<CGFloat>) -> FeltTone {
        var sum = SIMD4<Int>.zero, count = 0.0
        for x in stride(from: x.lowerBound, through: x.upperBound, by: 0.5) {
            for y in stride(from: y.lowerBound, through: y.upperBound, by: 0.5) { (sum, count) = (sum &+ image.color(x, y), count + 1) }
        }
        return FeltTone([sum.x, sum.y, sum.z].reduce(UInt32(0)) { $0 << 8 | UInt32((Double($1) / count).rounded()) })
    }

    /// Sans mer, le même feutre jusqu'en bas, bord compris : ni vague, ni coupe.
    @Test func thePlainFeltGoesToTheEdge() throws {
        for palette in Self.palettes {
            let image = try screen(palette, hasSea: false)
            for top in stride(from: CGFloat(0), to: 420, by: 30) {
                let band = mean(image, x: 0...401, y: top...(top + 29))
                #expect(zip(band.channels, palette.sky.channels).allSatisfy { abs($0 - $1) < 0.035 }, "\(top) : \(band)")
            }
            #expect(palette.skyInk2.contrast(with: mean(image, x: 0...401, y: 390...419)) >= 4.5)
        }
    }

    /// Aucune encre ne tient 4,5 sur les trois vagues, de jour et de nuit : un texte posé sur la mer
    /// passe par une plaque. Si ce test échoue, une encre pour la mer existe et la règle peut changer.
    @Test func noInkReadsOnTheSea() {
        for role in [\FeltPalette.ink, \.ink2, \.skyInk2, \.accent, \.onWater] {
            #expect(Self.palettes.contains { palette in palette.sea.contains { palette[keyPath: role].contrast(with: $0) < 4.5 } })
        }
    }

    /// Le texte permis sur la mer, relu à l'image sur ses trois vagues, plaque, trame et ombres comprises.
    @Test func aNoteOnTheSeaReads() throws {
        for palette in Self.palettes {
            for ink in [palette.ink, palette.skyInk2, palette.accent] {
                for bottom in [CGFloat(4), 40, 80] {
                    let note = Text(verbatim: "Touchez le verre").font(.system(size: 16, weight: .medium)).foregroundStyle(Color(ink))
                        .modifier(FeltSeaNote()).padding(.bottom, bottom)
                    let image = try screen(palette, hasSea: true, note)
                    // Le fond du texte : la plaque, juste au-dessus de lui, puis dessous.
                    for y in [420 - bottom - 35, 420 - bottom - 7] {
                        let plate = mean(image, x: 160...240, y: y...(y + 3))
                        #expect(ink.contrast(with: plate) >= 4.5, "\(plate) à \(bottom), \(palette.isNight ? "nuit" : "jour")")
                    }
                }
            }
        }
    }

    /// Les points de page, seul repère à même la mer : 3 au moins, avec ou sans bouton d'accueil sur l'iPhone.
    @Test(arguments: [375, 402, 440] as [CGFloat])
    func thePageDotsRead(width: CGFloat) throws {
        for palette in Self.palettes {
            let image = try screen(palette, hasSea: true, width: width)
            for bottom in [CGFloat(9.5), 43.5] {
                let around = mean(image, x: (width / 2 - 14)...(width / 2 + 14), y: (420 - bottom - 5)...(420 - bottom + 5))
                #expect(palette.onWater.contrast(with: around) >= 3, "\(around), \(palette.isNight ? "nuit" : "jour"), à \(bottom)")
            }
            #expect(palette.ink.contrast(with: palette.sky) >= 3)
        }
    }

    /// La mer se demande écran par écran, en toutes lettres. Un écran de plus : vérifier que
    /// rien n'y défile et que ses textes sont sur une carte ou une `FeltSeaNote`, puis l'ajouter.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func theSeaIsOnlyWhereNothingScrolls() throws {
        let expected = ["HydroBariOS/HydroBariOSApp.swift: page == .today", "HydroBariOS/DrinkingGlassView.swift: true",
                        "HydroBarUI/OnboardingView+iOS.swift: true",
                        // Une vignette, sans texte.
                        "HydroBariOS/ThemeChoice.swift: true"]
        var found: [String] = []
        for folder in ["HydroBariOS", "HydroBarUI", "HydroBar"] {
            let root = SourceCatalog.root.appendingPathComponent(folder)
            let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) ?? .init()
            for case let file as URL in files where file.pathExtension == "swift" {
                let source = try String(contentsOf: file, encoding: .utf8)
                for match in source.matches(of: /Wallpaper(?:View)?\([^\n]*hasSea: ([^,)]+)/)
                where !["hasSea", "false"].contains(match.1) {
                    found.append("\(folder)/\(file.lastPathComponent): \(match.1)")
                }
            }
        }
        #expect(found.sorted() == expected.sorted())
        let glass = try String(contentsOf: SourceCatalog.root.appendingPathComponent("HydroBariOS/DrinkingGlassView.swift"), encoding: .utf8)
        #expect(glass.contains(".modifier(FeltSeaNote())"))
    }

    // MARK: - La mer

    /// « Augmenter le contraste » : plus de trame, dans la mer non plus. Loin des bords et des coutures, l'aplat exact.
    @Test func thePlainSeaHasNoGrain() throws {
        for palette in Self.palettes {
            func tones(isPlain: Bool) throws -> Int {
                let sea = try #require(FeltSea.image(palette, width: 402, isPlain: isPlain, scale: 1, atOnce: true))
                let image = try ScreenPixels(Image(decorative: sea, scale: 1), scale: 1)
                return Set(stride(from: 20.0, to: 380, by: 1).flatMap { x in (158...167).map { image.color(x, CGFloat($0)) } }).count
            }
            #expect(try tones(isPlain: true) == 1)
            #expect(try tones(isPlain: false) > 20)
        }
    }

    /// Le jour et la nuit restent dessinés ; un cadre plus étroit ne redessine rien.
    @Test func bothSeasAreKept() throws {
        func sea(_ palette: FeltPalette, _ width: CGFloat = 500) -> CGImage? { FeltSea.image(palette, width: width, isPlain: false, scale: 1.5, atOnce: true) }
        let day = try #require(sea(.day)), night = try #require(sea(.night))
        #expect(day !== night)
        #expect(sea(.day) === day && sea(.night) === night && sea(.day, 156) === day)
    }

    /// En attendant la matière, les mêmes couleurs aux mêmes endroits ; seule l'ombre d'une crête manque.
    @Test func theFlatSeaMatches() throws {
        for palette in Self.palettes {
            // Une largeur que rien d'autre ne demande.
            let width: CGFloat = palette.isNight ? 1210 : 1200
            let flat = try screen(palette, hasSea: true, felt: false, width: width), felt = try screen(palette, hasSea: true, width: width)
            for x in stride(from: CGFloat(10), to: width - 40, by: 60) {
                for y in stride(from: CGFloat(10), to: 400, by: 30) {
                    let (a, b) = (mean(flat, x: x...(x + 30), y: y...(y + 12)), mean(felt, x: x...(x + 30), y: y...(y + 12)))
                    #expect(zip(a.channels, b.channels).allSatisfy { abs($0 - $1) < 0.35 }, "\(x), \(y) : \(a), \(b)")
                }
            }
        }
    }

    /// Sous « Cul sec ! », la mer est à découvert : les brins d'une vague
    /// (10 points au plus) ne doivent pas ronger la couture de celle de derrière.
    @Test func noWaveCoversTheSeamBehindIt() {
        for (back, front) in zip(FeltSea.waves, FeltSea.waves.dropFirst()) {
            for x in stride(from: CGFloat(0), through: 440, by: 2) {
                #expect(back.crest(at: x) - FeltSea.seam - front.crest(at: x) >= 10, "à \(x)")
            }
        }
    }

    /// Les points de page, à 44 points du bas, tombent dans le creux de la dernière vague.
    @Test(arguments: [375, 402, 440]) func thePageDotsClearTheSeam(width: CGFloat) throws {
        let wave = try #require(FeltSea.waves.last)
        for x in stride(from: width / 2 - 15, through: width / 2 + 15, by: 1) { #expect(wave.crest(at: x) - FeltSea.seam < 34) }
    }
}

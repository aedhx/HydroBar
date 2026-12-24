//
//  FeltMaterialTests.swift
//  HydroBarTests
//
//  La matière du thème Feutrine (spec 2026-12-24 § 3 et 5) : les images de
//  src/marketing/render-theme-felt.cjs, une pièce relue pixel par pixel, et
//  rien de redessiné quand rien n'a changé.
//

import AppKit
import SwiftUI
import Testing
@testable import HydroBar

@Suite @MainActor struct FeltMaterialTests {
    private static let images = ["FeltFibres", "FeltEdge9", "FeltEdge14", "FeltEdge18", "FeltEdge22", "FeltEdge26", "FeltCrest"]

    @Test(arguments: images)
    func everyImageIsInTheApp(name: String) { #expect(NSImage(named: name) != nil) }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func theImagesStayUnder600Kilobytes() throws {
        let folder = SourceCatalog.root.appendingPathComponent("HydroBarUI/CardAssets.xcassets")
        let total = try Self.images.reduce(0) { sum, name in
            let files = try FileManager.default.contentsOfDirectory(at: folder.appendingPathComponent("\(name).imageset"),
                                                                    includingPropertiesForKeys: [.fileSizeKey])
            return try sum + files.reduce(0) { try $0 + ($1.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) }
        }
        #expect(total > 50_000 && total < 600_000, "\(total)")
    }

    // MARK: - Une pièce

    /// Les pixels du cœur d'une pièce, loin des bords.
    private func core(_ palette: FeltPalette, _ role: KeyPath<FeltPalette, FeltTone>, grain: Double) throws -> [SIMD4<Int>] {
        let image = try ScreenPixels(FeltFill(.key, role, grain: grain).frame(width: 200, height: 120).padding(20), dark: palette.isNight)
        return stride(from: 60.0, to: 180, by: 1).flatMap { x in stride(from: 45.0, to: 115, by: 1).map { image.color(x, $0) } }
    }

    private func mean(_ pixels: [SIMD4<Int>]) -> FeltTone {
        let sum = pixels.reduce(SIMD4<Int>.zero, &+)
        let mean = [sum.x, sum.y, sum.z].map { UInt32((Double($0) / Double(pixels.count)).rounded()) }
        return FeltTone(mean[0] << 16 | mean[1] << 8 | mean[2])
    }

    /// Sans trame (« Augmenter le contraste »), la couleur exacte.
    @Test func aPieceWithoutGrainIsPlain() throws {
        for palette in [FeltPalette.day, .night] {
            for pixel in try core(palette, \.key, grain: 0) {
                let expected = palette.key.channels.map { Int(($0 * 255).rounded()) }
                #expect(ScreenPixels.gap(pixel, SIMD4(expected[0], expected[1], expected[2], 255)) <= 2)
            }
        }
    }

    /// La trame se voit, sans changer la couleur : les contrastes vérifiés sur
    /// les aplats (`FeltPaletteTests`) valent aussi pour la matière.
    @Test func theGrainKeepsTheColor() throws {
        for palette in [FeltPalette.day, .night] {
            for (role, grain) in [(\FeltPalette.card, FeltFill.cardGrain), (\.plate, FeltFill.grain), (\.key, FeltFill.grain)] {
                let pixels = try core(palette, role, grain: grain), mean = mean(pixels), flat = palette[keyPath: role]
                #expect(Set(pixels.map(\.y)).count > 4)
                #expect(zip(mean.channels, flat.channels).allSatisfy { abs($0 - $1) < 0.035 }, "\(mean) au lieu de \(flat)")
                #expect(palette.ink.contrast(with: mean) >= 4.5)
                #expect(palette.ink2.contrast(with: mean) >= 4.5)
                #expect(palette.accent.contrast(with: mean) >= 4.5)
            }
            let button = mean(try core(palette, \.action, grain: FeltFill.grain))
            #expect(FeltTone(0xFFFFFF).contrast(with: button) >= 4.5)
        }
    }

    /// Les bords se répètent, ils ne s'étirent pas : le début d'une pièce ne dépend pas de sa largeur.
    @Test func edgesRepeatInsteadOfStretching() throws {
        let short = try ScreenPixels(FeltFill(.card, \.card).frame(width: 220, height: 100).padding(30), dark: false)
        let long = try ScreenPixels(FeltFill(.card, \.card).frame(width: 390, height: 100).padding(30), dark: false)
        for x in stride(from: 20.0, to: 200, by: 1) {
            for y in stride(from: 24.0, to: 40, by: 0.5) { #expect(ScreenPixels.gap(short.color(x, y), long.color(x, y)) <= 2) }
        }
    }

    /// Vide dans le coin, plein à l'intérieur, une ombre dessous ; la même chose pour une
    /// capsule de n'importe quelle hauteur, et pour une pièce plus petite qu'une répétition.
    @Test(arguments: [(FeltShape.card, 300, 200), (.plate, 120, 60), (.key, 116, 54), (.rounded(12), 90, 44), (.capsule, 150, 33),
                      (.capsule, 44, 44), (.capsule, 18, 18)] as [(FeltShape, CGFloat, CGFloat)])
    func aPieceFillsItsFrame(shape: FeltShape, width: CGFloat, height: CGFloat) throws {
        let image = try ScreenPixels(FeltFill(shape, \.card).frame(width: width, height: height).padding(40), dark: false, scale: 3,
                                     png: "felt-\(shape)-\(Int(width))x\(Int(height))")
        #expect(image.color(41, 41).w < 60)
        #expect(image.color(40 + width / 2, 42).w == 255)
        #expect(image.color(40 + width / 2, 38 + height).w == 255)
        #expect(image.color(42, 40 + height / 2).w == 255)
        #expect(image.color(38 + width, 40 + height / 2).w == 255)
        #expect((10...150).contains(image.color(40 + width / 2, 43.5 + height).w))
        #expect(image.color(2, 2).w == 0)
    }

    // MARK: - Rien n'est redessiné

    @Test func aPieceIsDrawnOnce() throws {
        func piece(_ tone: FeltTone, grain: Double = 0.3) -> CGImage? {
            FeltMaterial.piece(radius: 18, tone: tone, grain: grain, lift: .piece, scale: 2)?.image
        }
        let kept = try #require(piece(0xFBF3E1))
        #expect(kept === piece(0xFBF3E1))
        #expect(kept !== piece(0xFFE3A1))
        #expect(kept !== piece(0xFBF3E1, grain: 0))
    }

    /// Une couleur transparente donne une pièce transparente, pas une pièce pleine.
    @Test func theOpacityOfAColorIsKept() throws {
        let image = try ScreenPixels(FeltFill(.key, tone: FeltTone(0x1C67D0, alpha: 0.5)).frame(width: 100, height: 60).padding(20), dark: false)
        #expect((120...136).contains(image.color(70, 50).w))
    }

    /// Une image impossible : la pièce reste, en aplat.
    @Test func anImpossibleImageLeavesTheFlatColor() throws {
        #expect(throws: FeltDrawingError.self) { try FeltBitmap(width: 1 << 24, height: 1 << 24) }
        #expect(FeltMaterial.piece(radius: 14, tone: 0xFBF3E1, grain: 0, lift: .piece, scale: 1e6) == nil)
    }

    // MARK: - Les coutures

    /// Un nombre entier de points sur le tour : pas de point coupé au raccord.
    @Test func theSeamClosesOnAWholeStitch() {
        for length in [40.0, 333, 812.5, 2100] {
            let dash = FeltSeam.fitted([9, 8], to: length)
            #expect(abs((length / (dash[0] + dash[1])).rounded() - length / (dash[0] + dash[1])) < 0.0001)
            #expect(abs(dash[0] / dash[1] - 9.0 / 8) < 0.0001)
            #expect((13.0...22).contains(dash[0] + dash[1]))
        }
        #expect(FeltSeam.fitted([9, 8], to: 0) == [9, 8])
    }

    @Test func theNewMarksRead() {
        for palette in [FeltPalette.day, .night] {
            #expect(palette.onBadge.contrast(with: palette.badge) >= 3)
            #expect(palette.actionStitch.contrast(with: palette.action) >= 3)
            #expect(palette.sea.count == 3 && palette.seaStitch.count == 3)
        }
    }
}

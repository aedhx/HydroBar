//
//  FeltDrawingRaceTests.swift
//  HydroBarTests
//
//  La Feutrine se dessine hors du fil principal, à côté du reste de l'app. À partir
//  de sept opacités différentes dans ses tracés, un fil abîme les dessins des
//  autres (CoreGraphics, macOS 27) : ici, les deux dessinent en même temps, et
//  tout est relu à l'octet.
//

import SwiftUI
import Testing
@testable import HydroBar

@Suite struct FeltDrawingRaceTests {
    private static func bytes(_ image: CGImage) throws -> Data { try #require(image.dataProvider?.data) as Data }

    /// Un dessin ordinaire, à part de la Feutrine : des tracés transparents et une ombre.
    private static func neighbour() throws -> Data {
        let bitmap = try FeltBitmap(width: 700, height: 500), context = bitmap.context
        context.setFillColor(CGColor(srgbRed: 0.2, green: 0.4, blue: 0.8, alpha: 0.7))
        for step in 0..<20 {
            context.addPath(CGPath(roundedRect: CGRect(x: step * 30, y: step * 12, width: 200, height: 160), cornerWidth: 26, cornerHeight: 26, transform: nil))
            context.fillPath()
        }
        context.setShadow(offset: CGSize(width: 0, height: -6), blur: 20, color: CGColor(gray: 0, alpha: 0.5))
        context.fillEllipse(in: CGRect(x: 100, y: 100, width: 300, height: 300))
        return try bytes(bitmap.image())
    }

    /// Le pire voisin : l'eau de l'anneau qui bouge, ombres, brins, couture et bulles, en douze opacités.
    /// Ses traits courts suffisent à abîmer un tracé transparent dessiné ailleurs au même moment.
    private static func water() throws -> Data {
        let bitmap = try FeltBitmap(width: 700, height: 500), context = bitmap.context
        let opacities = [0.02, 0.03, 0.045, 0.065, 0.08, 0.09, 0.3, 0.35, 0.4, 0.5, 0.65, 0.9]
        context.setLineCap(.round)
        for index in 0..<3000 {
            context.setStrokeColor(CGColor(srgbRed: 0.02, green: 0.05, blue: 0.16, alpha: opacities[index % opacities.count]))
            context.setLineWidth(0.9)
            let x = CGFloat(index % 100) * 7, y = CGFloat(index / 100) * 15
            context.move(to: CGPoint(x: x, y: y))
            context.addQuadCurve(to: CGPoint(x: x + 6, y: y + 5), control: CGPoint(x: x + 1, y: y + 6))
            context.strokePath()
        }
        return try bytes(bitmap.image())
    }

    /// Les pièces, l'anneau entier, la mer et une trame : tout ce qui se dessine à côté.
    private static let drawings: [FeltReserve.Drawing] = {
        let palette = FeltPalette.day, size = FeltRingSize(diameter: 304)
        let card = FeltMaterial.Cut(radius: 26, height: nil, lift: .card, scale: 2), key = FeltMaterial.Cut(radius: 14, height: nil, lift: .piece, scale: 2)
        return [{ try card.draw(palette.card, FeltFill.cardGrain) }, { try key.draw(palette.key, FeltFill.grain) },
                { try FeltRingMaterial.drawHole(size, tone: palette.hole, isPlain: false, scale: 2) },
                { try FeltRingMaterial.drawRail(size, tone: palette.rail, thread: palette.railStitch, scale: 2) },
                { try FeltRingMaterial.drawRoll(size, tone: 0x2982DC, edge: nil, scale: 2) },
                { try FeltRingMaterial.drawRoll(size, tone: 0xF5A623, edge: 0x8A4B08, scale: 2) },
                { try FeltRingMaterial.drawShadow(size) }, { try FeltRingMaterial.drawButton(size, palette: palette, scale: 2) },
                FeltSea.drawing(palette, 440, false, 2), { try FeltMaterial.weave(palette.sky, 1, 2) }]
    }()

    /// Les uns après les autres sur leur fil, comme dans l'app, pendant que le fil principal dessine sans cesse.
    /// Dans les deux sens : ni les nôtres, ni les siens ne sont abîmés.
    @Test(arguments: [false, true]) @MainActor func theyDoNotSpoilWhatTheMainThreadDraws(isWater: Bool) async throws {
        let draw = isWater ? Self.water : Self.neighbour
        let alone = try Self.drawings.map { try $0().map(Self.bytes) }, neighbour = try draw()
        let queue = DispatchQueue(label: "essai", qos: .userInitiated), turned = Flag(), done = Flag()
        // Chacun attend l'autre : un tour complet d'un côté, quarante dessins de l'autre, quelle que soit la charge du Mac.
        async let spoiled: [Int] = withCheckedContinuation { reply in
            queue.async {
                var spoiled: [Int] = []
                repeat {
                    for (index, draw) in Self.drawings.enumerated() where (try? draw().map(Self.bytes)) != alone[index] { spoiled.append(index) }
                    turned.raise()
                } while !done.isRaised
                reply.resume(returning: spoiled)
            }
        }
        defer { done.raise() }
        var drawn = 0, wrong = 0
        while drawn < 40 || !turned.isRaised {
            drawn += 1
            if try draw() != neighbour { wrong += 1 }
            await Task.yield()
        }
        done.raise()
        let late = await spoiled
        #expect(late.isEmpty, "les nôtres : \(late)")
        #expect(wrong == 0, "les siens : \(wrong) sur \(drawn)")
    }

    private final class Flag: @unchecked Sendable {
        private let lock = NSLock()
        private var raised = false
        func raise() { lock.withLock { raised = true } }
        var isRaised: Bool { lock.withLock { raised } }
    }
}

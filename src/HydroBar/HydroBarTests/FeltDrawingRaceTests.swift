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

    /// L'anneau, son boudin, son bouton, la mer et une trame : tout ce qui se dessine à côté.
    private static let drawings: [FeltReserve.Drawing] = {
        let palette = FeltPalette.day, size = FeltRingSize(diameter: 304)
        return [{ try FeltRingMaterial.drawRail(size, tone: palette.rail, thread: palette.railStitch, scale: 2) },
                { try FeltRingMaterial.drawRoll(size, tone: 0x2982DC, scale: 2) }, { try FeltRingMaterial.drawRoll(size, tone: 0x1C5D25, scale: 2) },
                { try FeltRingMaterial.drawShadow(size) }, { try FeltRingMaterial.drawButton(size, palette: palette, scale: 2) },
                FeltSea.drawing(palette, 440, false, 2), { try FeltMaterial.weave(palette.sky, 1, 2) }]
    }()

    /// Les uns après les autres sur leur fil, comme dans l'app, pendant que le fil principal dessine sans cesse.
    @Test @MainActor func theyDoNotSpoilWhatTheMainThreadDraws() async throws {
        let alone = try Self.drawings.map { try $0().map(Self.bytes) }, neighbour = try Self.neighbour()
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
            if try Self.neighbour() != neighbour { wrong += 1 }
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

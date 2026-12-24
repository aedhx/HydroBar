//
//  FeltRingTests.swift
//  HydroBarTests
//
//  L'anneau en feutrine (spec 2026-12-24 § 3 à 5) : l'eau vide, pleine, penchée,
//  agitée ; et le pourcentage lisible partout, mesuré sur les pixels.
//

import SwiftUI
import Testing
@testable import HydroBar

@Suite @MainActor struct FeltRingTests {
    nonisolated private static let size = FeltRingSize(diameter: 312)
    private static let tilts = [0, 0.3, -SloshPhysics.maxAngle, SloshPhysics.maxAngle]
    private static let states = [0, 0.05, 0.3, 0.45, 0.5, 0.55, 0.6, 0.75, 1, 1.3]

    private static func state(_ progress: Double, tilt: Double = 0, phase: Double = 0, energy: Double = 1) -> WaterRingState {
        WaterRingState(progress: progress, paceFraction: nil, tiltRadians: tilt, wavePhase: phase,
                       isGoalReached: progress >= 1, bubbles: false, waveAmplitudeScale: energy)
    }

    // MARK: - Les cotes

    /// La maquette : 312 points, un trait de 26, un trou de 119 de rayon.
    @Test func theRingKeepsTheMockupProportions() {
        #expect(Self.size.thickness == 26 && Self.size.radius == 143)
        #expect(abs(Self.size.holeRadius - 119) < 0.1)
        let mac = FeltRingSize(diameter: 180, thickness: 12)
        #expect(mac.radius == 84 && mac.isSewn)
        #expect(!FeltRingSize(diameter: 36).isSewn)
    }

    // MARK: - L'eau

    @Test func withoutWaterThereIsNoWave() {
        #expect(RingWaves(state: Self.state(0), size: Self.size).waves.isEmpty)
        #expect(RingWaves(state: Self.state(.nan), size: Self.size).waves.isEmpty)
    }

    /// Les premières gouttes n'apparaissent pas d'un coup.
    @Test func theFirstDropsRiseFromTheBottom() throws {
        let water = try #require(RingWaves(state: Self.state(0.001), size: Self.size).waves.first)
        #expect(water.top > Self.size.holeRadius - 4)
    }

    /// À 100 %, plus de trou visible : ni creux, ni penchée, ni agitée.
    @Test func atTheGoalTheWaterFillsTheHole() {
        for tilt in Self.tilts {
            for energy in [1, 2.5] {
                for phase in stride(from: 0.0, to: 12, by: 0.7) {
                    let waves = RingWaves(state: Self.state(1, tilt: tilt, phase: phase, energy: energy), size: Self.size)
                    for turn in stride(from: 0.0, to: 2 * .pi, by: 0.05) {
                        let x = cos(turn) * Self.size.holeRadius, y = sin(turn) * Self.size.holeRadius
                        #expect(waves.ground(x: x, y: y) != .hole)
                    }
                }
            }
        }
    }

    /// Le niveau de l'eau suit la progression, sans jamais redescendre.
    @Test func theWaterRisesWithTheProgress() {
        let levels = stride(from: 0.01, through: 1, by: 0.01).compactMap { RingWaves(state: Self.state($0), size: Self.size).waves.first?.base }
        #expect(zip(levels, levels.dropFirst()).allSatisfy { $0 > $1 })
    }

    // MARK: - Le pourcentage

    /// Chaque point du chiffre est écrit une fois, d'une couleur qui se lit sur ce qu'il a
    /// dessous : 3 au moins, le seuil des gros chiffres, pour les cinq anneaux.
    @Test(arguments: RingTheme.allCases)
    func everyPointOfThePercentReads(theme: RingTheme) {
        for palette in [FeltPalette.day, .night] {
            let ring = palette.ringFelt(for: theme), ink = FeltPalette.day.ink, cream = palette.onWater
            for progress in Self.states {
                let tones = progress >= 1 ? ring.goal : ring.water
                for tilt in Self.tilts {
                    for (phase, energy) in [(0.0, 1.0), (2.3, 1), (4.1, 2.5), (7.7, 2.5)] {
                        let waves = RingWaves(state: Self.state(progress, tilt: tilt, phase: phase, energy: energy), size: Self.size)
                        let rect = CGRect(x: 0, y: 0, width: 312, height: 312)
                        let dark = RingPercentZone(waves: waves, isInk: true, isNight: palette.isNight).path(in: rect)
                        let light = RingPercentZone(waves: waves, isInk: false, isNight: palette.isNight).path(in: rect)
                        for x in stride(from: -72.0, through: 72, by: 6) {
                            for y in stride(from: -23.5, through: 23.5, by: 4) {
                                let point = CGPoint(x: 156 + x, y: 156 + y), isInk = dark.contains(point)
                                // À la crête même, l'arrondi du tracé peut hésiter : on regarde à un point près.
                                let grounds = [-1.0, 1].map { waves.ground(x: x, y: y + $0) }
                                guard grounds[0] == grounds[1] else { continue }
                                #expect(isInk != light.contains(point), "\(progress) \(tilt) \(x) \(y)")
                                let ground: FeltTone = if case .wave(let index) = grounds[0] { tones.waves[index] } else { palette.hole }
                                let contrast = (isInk ? ink : cream).contrast(with: ground)
                                #expect(contrast >= 3, "\(theme), \(palette.isNight ? "nuit" : "jour"), \(progress), \(tilt) : \(contrast)")
                            }
                        }
                    }
                }
            }
        }
    }

    private static func ring(_ progress: Double, theme: RingTheme = .ocean, tilt: Double = 0, phase: Double = 0, energy: Double = 1,
                             pace: Double? = nil, text: String? = nil) -> FeltWaterRing {
        var state = state(progress, tilt: tilt, phase: phase, energy: energy)
        state.paceFraction = pace
        return FeltWaterRing(state: state, theme: theme, fixedPercentText: text, accessibilityLabel: "") {
            .system(size: $0, weight: .heavy, design: .rounded)
        }
    }

    private static func onCard(_ view: some View, night: Bool, side: CGFloat = 312) -> some View {
        view.frame(width: side, height: side).padding(24).background(Color(FeltPalette.of(night ? .dark : .light).card))
    }

    /// La même chose, relue à l'image : le chiffre comparé à l'anneau sans chiffre, trame,
    /// ombres, couture et brins compris. On garde les pixels pleins du chiffre, par carrés de 3 points.
    @Test(arguments: [false, true], RingTheme.allCases)
    func thePercentReadsOnThePixels(night: Bool, theme: RingTheme) throws {
        let inks = [FeltPalette.day.ink, FeltPalette.day.onWater]
        func tone(_ pixels: [SIMD4<Int>]) -> FeltTone {
            let sum = pixels.reduce(.zero, &+), count = Double(pixels.count)
            return FeltTone([sum.x, sum.y, sum.z].reduce(UInt32(0)) { $0 << 8 | UInt32((Double($1) / count).rounded()) })
        }
        var measures: [String] = []
        for progress in theme == .ocean ? Self.states : [0.45, 0.55, 0.6, 1] {
            for tilt in [0, -SloshPhysics.maxAngle, SloshPhysics.maxAngle] {
                let text = try ScreenPixels(Self.onCard(Self.ring(progress, theme: theme, tilt: tilt), night: night), dark: night)
                // Des espaces à la place du chiffre : la couture lui laisse sa place.
                let blank = String(repeating: "\u{2007}", count: Self.state(progress).percentText(within: nil).count)
                let bare = try ScreenPixels(Self.onCard(Self.ring(progress, theme: theme, tilt: tilt, text: blank), night: night), dark: night)
                var worst = 21.0, count = 0
                for x in stride(from: 90.0, to: 270, by: 3) {
                    for y in stride(from: 140.0, to: 220, by: 3) {
                        let spots = [0, 0.5, 1, 1.5, 2, 2.5].flatMap { dx in [0, 0.5, 1, 1.5, 2, 2.5].map { (x + dx, y + $0) } }
                        let glyph = spots.map { text.color($0.0, $0.1) }
                        let full = inks.contains { ink in
                            let flat = SIMD4(Int(ink.hex >> 16 & 255), Int(ink.hex >> 8 & 255), Int(ink.hex & 255), 255)
                            return glyph.allSatisfy { ScreenPixels.gap($0, flat) <= 2 }
                        }
                        guard full else { continue }
                        count += 1
                        worst = min(worst, tone(glyph).contrast(with: tone(spots.map { bare.color($0.0, $0.1) })))
                    }
                }
                #expect(count > 100, "\(theme) \(progress) \(tilt) : chiffre introuvable")
                #expect(worst >= 3, "\(theme), \(night ? "nuit" : "jour"), \(progress), penché \(tilt) : \(worst)")
                measures.append("\(Int(progress * 100)) % \(tilt) \((worst * 100).rounded() / 100)")
            }
        }
        if let folder = ProcessInfo.processInfo.environment["HB_CARDS_DIR"] {
            try measures.joined(separator: "\n").write(toFile: "\(folder)/contraste-\(theme)-\(night ? "nuit" : "jour").txt", atomically: true, encoding: .utf8)
        }
    }

    /// Le boudin couvre le rail jusqu'à la progression, bout rond compris, et rien au-delà.
    @Test(arguments: [0.05, 0.3, 0.5, 0.75])
    func theTubeStopsAtTheProgress(progress: Double) throws {
        let image = try ScreenPixels(Self.onCard(Self.ring(progress), night: false), dark: false)
        func isTube(_ degrees: Double) -> Bool {
            let angle = degrees * .pi / 180, pixel = image.color(180 + sin(angle) * 143, 180 - cos(angle) * 143)
            return pixel.z - pixel.x > 105
        }
        for degrees in stride(from: 0, through: progress * 360, by: 2) { #expect(isTube(degrees), "\(degrees)") }
        for degrees in stride(from: progress * 360 + 7, through: 353, by: 2) { #expect(!isTube(degrees), "\(degrees)") }
    }

    /// Avant la matière, l'anneau montre déjà le bon niveau : un aplat aux mêmes couleurs, boudin, eau et chiffre.
    @Test(arguments: [0.05, 0.3, 0.75, 1.4], [false, true])
    func theFlatRingShowsTheLevel(progress: Double, night: Bool) throws {
        // Une taille que rien d'autre ne dessine : la matière n'est pas prête au premier rendu.
        let side = 290.0 + progress * 10 + (night ? 1 : 0), middle = side / 2 + 24
        let ring = Self.onCard(Self.ring(progress, text: ""), night: night, side: side)
        let name = "plat-\(Int(progress * 100))-\(night ? "nuit" : "jour")"
        let flat = try ScreenPixels(ring, dark: night, felt: false, png: name), felt = try ScreenPixels(ring, dark: night, png: name + "-matiere")
        // Des moyennes sur 4 points : un brin seul n'est pas un écart.
        func mean(_ image: ScreenPixels, _ x: CGFloat, _ y: CGFloat) -> SIMD4<Int> {
            let spots = [-2, -1, 0, 1, 2].flatMap { dx in [-2, -1, 0, 1, 2].map { image.color(x + dx, y + $0) } }
            return spots.reduce(.zero, &+) / 25
        }
        func gap(_ x: CGFloat, _ y: CGFloat) -> Int { ScreenPixels.gap(mean(flat, x, y), mean(felt, x, y)) }
        let size = FeltRingSize(diameter: side)
        // Le premier rendu est bien l'aplat : une seule couleur le long du rail ou du boudin.
        let line = Set(stride(from: 2.0, to: 14, by: 0.5).map { degrees in
            flat.color(middle + sin(degrees * .pi / 180) * size.radius, middle - cos(degrees * .pi / 180) * size.radius)
        })
        #expect(line.count == 1, "\(line)")
        for degrees in stride(from: 1.0, to: 360, by: 7) {
            // Le bout rond, à un degré près, n'a pas à tomber juste.
            guard abs(degrees - (progress - (progress > 1 ? 1 : 0)) * 360) > 8 else { continue }
            let angle = degrees * .pi / 180, reach = size.radius + size.thickness * 0.2
            #expect(gap(middle + sin(angle) * reach, middle - cos(angle) * reach) < 60, "\(degrees)°")
        }
        #expect(gap(middle, middle + size.holeRadius * 0.85) < 40)
        #expect(gap(middle, middle - size.holeRadius * 0.85) < 40)
    }

    /// Rien au centre du rail à 0, et une image par taille et par couleur, pas une par appel.
    @Test func theImagesAreDrawnOnce() {
        func roll(_ tone: FeltTone, _ size: FeltRingSize = FeltRingTests.size) -> CGImage? { FeltRingMaterial.roll(size, tone: tone, scale: 2, atOnce: true)?.ring }
        #expect(roll(0x2982DC) != nil)
        let kept = roll(0x2982DC)
        #expect(kept === roll(0x2982DC))
        #expect(kept !== roll(0x1C67D0))
        #expect(kept !== roll(0x2982DC, FeltRingSize(diameter: 180, thickness: 12)))
        #expect(kept === roll(0x2982DC))
        #expect(FeltRingSize.drawn(for: 41, scale: 3) == FeltRingSize.drawn(for: 43.7, scale: 3))
        #expect(FeltRingSize.drawn(for: 301.5, scale: 2).diameter == 301.5)
    }

    // MARK: - La planche (TEST_RUNNER_HB_CARDS_DIR)

    @Test(.enabled(if: ProcessInfo.processInfo.environment["HB_CARDS_DIR"] != nil), arguments: [false, true])
    func theBoard(night: Bool) throws {
        let states = [0, 0.05, 0.3, 0.55, 0.75, 1, 1.3]
        let board = VStack(spacing: 0) {
            ForEach(RingTheme.allCases, id: \.self) { theme in
                HStack(spacing: 0) {
                    ForEach(states, id: \.self) { Self.onCard(Self.ring($0, theme: theme, pace: 0.24), night: night, side: 301.5) }
                }
            }
        }
        _ = try ScreenPixels(board, dark: night, png: "planche-\(night ? "nuit" : "jour")")
        for side in [36.0, 60, 84, 180, 312] {
            _ = try ScreenPixels(Self.onCard(Self.ring(0.75, pace: 0.24, text: side < 180 ? "" : nil), night: night, side: side), dark: night, scale: 3,
                                 png: "taille-\(Int(side))-\(night ? "nuit" : "jour")")
        }
        let tilted = HStack(spacing: 0) {
            ForEach([0.45, 0.55, 0.6], id: \.self) { progress in
                ForEach([-0.6, 0, 0.6], id: \.self) { Self.onCard(Self.ring(progress, tilt: $0, energy: $0 == 0 ? 2.5 : 1), night: night) }
            }
        }
        _ = try ScreenPixels(tilted, dark: night, png: "penche-\(night ? "nuit" : "jour")")
        // Le premier rendu des images de l'iPhone, une taille jamais vue.
        let phone = FeltRingSize(diameter: 303), palette = FeltPalette.of(night ? .dark : .light), felt = palette.ringTones(for: .ocean, isGoalReached: false)
        let time = ContinuousClock().measure {
            _ = FeltRingMaterial.rail(phone, tone: palette.rail, thread: palette.railStitch, scale: 3, atOnce: true)
            _ = FeltRingMaterial.roll(phone, tone: felt.tube, scale: 3, atOnce: true)
            _ = FeltRingMaterial.shadow(phone, atOnce: true)
            _ = FeltRingMaterial.hole(phone, tone: palette.hole, isPlain: false, scale: 3, atOnce: true)
            _ = FeltRingMaterial.button(phone, palette: palette, scale: 3, atOnce: true)
        }
        if let folder = ProcessInfo.processInfo.environment["HB_CARDS_DIR"] {
            try "\(time)".write(toFile: "\(folder)/premier-rendu-\(night ? "nuit" : "jour").txt", atomically: true, encoding: .utf8)
        }
        // Le trait du popover du Mac (tâche 6), sans eau.
        let mac = FeltRingSize(diameter: 192, thickness: 12), tones = FeltPalette.of(night ? .dark : .light).ringTones(for: .ocean, isGoalReached: false)
        _ = try ScreenPixels(Self.onCard(ZStack { FeltRail(size: mac); FeltTube(progress: 0.62, tones: tones, size: mac); FeltPaceButton(fraction: 0.5, size: mac) },
                                         night: night, side: 192), dark: night, png: "mac-\(night ? "nuit" : "jour")")
    }
}

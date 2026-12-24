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

    /// Dans le verre de « Cul sec », bien plus haut que large, l'eau descend jusqu'au fond, penchée ou non.
    @Test func theWaterReachesTheBottomOfTheGlass() throws {
        for tilt in Self.tilts {
            let waves = RingWaves(glassWidth: 240, height: 430, tilt: tilt, phase: 0, swell: 1)
            let front = waves.under(try #require(waves.waves.last)).applying(CGAffineTransform(rotationAngle: tilt))
            for x in [-110.0, 0, 110] { #expect(front.contains(CGPoint(x: x, y: 425)), "\(x), penché de \(tilt)") }
        }
    }

    // MARK: - Le pourcentage

    /// De jour, chaque point du chiffre est écrit une fois, d'une couleur qui se lit sur ce qu'il a
    /// dessous : 3 au moins, le seuil des gros chiffres, pour les cinq anneaux.
    @Test(arguments: RingTheme.allCases)
    func everyPointOfThePercentReads(theme: RingTheme) {
        let palette = FeltPalette.day, ring = palette.ringFelt(for: theme), rect = CGRect(x: 0, y: 0, width: 312, height: 312)
        for progress in Self.states {
            let tones = progress >= 1 ? ring.goal : ring.water, isInkOnWater = tones.number == palette.ink
            for tilt in Self.tilts {
                for (phase, energy) in [(0.0, 1.0), (2.3, 1), (4.1, 2.5), (7.7, 2.5)] {
                    let waves = RingWaves(state: Self.state(progress, tilt: tilt, phase: phase, energy: energy), size: Self.size)
                    let dark = RingPercentZone(waves: waves, isInk: true, isInkOnWater: isInkOnWater).path(in: rect)
                    let light = RingPercentZone(waves: waves, isInk: false, isInkOnWater: isInkOnWater).path(in: rect)
                    for x in stride(from: -72.0, through: 72, by: 6) {
                        for y in stride(from: -23.5, through: 23.5, by: 4) {
                            let point = CGPoint(x: 156 + x, y: 156 + y), isInk = dark.contains(point)
                            // À la crête même, l'arrondi du tracé peut hésiter : on regarde à un point près.
                            let grounds = [-1.0, 1].map { waves.ground(x: x, y: y + $0) }
                            guard grounds[0] == grounds[1] else { continue }
                            #expect(isInk != light.contains(point), "\(progress) \(tilt) \(x) \(y)")
                            let ground: FeltTone = if case .wave(let index) = grounds[0] { tones.waves[index] } else { palette.hole }
                            let contrast = (isInk ? palette.ink : palette.onWater).contrast(with: ground)
                            #expect(contrast >= 3, "\(theme), \(progress), \(tilt) : \(contrast)")
                        }
                    }
                }
            }
        }
    }

    private static func ring(_ progress: Double, theme: RingTheme = .ocean, tilt: Double = 0, phase: Double = 0, energy: Double = 1,
                             pace: Double? = nil, text: String? = nil, bounds: ClosedRange<Double>? = nil) -> FeltWaterRing {
        var state = state(progress, tilt: tilt, phase: phase, energy: energy)
        state.paceFraction = pace
        return FeltWaterRing(state: state, theme: theme, fixedPercentText: text, percentBounds: bounds, accessibilityLabel: "") {
            .system(size: $0, weight: .heavy, design: .rounded)
        }
    }

    private static func onCard(_ view: some View, night: Bool, side: CGFloat = 312) -> some View {
        view.frame(width: side, height: side).padding(24).background(Color(FeltPalette.of(night ? .dark : .light).card))
    }

    /// Une eau : son niveau, son inclinaison, et le moment de ses vagues ; à 2,5, une forte secousse.
    private struct Water { let progress, tilt, phase, energy: Double }

    private static func waters(_ theme: RingTheme) -> [Water] {
        (theme == .ocean ? states : [0.45, 0.55, 0.6, 1]).flatMap { progress in
            [0, -SloshPhysics.maxAngle, SloshPhysics.maxAngle].map { Water(progress: progress, tilt: $0, phase: 0, energy: 1) }
                + (progress < 0.4 ? [] : [Water(progress: progress, tilt: 0.12, phase: 2.3, energy: 1),
                                          Water(progress: progress, tilt: -0.3, phase: 4.1, energy: 2.5),
                                          Water(progress: progress, tilt: 0, phase: 7.7, energy: 2.5)])
        }
    }

    private static func tone(_ pixels: [SIMD4<Int>]) -> FeltTone {
        let sum = pixels.reduce(.zero, &+), count = Double(pixels.count)
        return FeltTone([sum.x, sum.y, sum.z].reduce(UInt32(0)) { $0 << 8 | UInt32((Double($1) / count).rounded()) })
    }

    private static func isFull(_ pixel: SIMD4<Int>, _ tone: FeltTone) -> Bool {
        ScreenPixels.gap(pixel, SIMD4(Int(tone.hex >> 16 & 255), Int(tone.hex >> 8 & 255), Int(tone.hex & 255), 255)) <= 2
    }

    private static func write(_ measures: [String], _ name: String) throws {
        guard let folder = ProcessInfo.processInfo.environment["HB_CARDS_DIR"] else { return }
        try measures.joined(separator: "\n").write(toFile: "\(folder)/\(name).txt", atomically: true, encoding: .utf8)
    }

    /// De jour, relu à l'image : le chiffre comparé à l'anneau sans chiffre, trame, ombres,
    /// couture et brins compris. On garde les pixels pleins du chiffre, par carrés de 3 points.
    @Test(arguments: RingTheme.allCases)
    func thePercentReadsOnThePixels(theme: RingTheme) throws {
        var measures: [String] = []
        for water in Self.waters(theme) {
            func shot(_ text: String?) throws -> ScreenPixels {
                try ScreenPixels(Self.onCard(Self.ring(water.progress, theme: theme, tilt: water.tilt, phase: water.phase, energy: water.energy, text: text),
                                             night: false), dark: false)
            }
            // Des espaces à la place du chiffre : la couture lui laisse sa place.
            let text = try shot(nil), bare = try shot(String(repeating: "\u{2007}", count: Self.state(water.progress).percentText(within: nil).count))
            var worst = 21.0, count = 0
            for x in stride(from: 90.0, to: 270, by: 3) {
                for y in stride(from: 140.0, to: 220, by: 3) {
                    let spots = [0, 0.5, 1, 1.5, 2, 2.5].flatMap { dx in [0, 0.5, 1, 1.5, 2, 2.5].map { (x + dx, y + $0) } }
                    let glyph = spots.map { text.color($0.0, $0.1) }
                    guard [FeltPalette.day.ink, FeltPalette.day.onWater].contains(where: { ink in glyph.allSatisfy { Self.isFull($0, ink) } }) else { continue }
                    count += 1
                    worst = min(worst, Self.tone(glyph).contrast(with: Self.tone(spots.map { bare.color($0.0, $0.1) })))
                }
            }
            #expect(count > 100, "\(theme) \(water) : chiffre introuvable")
            #expect(worst >= 3, "\(theme), \(water) : \(worst)")
            measures.append("\(water) \((worst * 100).rounded() / 100)")
        }
        try Self.write(measures, "contraste-\(theme)-jour")
    }

    /// La nuit, un seul crème, et tout autour de lui un liseré sombre : 3 au moins, sur le trou
    /// comme sur la vague la plus claire. On suit chaque bord du chiffre, dans quatre directions.
    @Test(arguments: RingTheme.allCases)
    func atNightThePercentIsOutlined(theme: RingTheme) throws {
        let cream = FeltPalette.night.onWater
        var measures: [String] = []
        for water in Self.waters(theme) {
            let ring = Self.ring(water.progress, theme: theme, tilt: water.tilt, phase: water.phase, energy: water.energy)
            let image = try ScreenPixels(Self.onCard(ring, night: true), dark: true)
            var worst = 21.0, edges = 0
            for x in stride(from: 90.0, to: 270, by: 1) {
                for y in stride(from: 140.0, to: 220, by: 1) where Self.isFull(image.color(x, y), cream) {
                    #expect(!Self.isFull(image.color(x, y), FeltPalette.day.ink))
                    for (dx, dy) in [(1.0, 0.0), (-1, 0), (0, 1), (0, -1)] {
                        // Un bord : à un point de là, plus du tout crème. Le liseré est dans les deux points qui suivent.
                        let beyond = stride(from: 0.5, through: 2.5, by: 0.5).map { image.color(x + dx * $0, y + dy * $0) }
                        // Un creux où le crème reprend aussitôt (la barre du %) n'est pas un bord.
                        guard ScreenPixels.gap(beyond[1], image.color(x, y)) > 60, !beyond.contains(where: { Self.isFull($0, cream) }) else { continue }
                        edges += 1
                        worst = min(worst, beyond.map { Self.tone([$0]).contrast(with: cream) }.max() ?? 0)
                    }
                }
            }
            #expect(edges > 200, "\(theme) \(water) : chiffre introuvable")
            #expect(worst >= 4.5, "\(theme), \(water) : \(worst)")
            measures.append("\(water) \((worst * 100).rounded() / 100)")
        }
        try Self.write(measures, "lisere-\(theme)-nuit")
    }

    /// Le boudin couvre le rail jusqu'à la progression, bout rond compris, et rien au-delà ; au-dessus
    /// de 100 %, le second tour, plus foncé, le recouvre à son tour. À 100 % pile, rien de foncé à midi.
    @Test(arguments: [0, 0.05, 0.3, 0.5, 0.75, 0.97, 0.999, 1, 1.0005, 1.3, 2], [RingTheme.ocean, .coral])
    func theTubeStopsAtTheProgress(progress: Double, theme: RingTheme) throws {
        let image = try ScreenPixels(Self.onCard(Self.ring(progress, theme: theme), night: false), dark: false)
        // En travers du trait, sans ses bords assombris : la couture du rail est au milieu.
        func color(_ image: ScreenPixels, _ degrees: Double) -> SIMD4<Int> {
            let angle = degrees * .pi / 180, spots = stride(from: 137.0, through: 149, by: 0.5).filter { abs($0 - 143) > 2.5 }
                .map { image.color(180 + sin(angle) * $0, 180 - cos(angle) * $0) }
            return spots.reduce(.zero, &+) / spots.count
        }
        /// Un tour entier de cette couleur, seul sur la carte : ce à quoi on compare.
        func whole(_ tone: FeltTone, _ tones: RingFelt.Tones) throws -> SIMD4<Int> {
            let single = RingFelt.Tones(tube: tone, secondLap: tone, waves: tones.waves, number: tones.number, edge: tones.edge)
            return color(try ScreenPixels(Self.onCard(FeltTube(progress: 1, tones: single, size: Self.size), night: false), dark: false), 180)
        }
        enum Seen: CaseIterable { case rail, tube, secondLap }
        let tones = FeltPalette.day.ringTones(for: theme, isGoalReached: progress >= 1)
        let models = [Seen.rail: color(try ScreenPixels(Self.onCard(FeltRail(size: Self.size), night: false), dark: false), 180),
                      .tube: try whole(tones.tube, tones), .secondLap: try whole(tones.secondLap, tones)]
        func seen(_ degrees: Double) -> Seen? {
            let here = color(image, degrees)
            return Seen.allCases.min { a, b in ScreenPixels.gap(here, models[a] ?? .zero) < ScreenPixels.gap(here, models[b] ?? .zero) }
        }
        let end = min(progress, 1) * 360, second = (progress - 1) * 360
        for degrees in stride(from: 0.0, to: 360, by: 2) {
            // Le bout rond dépasse de six degrés, son ombre d'un de plus.
            if progress > 1.001, degrees <= second {
                #expect(seen(degrees) == .secondLap, "\(degrees)")
            } else if progress > 1.001 {
                if degrees > second + 9, degrees < 351 { #expect(seen(degrees) == .tube, "\(degrees)") }
            } else if progress > 0, degrees <= end {
                // Le tour se referme : l'ombre du bout tombe sur le départ (vérifié à part, plus bas).
                if progress < 0.9 || degrees > 7 { #expect(seen(degrees) == .tube, "\(degrees)") }
            } else if degrees > end + 7, degrees < 353 || progress == 0 {
                #expect(seen(degrees) == .rail, "\(degrees)")
            }
        }
    }

    /// Le ressort dépasse 100 % d'un rien : pas de point foncé à midi, comme à 100 % pile.
    @Test func justPastTheGoalNoonStaysClear() throws {
        let (at, past) = try (ScreenPixels(Self.onCard(Self.ring(1, text: ""), night: false), dark: false),
                              ScreenPixels(Self.onCard(Self.ring(1.0009, text: ""), night: false), dark: false))
        for degrees in stride(from: -8.0, through: 8, by: 0.5) {
            let angle = degrees * .pi / 180, (x, y) = (180 + sin(angle) * 143, 180 - cos(angle) * 143)
            #expect(ScreenPixels.gap(at.color(x, y), past.color(x, y)) < 40, "\(degrees)")
        }
    }

    /// Le vrai ressort, de 90 à 100 % : au plus haut de son dépassement, l'image est celle de 100 %.
    /// Parti pour 105 %, le second tour est là.
    @Test func theSpringShowsNoSecondLapAtTheGoal() throws {
        let source = try String(contentsOf: SourceCatalog.root.appendingPathComponent("HydroBarBrand/BrandPalette.swift"), encoding: .utf8)
        let cut = try #require(try /springy = Animation\.spring\(response: ([\d.]+), dampingFraction: ([\d.]+)\)/.firstMatch(in: source))
        let spring = Spring(response: try #require(Double(cut.1)), dampingRatio: try #require(Double(cut.2)))
        let peak = 0.9 + (stride(from: 0.0, to: 2, by: 0.005).map { spring.value(target: 0.1, time: $0) }.max() ?? 0)
        #expect(peak > 1.001, "\(peak) : assez pour montrer le second tour")
        func shot(_ progress: Double, to arrival: Double) throws -> ScreenPixels {
            try ScreenPixels(Self.onCard(Self.ring(progress, text: "", bounds: -.infinity...arrival), night: false), dark: false)
        }
        let (at, past, beyond) = try (shot(1, to: 1), shot(peak, to: 1), shot(peak, to: 1.05))
        var (gap, lap) = (0, 0)
        for degrees in stride(from: -8.0, through: 8, by: 0.5) {
            for radius in [136.0, 143, 150] {
                let angle = degrees * .pi / 180, (x, y) = (180 + sin(angle) * radius, 180 - cos(angle) * radius)
                gap = max(gap, ScreenPixels.gap(at.color(x, y), past.color(x, y)))
                lap = max(lap, ScreenPixels.gap(at.color(x, y), beyond.color(x, y)))
            }
        }
        #expect(gap == 0, "\(gap)")
        #expect(lap > 60, "\(lap)")
    }

    /// Un seul grand anneau dans la réserve : ni l'autre taille, ni l'autre apparence, ni l'autre couleur.
    @Test func onlyOneLargeRingIsKept() {
        // Des tailles que rien d'autre ne dessine.
        let (old, new) = (FeltRingSize(diameter: 333), FeltRingSize(diameter: 335)), (day, night) = (FeltPalette.day, FeltPalette.night)
        func rail(_ size: FeltRingSize, _ palette: FeltPalette) -> ObjectIdentifier? {
            autoreleasepool {
                FeltRingMaterial.rail(size, tone: palette.rail, thread: palette.railStitch, scale: 2, atOnce: true).map(ObjectIdentifier.init)
            }
        }
        func isKept(_ size: FeltRingSize, _ palette: FeltPalette) -> Bool {
            FeltReserve.shared.images(.ring(.rail(thread: palette.railStitch.hex), size, tone: palette.rail.hex, scale: 2)) { throw FeltDrawingError() } != nil
        }
        _ = (rail(old, day), rail(new, day), rail(new, night))
        FeltRingMaterial.keepOnly(new, night, .ocean)
        #expect(isKept(new, night))
        #expect(!isKept(new, day))
        #expect(!isKept(old, day))
    }

    /// À 0, le boudin ne laisse rien, pas même un point à midi.
    @Test func withoutProgressThereIsNoTube() throws {
        let tones = FeltPalette.day.ringTones(for: .ocean, isGoalReached: false)
        #expect(try ScreenPixels(FeltTube(progress: 0, tones: tones, size: Self.size)).lastInkedColumn == nil)
        #expect(try ScreenPixels(FeltTube(progress: 0.01, tones: tones, size: Self.size)).lastInkedColumn != nil)
    }

    /// Préparé d'avance, l'objectif passé en un verre montre sa matière dès la première image, second
    /// tour et eau compris : jamais d'aplat.
    @Test(arguments: [RingTheme.lagoon, .coral])
    func thePreparedGoalHasNoFlat(theme: RingTheme) async throws {
        // Une taille que rien d'autre ne dessine.
        let side = theme == .coral ? 271.0 : 273, size = FeltRingSize(diameter: side), tones = FeltPalette.day.ringTones(for: theme, isGoalReached: true)
        let ready = Self.onCard(Self.ring(1.4, theme: theme, text: ""), night: false, side: side)
        // Les autres tests, entre deux attentes, remplissent la même réserve : on redemande jusqu'à tout avoir.
        for _ in 0..<400 {
            FeltRingMaterial.prepare(tones, size, isPlain: false, scale: 2)
            guard FeltReserve.shared.isDrawing else { break }
            try await Task.sleep(for: .milliseconds(10))
        }
        // Ce qui est à l'écran avant le passage : le rail, le trou et l'ombre.
        _ = try ScreenPixels(Self.onCard(Self.ring(0.9, theme: theme, text: ""), night: false, side: side), dark: false)
        let first = try ScreenPixels(ready, dark: false, felt: false, png: "pret-\(theme)"), felt = try ScreenPixels(ready, dark: false)
        var gap = 0
        for x in stride(from: 24.0, to: side + 24, by: 3) {
            for y in stride(from: 24.0, to: side + 24, by: 3) { gap = max(gap, ScreenPixels.gap(first.color(x, y), felt.color(x, y))) }
        }
        #expect(gap <= 1, "\(gap)")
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

    /// Une image par taille et par couleur, pas une par appel.
    @Test func theImagesAreDrawnOnce() {
        func roll(_ tone: FeltTone, _ size: FeltRingSize = FeltRingTests.size) -> CGImage? {
            FeltRingMaterial.roll(size, tone: tone, edge: nil, scale: 2, atOnce: true)?.ring
        }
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
        let phone = FeltRingSize(diameter: 303), palette = FeltPalette.of(night ? .dark : .light)
        let felt = palette.ringTones(for: .ocean, isGoalReached: false)
        let time = ContinuousClock().measure {
            _ = FeltRingMaterial.rail(phone, tone: palette.rail, thread: palette.railStitch, scale: 3, atOnce: true)
            _ = FeltRingMaterial.roll(phone, tone: felt.tube, edge: nil, scale: 3, atOnce: true)
            _ = FeltRingMaterial.shadow(phone, atOnce: true)
            _ = FeltRingMaterial.hole(phone, tone: palette.hole, isPlain: false, scale: 3, atOnce: true)
            _ = FeltRingMaterial.button(phone, palette: palette, scale: 3, atOnce: true)
        }
        if let folder = ProcessInfo.processInfo.environment["HB_CARDS_DIR"] {
            try "\(time)".write(toFile: "\(folder)/premier-rendu-\(night ? "nuit" : "jour").txt", atomically: true, encoding: .utf8)
        }
        // Le trait du popover du Mac (tâche 6), sans eau.
        let mac = FeltRingSize(diameter: 192, thickness: 12)
        let ring = ZStack {
            FeltRail(size: mac)
            FeltTube(progress: 0.62, tones: felt, size: mac)
            FeltPaceButton(fraction: 0.5, size: mac)
        }
        _ = try ScreenPixels(Self.onCard(ring, night: night, side: 192), dark: night, png: "mac-\(night ? "nuit" : "jour")")
    }
}

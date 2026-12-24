//
//  FeltRingView.swift
//  HydroBarUI
//
//  L'anneau du thème Feutrine (spec 2026-12-24 § 3) : un rail cousu, un boudin
//  qui le recouvre, un bouton pour l'allure et, dans le trou, trois vagues
//  découpées. Mêmes entrées que l'anneau du Verre (`WaterRingState`) : l'appelant
//  anime, la vue affiche. `FeltRail`, `FeltTube` et `FeltPaceButton` servent aussi
//  sans l'eau, avec un autre trait : l'anneau du popover du Mac.
//

import SwiftUI

extension FeltPalette {
    /// Chaque teinte d'anneau, calculée une fois : l'anneau la relit à chaque image.
    private static let rings: [Bool: [RingTheme: RingFelt]] = Dictionary(uniqueKeysWithValues: [FeltPalette.day, .night].map { palette in
        (palette.isNight, Dictionary(uniqueKeysWithValues: RingTheme.allCases.map { ($0, palette.ringFelt(for: $0)) }))
    })

    func ringTones(for theme: RingTheme, isGoalReached: Bool) -> RingFelt.Tones {
        let felt = Self.rings[isNight]?[theme] ?? ringFelt(for: theme)
        return isGoalReached ? felt.goal : felt.water
    }
}

/// Une image de l'anneau, débord compris, posée sur son cadre ; en attendant, l'aplat.
private struct RingImage<Flat: View>: View {
    let image: CGImage?
    let size: FeltRingSize
    @ViewBuilder let flat: Flat

    var body: some View {
        FeltArrival(isReady: image != nil) {
            if let image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .frame(width: size.diameter + 2 * size.bleed, height: size.diameter + 2 * size.bleed)
            }
        } flat: { flat }
            .frame(width: size.diameter, height: size.diameter)
    }
}

/// Le rail et sa couture, tout autour.
struct FeltRail: View {
    let size: FeltRingSize
    @Environment(\.colorScheme) private var scheme
    @Environment(\.displayScale) private var scale
    @Environment(\.drawsFeltAtOnce) private var atOnce

    var body: some View {
        let palette = FeltPalette.of(scheme)
        RingImage(image: FeltRingMaterial.rail(size, tone: palette.rail, thread: palette.railStitch, scale: scale, atOnce: atOnce), size: size) {
            Circle().strokeBorder(Color(palette.rail), lineWidth: size.thickness)
        }
    }
}

/// Le boudin, de midi à la progression, et le second tour plus foncé par-dessus.
/// La matière est une image entière ; seule sa découpe suit la progression.
struct FeltTube: View, Animatable {
    /// 0 à 2 : au-delà de 1, le second tour.
    var progress: Double
    let tones: RingFelt.Tones
    let size: FeltRingSize

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let laps = RingFill.arcFractions(progress: progress)
        ZStack {
            // À 0, les deux bouts feraient un point : rien.
            if laps.first > 0.001 { FeltLap(fraction: laps.first, tone: tones.tube, edge: tones.edge, size: size) }
            if laps.second > 0.001 { FeltLap(fraction: laps.second, tone: tones.secondLap, edge: tones.edge, size: size) }
        }
        .frame(width: size.diameter, height: size.diameter)
        .allowsHitTesting(false)
    }
}

/// Un tour : un arc en aplat, au bon niveau dès la première image, puis le boudin.
private struct FeltLap: View {
    let fraction: Double
    let tone: FeltTone
    let edge: FeltTone?
    let size: FeltRingSize
    @Environment(\.displayScale) private var scale
    @Environment(\.drawsFeltAtOnce) private var atOnce

    var body: some View {
        let roll = FeltRingMaterial.roll(size, tone: tone, edge: edge, scale: scale, atOnce: atOnce)
        let shadow = FeltRingMaterial.shadow(size, atOnce: atOnce)
        FeltArrival(isReady: roll != nil && shadow != nil) {
            if let roll, let shadow {
                Canvas { context, canvas in
                    context.translateBy(x: canvas.width / 2, y: canvas.height / 2)
                    Lap(roll: roll, shadow: shadow, size: size, fraction: fraction).draw(in: context)
                }
                .frame(width: size.diameter + 2 * size.bleed, height: size.diameter + 2 * size.bleed)
            }
        } flat: {
            ZStack {
                if let edge { arc(edge, width: size.thickness) }
                arc(tone, width: size.thickness - (edge == nil ? 0 : 2 * FeltRingMaterial.hem(size)))
            }
        }
        .frame(width: size.diameter, height: size.diameter)
    }

    private func arc(_ tone: FeltTone, width: CGFloat) -> some View {
        Circle()
            .trim(from: 0, to: fraction)
            .stroke(Color(tone), style: StrokeStyle(lineWidth: width, lineCap: .round))
            .rotationEffect(.degrees(-90))
            .frame(width: 2 * size.radius, height: 2 * size.radius)
    }

    /// L'anneau entier découpé en part de tarte, et un bout rond à chaque extrémité.
    @MainActor private struct Lap {
        let roll, shadow: FeltRingMaterial.Roll
        let size: FeltRingSize
        let fraction: Double

        private static let noon = -Double.pi / 2
        private var end: Double { Self.noon + 2 * .pi * fraction }
        /// Ce que chaque bout recouvre : la moitié du boudin, s'il est très court.
        private var tail: Double { min(FeltRingMaterial.capTail(size), .pi * fraction * size.radius) }

        func draw(in context: GraphicsContext) {
            var below = context
            below.translateBy(x: 0, y: 4 * size.unit)
            body(shadow, in: below, overlap: 0)
            cap(shadow, isEnd: false, in: below, overlap: 0)
            cap(shadow, isEnd: true, in: below, overlap: 0)

            cap(roll, isEnd: false, in: context, overlap: 0.4)
            body(roll, in: context, overlap: 0.4)
            if fraction > 0.9 {
                // Le tour se referme : le bout fait de l'ombre sur le départ.
                var start = context
                start.clip(to: startPiece)
                start.translateBy(x: 0, y: 4 * size.unit)
                cap(shadow, isEnd: true, in: start, overlap: 0)
            }
            cap(roll, isEnd: true, in: context, overlap: 0.4)
        }

        /// Le corps, sans la part que les bouts recouvrent.
        private func body(_ roll: FeltRingMaterial.Roll, in context: GraphicsContext, overlap: Double) {
            let back = tail - overlap
            guard .pi * fraction * size.radius > back else { return }
            // Coupé le long du même trait que les bouts : un rayon laisserait un jour entre les deux ombres.
            let reach = size.thickness / 2 + size.bleed
            let (outer, inner) = (hypot(size.radius + reach, back), hypot(size.radius - reach, back))
            let (wide, narrow) = (atan2(back, size.radius + reach), atan2(back, size.radius - reach))
            var context = context
            context.clip(to: Path { path in
                path.addArc(center: .zero, radius: outer, startAngle: .radians(Self.noon + wide), endAngle: .radians(end - wide), clockwise: false)
                path.addArc(center: .zero, radius: inner, startAngle: .radians(end - narrow), endAngle: .radians(Self.noon + narrow), clockwise: true)
                path.closeSubpath()
            })
            let side = size.diameter / 2 + size.bleed
            context.draw(Image(decorative: roll.ring, scale: 1), in: CGRect(x: -side, y: -side, width: 2 * side, height: 2 * side))
        }

        private func cap(_ roll: FeltRingMaterial.Roll, isEnd: Bool, in context: GraphicsContext, overlap: Double) {
            let angle = isEnd ? end : Self.noon
            var context = context
            context.translateBy(x: cos(angle) * size.radius, y: sin(angle) * size.radius)
            context.rotate(by: .radians(angle + (isEnd ? .pi / 2 : -.pi / 2)))
            // Retourné au départ : la lumière reste du côté du dehors.
            if !isEnd { context.scaleBy(x: 1, y: -1) }
            let frame = FeltRingMaterial.capFrame(size)
            context.clip(to: Path(CGRect(x: -tail - overlap, y: frame.minY, width: tail + overlap + frame.maxX, height: frame.height)))
            context.draw(Image(decorative: roll.cap, scale: 1), in: frame)
        }

        private var startPiece: Path {
            Path { path in
                let half = size.thickness / 2
                path.addEllipse(in: CGRect(x: -half, y: -size.radius - half, width: size.thickness, height: size.thickness))
                path.addArc(center: .zero, radius: size.radius + half, startAngle: .radians(Self.noon), endAngle: .radians(Self.noon + 1), clockwise: false)
                path.addArc(center: .zero, radius: size.radius - half, startAngle: .radians(Self.noon + 1), endAngle: .radians(Self.noon), clockwise: true)
                path.closeSubpath()
            }
        }
    }
}

/// « Où devrais-je en être à cette heure-ci ? » : un bouton à quatre trous, toujours droit.
struct FeltPaceButton: View, Animatable {
    var fraction: Double
    let size: FeltRingSize
    @Environment(\.colorScheme) private var scheme
    @Environment(\.displayScale) private var scale
    @Environment(\.drawsFeltAtOnce) private var atOnce

    var animatableData: Double {
        get { fraction }
        set { fraction = newValue }
    }

    var body: some View {
        let side = FeltRingMaterial.buttonSide(size), angle = min(max(fraction, 0), 1) * 2 * .pi
        let palette = FeltPalette.of(scheme), image = FeltRingMaterial.button(size, palette: palette, scale: scale, atOnce: atOnce)
        FeltArrival(isReady: image != nil) {
            if let image { Image(decorative: image, scale: 1).resizable() }
        } flat: {
            Circle().fill(Color(palette.pace))
                .overlay { Circle().strokeBorder(Color(palette.paceHoles), lineWidth: 0.8 * size.unit) }
                .frame(width: 18 * size.unit, height: 18 * size.unit)
        }
            .frame(width: side, height: side)
            .offset(x: sin(angle) * size.radius, y: -cos(angle) * size.radius)
    }
}

// MARK: - L'eau

/// Le trou et ses trois vagues. Seules les vagues sont redessinées quand l'eau bouge.
private struct FeltRingWater: View {
    let state: WaterRingState
    let waves: RingWaves
    let tones: RingFelt.Tones
    let size: FeltRingSize
    /// La place du pourcentage : la couture, claire elle aussi, passe dessous.
    let number: CGSize
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.displayScale) private var scale
    @Environment(\.drawsFeltAtOnce) private var atOnce

    var body: some View {
        let radius = size.holeRadius, tone = FeltPalette.of(scheme).hole
        ZStack {
            RingImage(image: FeltRingMaterial.hole(size, tone: tone, isPlain: contrast == .increased, scale: scale, atOnce: atOnce), size: size) {
                Circle().fill(Color(tone)).frame(width: 2 * radius, height: 2 * radius)
            }
            surface
                .frame(width: 2 * radius - 2, height: 2 * radius - 2)
                .clipShape(Circle())
            HoleShade(radius: radius)
        }
    }

    private var surface: some View {
        let cloths = waves.waves.isEmpty ? [] : tones.waves.map {
            FeltMaterial.cloth($0, grain: FeltRingMaterial.waterGrain(isPlain: contrast == .increased), scale: scale, atOnce: atOnce)
        }
        let thread = Color(tones.edge ?? FeltPalette.of(scheme).actionStitch)
        return Canvas { context, canvas in
            context.translateBy(x: canvas.width / 2, y: canvas.height / 2)
            context.rotate(by: .radians(waves.tilt))
            for (rank, wave) in waves.waves.enumerated() where wave.top < waves.radius + 12 {
                let crest = Path { $0.addLines(waves.crest(wave)) }
                shade(crest, in: context)
                let cloth = cloths[rank].map {
                    GraphicsContext.Shading.tiledImage(Image(decorative: $0, scale: scale), origin: CGPoint(x: -wave.travel, y: 0))
                }
                context.fill(waves.under(wave), with: cloth ?? .color(Color(tones.waves[rank])))
                if size.isSewn { fray(wave, tone: tones.waves[rank], in: context) }
                if rank == 1, size.isSewn {
                    var seam = context
                    seam.clip(to: outsideTheNumber, style: FillStyle(eoFill: true))
                    sew(wave, thread: thread, in: seam)
                }
            }
            if state.bubbles, let water = waves.waves.first { bubbles(above: water, in: context) }
        }
    }

    /// Le pourcentage reste droit quand l'eau penche.
    private var outsideTheNumber: Path {
        let turn = CGAffineTransform(rotationAngle: -waves.tilt)
        let whole = CGRect(x: -number.width / 2, y: -number.height / 2, width: number.width, height: number.height)
        return Path { path in
            path.addRect(CGRect(x: -size.diameter, y: -size.diameter, width: 2 * size.diameter, height: 2 * size.diameter))
            if !whole.isEmpty { path.addPath(Path(roundedRect: whole, cornerRadius: min(whole.width, whole.height) * 0.3), transform: turn) }
        }
    }

    /// L'ombre d'une vague sur celle de derrière : quelques traits transparents plutôt qu'un flou par image.
    private func shade(_ crest: Path, in context: GraphicsContext) {
        let unit = size.diameter / 312
        // Sur le miel et l'or, une ombre bleue tournerait à l'olive : elle est brune.
        let tone = tones.edge?.hex ?? 0x050D29
        for (width, opacity) in [(21.0, 0.02), (17, 0.03), (13, 0.045), (9, 0.065), (5.5, 0.08), (2.5, 0.09)] {
            context.stroke(crest, with: .color(Color(FeltTone(tone, alpha: opacity))), lineWidth: width * unit)
        }
    }

    /// Les brins de la crête : ils glissent avec la vague, en deux tracés.
    private func fray(_ wave: RingWaves.Wave, tone: FeltTone, in context: GraphicsContext) {
        let step: CGFloat = 0.55, shift = wave.travel, radius = waves.radius
        var tufts = [Path(), Path()]
        for index in Int(((shift - radius) / step).rounded(.up))...Int((shift + radius) / step) {
            let strand = Strand.all[index & (Strand.all.count - 1)]
            let x = CGFloat(index) * step - shift, y = wave.crest(at: x) + strand.depth
            tufts[index & 1].move(to: CGPoint(x: x, y: y))
            tufts[index & 1].addLine(to: CGPoint(x: x + strand.dx, y: y + strand.dy))
        }
        let style = StrokeStyle(lineWidth: 0.8, lineCap: .round)
        context.stroke(tufts[0], with: .color(Color(tone.mixed(with: 0xFFFFFF, by: 0.07)).opacity(0.65)), style: style)
        context.stroke(tufts[1], with: .color(Color(tone.mixed(with: 0x050D29, by: 0.05)).opacity(0.65)), style: style)
    }

    private struct Strand {
        let depth, dx, dy: CGFloat

        /// Une réserve de 256 brins, tirés une fois.
        static let all: [Strand] = (0..<256).map { index in
            func random(_ rank: UInt32) -> CGFloat { FeltBitmap.chance(UInt32(index) * 8 + rank, 21) }
            let angle = -CGFloat.pi / 2 + (random(0) - 0.5) * 2.7, length = (2.6 + random(1) * random(1) * 5.4) * 0.34
            return Strand(depth: random(2) * 1.2, dx: cos(angle) * length, dy: sin(angle) * length)
        }
    }

    private func sew(_ wave: RingWaves.Wave, thread: Color, in context: GraphicsContext) {
        let unit = size.diameter / 312, width = max(1.9 * unit, 1.2)
        let seam = Path { $0.addLines(waves.crest(wave, lowered: 9 * unit)) }
        let style = { StrokeStyle(lineWidth: $0, lineCap: .round, lineJoin: .round, dash: [7 * unit, 6 * unit], dashPhase: wave.travel) }
        context.stroke(seam.offsetBy(dx: 0, dy: 1.4 * unit), with: .color(Color(FeltTone(0x050D29, alpha: 0.3))), style: style(width + 1))
        context.stroke(seam, with: .color(thread), style: style(width))
    }

    /// Six bulles qui montent du fond, placées selon la phase, comme sous le Verre.
    private func bubbles(above wave: RingWaves.Wave, in context: GraphicsContext) {
        let radius = waves.radius, diameter = size.diameter, depth = radius - wave.bottom
        guard depth > diameter * 0.04 else { return }
        for index in 0..<6 {
            let seed = Double(index)
            let rise = (state.wavePhase * 0.18 + seed * 0.37).truncatingRemainder(dividingBy: 1)
            let side = diameter * CGFloat(0.012 + 0.006 * Double(index % 3))
            let x = radius * CGFloat(-0.55 + 0.22 * seed) + CGFloat(sin(state.wavePhase * 0.9 + seed * 1.7)) * diameter * 0.01
            let y = radius - CGFloat(rise) * depth
            context.fill(Path(ellipseIn: CGRect(x: x - side / 2, y: y - side / 2, width: side, height: side)), with: .color(.white.opacity(0.5)))
        }
    }
}

/// L'ombre que la carte porte sur le trou découpé, un peu plus forte en haut.
private struct HoleShade: View {
    let radius: CGFloat

    var body: some View {
        // Le profil d'un trait de 16 points flouté, sur le bord : celui de la maquette.
        let stops: [Gradient.Stop] = [(0.91, 0), (0.925, 0.004), (0.95, 0.031), (0.963, 0.07), (0.975, 0.126), (0.988, 0.19), (1, 0.25), (1.04, 0.33)]
            .map { .init(color: Color(FeltTone(0x050D29, alpha: $0.1)), location: $0.0 / 1.04) }
        Circle()
            .fill(RadialGradient(stops: stops, center: UnitPoint(x: 0.5, y: 0.5 + 1.0 / 119), startRadius: 0, endRadius: radius * 1.04))
            .frame(width: 2 * radius - 2, height: 2 * radius - 2)
    }
}

/// Épaissit un chiffre de `width` tout autour : quatre copies de lui-même, dans quatre
/// directions, le grossissent en octogone, recentré ensuite. SwiftUI n'a pas de contour de texte.
private struct Dilated: ViewModifier {
    let width: CGFloat
    let tone: FeltTone

    func body(content: Content) -> some View {
        // Les côtés de l'octogone : à `width` du centre.
        let step = width * 2 / (1 + 2.squareRoot()), slant = step / 2.squareRoot()
        content
            .shadow(color: Color(tone), radius: 0, x: step)
            .shadow(color: Color(tone), radius: 0, x: slant, y: slant)
            .shadow(color: Color(tone), radius: 0, y: step)
            .shadow(color: Color(tone), radius: 0, x: -slant, y: slant)
            .offset(x: -step / 2, y: -(step + 2 * slant) / 2)
    }
}

/// L'objectif se prépare au repos, dès le premier affichage : passé en un verre, sa matière est
/// déjà là. Après la première image, pour laisser passer ce qui est à l'écran.
private struct FeltGoalPreparation: ViewModifier {
    let size: FeltRingSize
    let theme: RingTheme
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.displayScale) private var scale
    @Environment(\.drawsFeltAtOnce) private var atOnce

    private struct Need: Equatable {
        let size: FeltRingSize, theme: RingTheme, isNight, isPlain: Bool, scale: CGFloat
        /// La réserve vidée (alerte mémoire), tout est à refaire.
        let emptied: Int
    }

    func body(content: Content) -> some View {
        let need = Need(size: size, theme: theme, isNight: scheme == .dark, isPlain: contrast == .increased, scale: scale,
                        emptied: FeltReserve.shared.emptied)
        content.task(id: need) {
            guard !atOnce, (try? await Task.sleep(for: .seconds(1))) != nil else { return }
            FeltRingMaterial.prepare(FeltPalette.of(scheme).ringTones(for: theme, isGoalReached: true), size, isPlain: need.isPlain, scale: scale)
        }
    }
}

// MARK: - L'anneau entier

struct FeltWaterRing: View, Animatable {
    var state: WaterRingState
    let theme: RingTheme
    /// Le texte du centre ; nil : le pourcentage suit la progression animée.
    var fixedPercentText: String?
    var percentBounds: ClosedRange<Double>?
    let accessibilityLabel: String
    /// La police du pourcentage pour un corps donné : celle du site n'est que sur l'iPhone.
    let font: (CGFloat) -> Font
    @Environment(\.colorScheme) private var scheme
    @Environment(\.displayScale) private var scale
    @Environment(\.drawsFeltAtOnce) private var atOnce
    @ScaledMetric(relativeTo: .largeTitle) private var typeScale: CGFloat = 1

    /// Comme l'anneau du Verre : l'arc, l'eau et le repère bougent ensemble.
    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(state.progress, state.paceFraction ?? 0) }
        set {
            state.progress = newValue.first
            if state.paceFraction != nil { state.paceFraction = newValue.second }
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let diameter = min(proxy.size.width, proxy.size.height)
            if diameter > 0 {
                let size = FeltRingSize.drawn(for: diameter, scale: scale)
                ring(size)
                    .scaleEffect(diameter / size.diameter)
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    private func ring(_ size: FeltRingSize) -> some View {
        let palette = FeltPalette.of(scheme), tones = palette.ringTones(for: theme, isGoalReached: state.isGoalReached)
        let waves = RingWaves(state: state, size: size)
        let text = fixedPercentText ?? state.percentText(within: percentBounds)
        return ZStack {
            FeltRail(size: size)
            FeltRingWater(state: state, waves: waves, tones: tones, size: size, number: room(for: text, size: size))
            // À l'objectif, il change de feutrine avec l'eau, dans la même image : un fondu montrait le rail nu.
            FeltTube(progress: state.progress, tones: tones, size: size)
            if let pace = state.paceFraction { FeltPaceButton(fraction: pace, size: size) }
            percent(text, palette, tones, waves: waves, size: size)
        }
        .frame(width: size.diameter, height: size.diameter)
        .modifier(FeltGoalPreparation(size: size, theme: theme))
    }

    /// La place d'un chiffre de ce corps, un filet compris : un estimé large, sans mesurer à chaque image.
    private func room(for text: String, size: FeltRingSize) -> CGSize {
        guard !text.isEmpty else { return .zero }
        let em = size.diameter * 0.2 * typeScale, wide = CGFloat(text.count) * 0.66 + 0.25
        let fit = min(size.holeRadius * 1.7 / (wide * em), 1)
        return CGSize(width: wide * em * fit, height: em * 0.92 * fit)
    }

    /// De jour, deux fois le même chiffre, à l'encre et en crème, chacun découpé là où il se lit.
    /// La nuit, un seul crème, du trou à l'eau, cerné de marine : un chiffre découpé et cousu.
    @ViewBuilder private func percent(_ text: String, _ palette: FeltPalette, _ tones: RingFelt.Tones, waves: RingWaves, size: FeltRingSize) -> some View {
        let unit = size.diameter / 312, isInkOnWater = tones.number == FeltPalette.day.ink
        if text.isEmpty {
            EmptyView()
        } else if palette.isNight {
            number(text, palette.hole, size: size)
                .modifier(Dilated(width: 2.4 * unit, tone: palette.hole))
                .shadow(color: Color(FeltTone(0x050D29, alpha: 0.4)), radius: 4 * unit, y: 3 * unit)
            number(text, palette.onWater, size: size)
        } else {
            number(text, palette.ink, size: size)
                .clipShape(RingPercentZone(waves: waves, isInk: true, isInkOnWater: isInkOnWater))
            number(text, palette.onWater, size: size)
                .shadow(color: Color(FeltTone(0x08185A, alpha: 0.35)), radius: 0, y: 2 * unit)
                .shadow(color: Color(FeltTone(0x050D29, alpha: 0.4)), radius: 5 * unit, y: 4 * unit)
                .clipShape(RingPercentZone(waves: waves, isInk: false, isInkOnWater: isInkOnWater))
        }
    }

    private func number(_ text: String, _ tone: FeltTone, size: FeltRingSize) -> some View {
        Text(verbatim: text)
            .font(font(size.diameter * 0.2))
            .monospacedDigit()
            .contentTransition(.numericText())
            .foregroundStyle(Color(tone))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .frame(width: size.holeRadius * 1.7)
            .frame(width: size.diameter, height: size.diameter)
    }
}

#if os(iOS)
/// L'anneau de l'app selon le thème : celui du Verre, ou la feutrine. Mêmes entrées
/// que `WaterRingView`, que le widget et les Réglages gardent telle quelle.
struct ThemedWaterRing: View {
    let state: WaterRingState
    /// Texte du centre imposé ; nil : le pourcentage se lit sur la progression animée.
    var percentText: String?
    let accessibilityLabel: String
    var percentBounds: ClosedRange<Double>?
    @Environment(\.isFelt) private var isFelt
    @Environment(\.ringColors) private var colors

    var body: some View {
        if isFelt {
            FeltWaterRing(state: state, theme: colors.theme, fixedPercentText: percentText, percentBounds: percentBounds,
                          accessibilityLabel: accessibilityLabel) { BrandFonts.display($0, weight: .heavy, relativeTo: .largeTitle) }
        } else if let percentText {
            WaterRingView(state: state, percentText: percentText, accessibilityLabel: accessibilityLabel)
        } else {
            WaterRingView(state: state, accessibilityLabel: accessibilityLabel, percentBounds: percentBounds)
        }
    }
}
#endif

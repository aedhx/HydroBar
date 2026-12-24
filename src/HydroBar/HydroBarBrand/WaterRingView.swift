//
//  WaterRingView.swift
//  HydroBarBrand
//
//  L'anneau d'eau de l'iPhone (spec § 5) : l'anneau du site (piste grise,
//  arc épais à bouts ronds en dégradé, repère d'allure) et, dans son trou,
//  de l'eau dont la surface ondule et penche. Vue d'affichage pure : elle
//  n'a ni état ni minuterie, l'appelant anime ses entrées. Elle sert aussi au
//  widget, d'où l'absence de HydrationManager ici.
//

import SwiftUI

/// Tout ce que l'anneau affiche. Les valeurs sont déjà calculées et amorties
/// par l'appelant (LiveWaterRing sur l'écran Aujourd'hui, le widget à plat).
struct WaterRingState: Equatable {
    /// Total du jour / objectif ; peut dépasser 1 (second tour).
    var progress: Double
    /// Où l'on devrait être à cette heure, 0…1 ; nil sans allure.
    var paceFraction: Double?
    /// Inclinaison de la surface de l'eau, en radians, déjà amortie.
    var tiltRadians: Double
    /// Phase de l'ondulation, en radians ; avance avec le temps.
    var wavePhase: Double
    var isGoalReached: Bool
    /// Petites bulles qui montent dans l'eau (« Maintenir pour ajouter »).
    var bubbles: Bool
    /// Hauteur des vagues : 1 au calme, jusqu'à 2,5 après une secousse
    /// (spec Sensations § 3.3). 1 par défaut : widget et onboarding plats.
    var waveAmplitudeScale: Double = 1
}

struct WaterRingView: View, Animatable {
    var state: WaterRingState
    @Environment(\.ringColors) private var ring
    @Environment(\.waterOpacity) private var waterOpacity
    @Environment(\.isFelt) private var isFelt
    /// Texte du centre imposé par l'appelant ; nil : le pourcentage se lit
    /// sur la progression animée et défile avec l'eau.
    private let fixedPercentText: String?
    let accessibilityLabel: String
    /// Bornes du pourcentage affiché : de la valeur de départ à la cible. Le
    /// ressort de l'eau dépasse un instant sa cible (« 103 % » avant de
    /// se poser à 100 %) ; le texte, lui, ne dépasse jamais l'arrivée dans
    /// le sens du trajet. nil : aucun bornage.
    var percentBounds: ClosedRange<Double>?

    init(state: WaterRingState, percentText: String, accessibilityLabel: String) {
        self.state = state
        self.fixedPercentText = percentText
        self.accessibilityLabel = accessibilityLabel
    }

    /// Le pourcentage suit `state.progress` image par image : quand
    /// l'appelant anime la progression (ouverture, prise), il compte jusqu'à
    /// sa valeur en même temps que l'eau monte ; sans animation, il s'affiche
    /// directement.
    init(state: WaterRingState, accessibilityLabel: String, percentBounds: ClosedRange<Double>? = nil) {
        self.state = state
        self.percentBounds = percentBounds
        self.fixedPercentText = nil
        self.accessibilityLabel = accessibilityLabel
    }

    private var percentText: String {
        if let fixedPercentText { return fixedPercentText }
        let shown = percentBounds.map { min(max(state.progress, $0.lowerBound), $0.upperBound) } ?? state.progress
        return "\(ProgressPercent.whole(shown))%"
    }

    /// Épaisseur de l'arc pour un anneau de ce diamètre.
    static func thickness(forDiameter diameter: CGFloat) -> CGFloat { diameter * 0.08 }

    /// Rayon de la ligne médiane de l'arc : le trait tient dans le cadre.
    /// Sert aussi à poser la pastille ✓ sur l'arc.
    static func arcRadius(forDiameter diameter: CGFloat) -> CGFloat {
        (diameter - thickness(forDiameter: diameter)) / 2
    }

    /// La progression et le repère d'allure s'interpolent quand l'appelant
    /// les change dans une animation : l'arc, l'eau et le repère bougent
    /// ensemble (le Canvas, lui, ne sait pas s'animer seul).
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
            ring(diameter: diameter)
                .frame(width: diameter, height: diameter)
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    /// Feutrine de jour : le trou est clair au-dessus de l'eau, une encre crème
    /// n'y tiendrait pas. Le chiffre est crème une fois l'eau à sa hauteur.
    private var percentColor: Color {
        isFelt && RingFill.waterLevel(progress: state.progress) >= 0.55 ? Brand.labelOnWater : Brand.labelOnDark
    }

    // MARK: - Anatomie

    private func ring(diameter: CGFloat) -> some View {
        let thickness = Self.thickness(forDiameter: diameter)
        let arcRadius = Self.arcRadius(forDiameter: diameter)
        // Le trou : un filet de vitre sombre sépare l'eau de l'anneau.
        let holeRadius = arcRadius - thickness * 0.9
        let laps = RingFill.arcFractions(progress: state.progress)

        return ZStack {
            hole(radius: holeRadius, diameter: diameter)
                .opacity(waterOpacity)

            Circle()
                .stroke(Brand.track, lineWidth: thickness)
                .frame(width: arcRadius * 2, height: arcRadius * 2)

            arc(laps: laps, radius: arcRadius, thickness: thickness)

            if let pace = state.paceFraction {
                paceTick(at: pace, radius: arcRadius, thickness: thickness)
            }

            Text(verbatim: percentText)
                .font(BrandFonts.display(diameter * 0.2, weight: .bold, relativeTo: .largeTitle))
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(percentColor)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(width: holeRadius * 1.7)
                .shadow(color: Color(red: 0, green: 30 / 255, blue: 80 / 255).opacity(0.45), radius: 12, y: 2)
        }
    }

    /// Le fond du trou et l'eau, découpés en cercle.
    private func hole(radius: CGFloat, diameter: CGFloat) -> some View {
        Circle()
            .fill(Brand.ringHole)
            .overlay {
                WaterSurface(state: state, diameter: diameter)
                    .clipShape(Circle())
            }
            // Ombre intérieure : le trou se lit comme une vasque de verre.
            .overlay {
                Circle()
                    .stroke(Color.black.opacity(0.28), lineWidth: diameter * 0.03)
                    .blur(radius: diameter * 0.015)
                    .clipShape(Circle())
            }
            // Un reflet de verre sur le bord haut du trou. Les voiles blancs
            // de l'anneau (reflet, trait d'allure, liserés de l'eau, bulles)
            // restent en clair : ce sont des réglages du dessin, pas des
            // jetons de la vitre.
            .overlay {
                Circle().strokeBorder(
                    LinearGradient(colors: [Color.white.opacity(0.22), Color.white.opacity(0.04)],
                                   startPoint: .top, endPoint: .bottom),
                    lineWidth: 1)
            }
            .frame(width: radius * 2, height: radius * 2)
    }

    @ViewBuilder
    private func arc(laps: (first: Double, second: Double), radius: CGFloat, thickness: CGFloat) -> some View {
        let style = StrokeStyle(lineWidth: thickness, lineCap: .round)
        // Premier tour. À 0, le bout rond laisserait un point : on le cache.
        Circle()
            .trim(from: 0, to: laps.first)
            .stroke(state.isGoalReached ? ring.goalGradient : ring.waterGradient, style: style)
            .rotationEffect(.degrees(-90))
            .frame(width: radius * 2, height: radius * 2)
            .opacity(laps.first > 0.001 ? 1 : 0)
        // Second tour, plus foncé (spec § 5), qui recouvre le premier depuis
        // le haut ; son ombre détache le bout qui avance, comme les anneaux
        // d'Activité. Teinte pleine : `goalLap2` ou `waterLap2`.
        if laps.second > 0 {
            Circle()
                .trim(from: 0, to: laps.second)
                .stroke(state.isGoalReached ? ring.goalLap2 : ring.waterLap2, style: style)
                .shadow(color: .black.opacity(0.35), radius: thickness * 0.18)
                .rotationEffect(.degrees(-90))
                .frame(width: radius * 2, height: radius * 2)
        }
    }

    /// « Où devrais-je en être à cette heure-ci ? » : un trait clair en
    /// travers de l'anneau, un peu plus long que son épaisseur, comme sur le
    /// site. Une ombre le garde lisible sur l'arc comme sur la piste.
    private func paceTick(at fraction: Double, radius: CGFloat, thickness: CGFloat) -> some View {
        Capsule()
            .fill(Brand.paceTick)
            .overlay { if isFelt { Capsule().strokeBorder(Brand.paceHoles, lineWidth: 1) } }
            .frame(width: max(thickness * 0.22, 2), height: thickness * 1.3)
            .shadow(color: .black.opacity(0.35), radius: 1.5)
            .offset(y: -radius)
            .rotationEffect(.radians(min(max(fraction, 0), 1) * 2 * .pi))
    }
}

/// L'eau dans le trou : une vague de fond plus sombre et décalée, la vague
/// de devant en dégradé avec un liseré clair, et des bulles au besoin. Tout
/// tourne de `tiltRadians` autour du centre.
private struct WaterSurface: View {
    @Environment(\.ringColors) private var ring
    let state: WaterRingState
    let diameter: CGFloat

    var body: some View {
        Canvas { context, size in
            let radius = min(size.width, size.height) / 2
            let amplitude = diameter * 0.03 * CGFloat(max(state.waveAmplitudeScale, 1))
            let wavelength = diameter * 0.6
            let level = RingFill.waterLevel(progress: state.progress)
            guard level > 0 else { return }
            // Hauteur de la surface, vers le bas depuis le centre. Décalée
            // d'une amplitude : à 0 les crêtes affleurent le fond (vide).
            // Dans les derniers 5 %, la surface monte encore de deux amplitudes
            // et un peu plus : à 1, même les creux et le liseré passent
            // au-dessus du bord, l'eau remplit tout le trou, sans croissant
            // sombre en haut, quelle que soit l'inclinaison.
            let brim = min(max((level - 0.95) / 0.05, 0), 1)
            let surface = radius * (1 - 2 * level) + amplitude - CGFloat(brim) * amplitude * 2.4

            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.rotate(by: .radians(state.tiltRadians))

            let colors = state.isGoalReached ? (light: ring.goalLight, deep: ring.goal)
                                             : (light: ring.waterLight, deep: ring.water)

            // Vague de fond : décalée, plus longue, translucide ; elle dépasse
            // derrière la vague de devant et donne de la profondeur.
            let back = wave(surface: surface - amplitude * 0.9, amplitude: amplitude * 0.9,
                            wavelength: wavelength * 1.35, phase: -state.wavePhase * 0.8 + 2.1, radius: radius)
            context.fill(back.closed, with: .color(colors.light.opacity(0.32)))
            context.stroke(back.edge, with: .color(.white.opacity(0.18)), lineWidth: max(diameter * 0.004, 1))

            // Vague de devant : clair en surface, profond au fond.
            let front = wave(surface: surface, amplitude: amplitude, wavelength: wavelength,
                             phase: state.wavePhase, radius: radius)
            context.fill(front.closed, with: .linearGradient(
                Gradient(stops: [
                    .init(color: colors.light.opacity(0.92), location: 0),
                    .init(color: colors.deep.opacity(0.88), location: 0.45),
                    .init(color: colors.deep.opacity(0.95), location: 1),
                ]),
                startPoint: CGPoint(x: 0, y: surface - amplitude),
                endPoint: CGPoint(x: 0, y: radius)))
            // L'eau s'assombrit vers le fond : le pourcentage blanc reste
            // lisible et l'on ne pose pas de blanc sur un #0a84ff franc.
            context.fill(front.closed, with: .linearGradient(
                Gradient(colors: [.black.opacity(0), .black.opacity(0.32)]),
                startPoint: CGPoint(x: 0, y: surface),
                endPoint: CGPoint(x: 0, y: radius)))
            context.stroke(front.edge, with: .color(.white.opacity(0.6)), lineWidth: max(diameter * 0.006, 1))

            if state.bubbles {
                drawBubbles(in: &context, surface: surface + amplitude, radius: radius)
            }
        }
    }

    /// La surface (`edge`) et la masse d'eau en dessous (`closed`), assez
    /// large pour couvrir le trou une fois penchée.
    private func wave(surface: CGFloat, amplitude: CGFloat, wavelength: CGFloat,
                      phase: Double, radius: CGFloat) -> (edge: Path, closed: Path) {
        let span = radius * 1.6
        var edge = Path()
        var x = -span
        while x <= span {
            let y = surface + amplitude * CGFloat(sin(Double(x / wavelength) * 2 * .pi + phase))
            if x == -span { edge.move(to: CGPoint(x: x, y: y)) } else { edge.addLine(to: CGPoint(x: x, y: y)) }
            x += 2
        }
        var closed = edge
        closed.addLine(to: CGPoint(x: span, y: radius * 2))
        closed.addLine(to: CGPoint(x: -span, y: radius * 2))
        closed.closeSubpath()
        return (edge, closed)
    }

    /// Six bulles blanches qui montent du fond, placées selon la phase :
    /// le même état dessine toujours les mêmes bulles.
    private func drawBubbles(in context: inout GraphicsContext, surface: CGFloat, radius: CGFloat) {
        let depth = radius - surface
        guard depth > diameter * 0.04 else { return }
        for index in 0..<6 {
            let seed = Double(index)
            let rise = (state.wavePhase * 0.18 + seed * 0.37).truncatingRemainder(dividingBy: 1)
            let y = radius - CGFloat(rise) * depth
            let x = radius * CGFloat(-0.55 + 0.22 * seed) + CGFloat(sin(state.wavePhase * 0.9 + seed * 1.7)) * diameter * 0.01
            let size = diameter * CGFloat(0.012 + 0.006 * Double(index % 3))
            context.fill(Path(ellipseIn: CGRect(x: x - size / 2, y: y - size / 2, width: size, height: size)),
                         with: .color(.white.opacity(0.35)))
        }
    }
}

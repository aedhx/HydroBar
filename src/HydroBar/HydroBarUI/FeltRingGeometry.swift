//
//  FeltRingGeometry.swift
//  HydroBarUI
//
//  Les cotes de l'anneau en feutrine, sans rien dessiner : le trait, puis les
//  trois vagues de l'eau et l'endroit où elles coupent le pourcentage. Cotes de
//  la maquette, pour un anneau de 312 points au trait de 26.
//

import SwiftUI

/// Un anneau et son trait. L'iPhone garde un douzième du diamètre ; le Mac, plus fin, donne le sien.
struct FeltRingSize: Hashable {
    let diameter, thickness: CGFloat

    init(diameter: CGFloat, thickness: CGFloat? = nil) {
        (self.diameter, self.thickness) = (diameter, thickness ?? diameter / 12)
    }

    /// La taille à dessiner pour ce cadre, l'écran fait le reste. Au pixel près ; un petit
    /// anneau va de 4 en 4 points : quand une vignette grandit, on ne redessine pas chaque image.
    static func drawn(for diameter: CGFloat, scale: CGFloat) -> FeltRingSize {
        FeltRingSize(diameter: diameter < 160 ? (diameter / 4).rounded(.up) * 4 : (diameter * scale).rounded() / scale)
    }

    /// Rayon de la ligne médiane du trait, qui tient dans le cadre.
    var radius: CGFloat { (diameter - thickness) / 2 }
    /// Rayon du trou, un filet de carte entre lui et le trait.
    var holeRadius: CGFloat { radius - thickness * 0.923 }
    /// L'échelle des ombres et du volume du boudin.
    var unit: CGFloat { thickness / 26 }
    /// Celle des brins : un petit anneau reste un peu velu.
    var hair: CGFloat { min(max(unit, 0.35), 1.2) }
    /// Une couture de moins d'un point ne serait qu'une ligne sale.
    var isSewn: Bool { thickness >= 8 }
    /// La place de l'ombre et des brins autour de l'anneau.
    var bleed: CGFloat { 13 * unit + 3 }
}

/// L'eau de l'anneau : trois vagues découpées, du fond vers l'avant, dans un repère
/// centré sur l'anneau et penché avec le téléphone, y vers le bas.
struct RingWaves: Equatable {
    struct Wave: Equatable {
        let base, swell, length, phase, skew: CGFloat

        /// La hauteur de la crête à l'abscisse `x`. Une onde rigide : quand la phase
        /// avance, la vague glisse sans se déformer, brins et couture avec elle.
        func crest(at x: CGFloat) -> CGFloat {
            let turn = x / length + phase
            return base + swell * (sin(turn) + 0.2 * sin(2.1 * turn + skew))
        }

        /// Le point le plus haut et le plus bas que la crête peut atteindre.
        var top: CGFloat { base - swell * 1.2 }
        var bottom: CGFloat { base + swell * 1.2 }
        /// Le chemin parcouru par la feutrine depuis la phase 0, en points.
        var travel: CGFloat { phase * length }
    }

    /// Vide sans eau.
    let waves: [Wave]
    let radius: CGFloat
    /// Jusqu'où la feutrine d'une vague descend, et déborde de sa crête à gauche et à droite.
    private let depth, reach: CGFloat
    let tilt: Double

    /// Une vague de la maquette : son écart au niveau de l'eau, sa hauteur, sa longueur, sa phase
    /// au départ, le décalage de sa seconde onde, et le sens où elle glisse.
    private struct Cut {
        let offset, swell, length, phase, skew: CGFloat
        let pace: Double
    }

    private static let cuts = [Cut(offset: -2, swell: 7, length: 30, phase: 7.83, skew: -0.05, pace: -0.8),
                               Cut(offset: 10, swell: 7, length: 34, phase: 9.07, skew: -0.26, pace: 1),
                               Cut(offset: 40, swell: 6, length: 38, phase: 10.39, skew: -0.46, pace: -0.6)]

    init(state: WaterRingState, size: FeltRingSize) {
        let radius = size.holeRadius, scale = size.diameter / 312
        (self.radius, self.depth, self.reach, self.tilt) = (radius, radius * 2, 0, state.tiltRadians)
        let level = CGFloat(RingFill.waterLevel(progress: state.progress))
        guard level > 0 else {
            waves = []
            return
        }
        let swell = scale * CGFloat(max(state.waveAmplitudeScale, 1))
        // Presque vide, les crêtes affleurent le fond ; dans les derniers 5 %, l'eau monte
        // encore jusqu'à ce que même un creux passe au-dessus du bord : à 1, elle remplit le trou.
        let ebb = 8.4 * swell * max(1 - level / 0.05, 0)
        let brim = (8.4 * swell + 2 * scale) * max((level - 0.95) / 0.05, 0)
        let surface = radius * (1 - 2 * level) + ebb - brim
        waves = Self.cuts.map { cut in
            Wave(base: surface + cut.offset * scale, swell: cut.swell * swell, length: cut.length * scale,
                 phase: cut.phase + CGFloat(state.wavePhase * cut.pace), skew: cut.skew)
        }
    }

    /// Les mêmes vagues dans un verre droit : leur niveau est à 0, au milieu de la largeur.
    init(glassWidth width: CGFloat, height: CGFloat, tilt: Double, phase: Double, swell: Double) {
        let scale = width / 238
        // Ce que la surface traverse d'un bord à l'autre, verre penché compris.
        radius = min(width / 2 / max(CGFloat(cos(tilt)), 0.01) + 8, hypot(width / 2, height))
        // Un verre est plus haut que large : penché, son fond sort de l'aplomb de la crête.
        (depth, reach, self.tilt) = (hypot(width, height) + 8, height, tilt)
        waves = Self.cuts.map { cut in
            Wave(base: cut.offset * scale, swell: cut.swell * scale * CGFloat(max(swell, 1)), length: cut.length * scale,
                 phase: cut.phase + CGFloat(phase * cut.pace), skew: cut.skew)
        }
    }

    /// Ce qu'on voit au point `x`, `y` du repère de l'anneau, téléphone penché compris.
    enum Ground: Equatable { case hole, wave(Int) }

    func ground(x: CGFloat, y: CGFloat) -> Ground {
        let (c, s) = (CGFloat(cos(tilt)), CGFloat(sin(tilt)))
        let (u, v) = (x * c + y * s, y * c - x * s)
        return waves.lastIndex { v >= $0.crest(at: u) }.map(Ground.wave) ?? .hole
    }

    /// Les abscisses où l'on trace une crête, d'un bord du trou à l'autre.
    private var abscissas: [CGFloat] { Array(stride(from: -radius - 6, through: radius + 10, by: 4)) }

    /// La crête d'une vague, ou sa couture, plus bas.
    func crest(_ wave: Wave, lowered: CGFloat = 0) -> [CGPoint] {
        abscissas.map { CGPoint(x: $0, y: wave.crest(at: $0) + lowered) }
    }

    /// La feutrine d'une vague, de sa crête au fond.
    func under(_ wave: Wave) -> Path {
        let edge = crest(wave)
        guard let first = edge.first, let last = edge.last else { return Path() }
        let left = first.x - reach, right = last.x + reach
        let shoulders = reach > 0 ? [CGPoint(x: left, y: first.y)] : [], far = reach > 0 ? [CGPoint(x: right, y: last.y)] : []
        return Path { path in
            path.addLines(shoulders + edge + far + [CGPoint(x: right, y: depth), CGPoint(x: left, y: depth)])
            path.closeSubpath()
        }
    }

    /// Le bord visible des vagues à partir de ce rang : agitées, elles se dépassent.
    private func edge(from rank: Int) -> [CGPoint] {
        abscissas.map { x in CGPoint(x: x, y: waves[rank...].map { $0.crest(at: x) }.min() ?? 0) }
    }

    /// La part du trou au-dessus des vagues de ce rang et de devant.
    func above(_ rank: Int) -> Path { side(rank, y: -radius * 3) }

    /// La part du trou que ces vagues couvrent.
    func below(_ rank: Int) -> Path { side(rank, y: radius * 3) }

    private func side(_ rank: Int, y: CGFloat) -> Path {
        let edge = edge(from: rank)
        guard let first = edge.first, let last = edge.last else { return Path() }
        return Path { path in
            path.addLines([CGPoint(x: first.x, y: y)] + edge + [CGPoint(x: last.x, y: y)])
            path.closeSubpath()
        }
    }
}

/// De jour, où le pourcentage est écrit à l'encre, et où il prend la couleur `number` de l'eau : elle le coupe.
struct RingPercentZone: Shape {
    let waves: RingWaves
    let isInk: Bool
    /// L'eau miel et l'eau or portent de l'encre elles aussi : rien à couper.
    let isInkOnWater: Bool

    func path(in rect: CGRect) -> Path {
        guard waves.waves.count > 1, !isInkOnWater else { return isInk ? Path(rect) : Path() }
        // La vague du fond, claire, veut de l'encre ; celles de devant, du crème.
        return (isInk ? waves.above(1) : waves.below(1))
            .applying(CGAffineTransform(translationX: rect.midX, y: rect.midY).rotated(by: waves.tilt))
    }
}

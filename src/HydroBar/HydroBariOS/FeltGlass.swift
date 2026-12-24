//
//  FeltGlass.swift
//  HydroBariOS
//
//  Le verre de « Cul sec » en feutrine : une paroi bleu pâle découpée en U, le
//  fond du verre derrière, et l'eau de l'anneau entre les deux. Seule l'eau est
//  redessinée à chaque image ; aucune grande image n'est gardée en réserve.
//

import SwiftUI

struct FeltGlass: View, Animatable {
    /// 1 plein, 0 vide ; s'anime au remplissage.
    var level: Double
    let tilt, phase, amplitudeScale: Double
    let bubbles: Bool
    @Environment(\.ringColors) private var ring
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isFeltPlain) private var isPlain
    @Environment(\.displayScale) private var scale
    @Environment(\.drawsFeltAtOnce) private var atOnce

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    /// Épaisseur de la paroi.
    static let wall: CGFloat = 13
    /// Plein, il reste un bord de verre au-dessus de l'eau.
    private static let fullest = 0.95

    var body: some View {
        let palette = FeltPalette.of(scheme)
        let cloth = { FeltMaterial.cloth($0, grain: isPlain ? 0 : FeltFill.grain, scale: scale, atOnce: atOnce) }
        ZStack {
            FeltGlassBack(palette: palette, wall: cloth(palette.glass), hole: cloth(palette.hole), scale: scale)
            if level > 0 { water(palette, isPlain: isPlain) }
            FeltGlassFront(isPlain: isPlain)
        }
    }

    private func water(_ palette: FeltPalette, isPlain: Bool) -> some View {
        let tones = palette.ringTones(for: ring.theme, isGoalReached: false)
        let cloths = FeltWaveBrush.cloths(tones, isPlain: isPlain, scale: scale, atOnce: atOnce)
        return Canvas { context, size in
            let inside = Self.inside(in: size), bounds = inside.boundingRect
            context.clip(to: inside)
            let height = CGFloat(min(max(level, 0), 1) * Self.fullest) * bounds.height
            context.translateBy(x: bounds.midX, y: bounds.maxY - height)
            context.rotate(by: .radians(tilt))
            let waves = RingWaves(glassWidth: bounds.width, height: bounds.height, tilt: tilt, phase: phase, swell: amplitudeScale)
            FeltWaveBrush(waves: waves, tones: tones, cloths: cloths, thread: Color(tones.edge ?? palette.actionStitch),
                          unit: bounds.width / 238, scale: scale, isSewn: true, isPlain: isPlain).draw(in: context)
            if bubbles { rise(in: context, width: bounds.width, depth: height) }
        }
    }

    /// Les bulles du Verre, à la même place.
    private func rise(in context: GraphicsContext, width: CGFloat, depth: CGFloat) {
        for index in 0..<10 {
            let seed = Double(index), rise = (phase * 0.25 + seed * 0.31).truncatingRemainder(dividingBy: 1)
            let center = CGPoint(x: width * CGFloat(-0.4 + 0.09 * seed) + CGFloat(sin(phase + seed)) * 4, y: depth * CGFloat(1 - rise) + 16)
            let radius = CGFloat(2 + index % 3)
            context.fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
                         with: .color(.white.opacity(0.4)))
        }
    }

    /// Le dedans, ouvert jusqu'en haut du verre.
    static func inside(in size: CGSize) -> Path { GlassCanvas.glassPath(in: size, inset: wall, isOpen: true) }
}

/// Le fond et la paroi, avec leurs brins et leur ombre sur le ciel.
private struct FeltGlassBack: View {
    let palette: FeltPalette
    let wall, hole: CGImage?
    let scale: CGFloat
    /// La place de l'ombre et des brins autour du verre.
    private static let bleed: CGFloat = 24

    var body: some View {
        Canvas { context, canvas in
            context.translateBy(x: Self.bleed, y: Self.bleed)
            let size = CGSize(width: canvas.width - 2 * Self.bleed, height: canvas.height - 2 * Self.bleed)
            let outline = GlassCanvas.glassPath(in: size, inset: 0), inside = FeltGlass.inside(in: size)
            context.drawLayer { layer in
                layer.addFilter(.shadow(color: Color(FeltTone(0x050D29, alpha: 0.42)), radius: 9, y: 6))
                layer.fill(outline, with: .color(Color(palette.glass)))
            }
            context.fill(outline, with: shading(wall, palette.glass))
            fray(outline, palette.glass, isLeft: false, in: context)
            context.fill(inside, with: shading(hole, palette.hole))
            // En haut, où le verre s'ouvre : sans brins, le bord semblerait tranché.
            rim(outline, palette.glass, in: context)
            rim(inside, palette.hole, in: context)
        }
        .padding(-Self.bleed)
    }

    private func shading(_ cloth: CGImage?, _ tone: FeltTone) -> GraphicsContext.Shading {
        cloth.map { .tiledImage(Image(decorative: $0, scale: scale)) } ?? .color(Color(tone))
    }

    /// Les brins entre les deux bouts d'un tracé ouvert.
    private func rim(_ path: Path, _ tone: FeltTone, in context: GraphicsContext) {
        let corners = path.cgPath.flattened(threshold: 0.5).corners
        guard let first = corners.first, let last = corners.last else { return }
        var tufts = FeltTufts()
        tufts.add(along: [first, last], isLeft: true)
        tufts.draw(tone, in: context)
    }

    private func fray(_ path: Path, _ tone: FeltTone, isLeft: Bool, in context: GraphicsContext) {
        var tufts = FeltTufts()
        tufts.add(along: path.cgPath.flattened(threshold: 0.5).corners, isLeft: isLeft)
        tufts.draw(tone, in: context)
    }
}

/// L'ombre de la paroi sur l'eau et sur le fond.
private struct FeltGlassFront: View {
    let isPlain: Bool

    var body: some View {
        Canvas { context, size in
            let inside = FeltGlass.inside(in: size)
            context.clip(to: inside)
            FeltShade.draw(inside, unit: 1.1, isSmooth: isPlain, in: context)
        }
    }
}

private extension CGPath {
    /// Les sommets d'un tracé aplati.
    var corners: [CGPoint] {
        var points: [CGPoint] = []
        applyWithBlock { element in
            if element.pointee.type != .closeSubpath { points.append(element.pointee.points[0]) }
        }
        return points
    }
}

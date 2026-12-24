//
//  FeltWaveBrush.swift
//  HydroBar
//
//  L'eau en feutrine, la même dans l'anneau et dans le verre de « Cul sec » : des
//  vagues découpées l'une devant l'autre, leurs brins, l'ombre de chacune sur
//  celle de derrière, et une couture sur celle du milieu.
//

import SwiftUI

struct FeltWaveBrush {
    let waves: RingWaves
    let tones: RingFelt.Tones
    /// Un carré de feutrine par vague ; nil : pas encore dessiné, l'aplat tient sa place.
    let cloths: [CGImage?]
    let thread: Color
    let unit, scale: CGFloat
    let isSewn: Bool
    /// Contraste augmenté : la feutrine est lisse, l'ombre l'est aussi.
    let isPlain: Bool

    @MainActor
    static func cloths(_ tones: RingFelt.Tones, isPlain: Bool, scale: CGFloat, atOnce: Bool) -> [CGImage?] {
        tones.waves.map { FeltMaterial.cloth($0, grain: FeltRingMaterial.waterGrain(isPlain: isPlain), scale: scale, atOnce: atOnce) }
    }

    /// `seamPlace` : hors d'elle, la couture passe dessous.
    func draw(in context: GraphicsContext, seamPlace: Path? = nil) {
        for (rank, wave) in waves.waves.enumerated() where wave.top < waves.radius + 12 {
            let crest = Path { $0.addLines(waves.crest(wave)) }
            shade(crest, in: context)
            let cloth = cloths[rank].map {
                GraphicsContext.Shading.tiledImage(Image(decorative: $0, scale: scale), origin: CGPoint(x: -wave.travel, y: 0))
            }
            context.fill(waves.under(wave), with: cloth ?? .color(Color(tones.waves[rank])))
            guard isSewn else { continue }
            fray(wave, tone: tones.waves[rank], in: context)
            if rank == 1 {
                var seam = context
                if let seamPlace { seam.clip(to: seamPlace, style: FillStyle(eoFill: true)) }
                sew(wave, in: seam)
            }
        }
    }

    /// L'ombre d'une vague sur celle de derrière.
    private func shade(_ crest: Path, in context: GraphicsContext) {
        // Sur le miel et l'or, une ombre bleue tournerait à l'olive : elle est brune.
        FeltShade.draw(crest, tone: tones.edge?.hex ?? 0x050D29, unit: unit, isSmooth: isPlain, in: context)
    }

    /// Les brins de la crête : ils glissent avec la vague, en deux tracés.
    private func fray(_ wave: RingWaves.Wave, tone: FeltTone, in context: GraphicsContext) {
        let step: CGFloat = 0.55, shift = wave.travel, radius = waves.radius
        var tufts = FeltTufts()
        for index in Int(((shift - radius) / step).rounded(.up))...Int((shift + radius) / step) {
            let x = CGFloat(index) * step - shift
            tufts.add(index, at: CGPoint(x: x, y: wave.crest(at: x)))
        }
        tufts.draw(tone, in: context)
    }

    private func sew(_ wave: RingWaves.Wave, in context: GraphicsContext) {
        let width = max(1.9 * unit, 1.2)
        let seam = Path { $0.addLines(waves.crest(wave, lowered: 9 * unit)) }
        let style = { StrokeStyle(lineWidth: $0, lineCap: .round, lineJoin: .round, dash: [7 * unit, 6 * unit], dashPhase: wave.travel) }
        context.stroke(seam.offsetBy(dx: 0, dy: 1.4 * unit), with: .color(Color(FeltTone(0x050D29, alpha: 0.3))), style: style(width + 1))
        context.stroke(seam, with: .color(thread), style: style(width))
    }
}

/// Une ombre douce le long d'un bord : quelques traits transparents plutôt qu'un flou par image.
enum FeltShade {
    typealias Stroke = (width: CGFloat, opacity: Double)
    static let strokes: [Stroke] = [(21, 0.02), (17, 0.03), (13, 0.045), (9, 0.065), (5.5, 0.08), (2.5, 0.09)]
    /// La même ombre en quatre fois plus de traits : sans le grain qui les fond, les six marches se verraient.
    static let smooth: [Stroke] = strokes.indices.flatMap { rank in
        let (width, opacity) = strokes[rank], next = rank + 1 < strokes.count ? strokes[rank + 1].width : 0
        return (0..<4).map { step in
            (width + (width - next) * (0.375 - 0.25 * CGFloat(step)), 1 - pow(1 - opacity, 0.25))
        }
    }

    static func draw(_ edge: Path, tone: UInt32 = 0x050D29, unit: CGFloat, isSmooth: Bool, in context: GraphicsContext) {
        for (width, opacity) in isSmooth ? smooth : strokes {
            context.stroke(edge, with: .color(Color(FeltTone(tone, alpha: opacity))), lineWidth: width * unit)
        }
    }
}

/// Les brins d'un bord dessiné à l'écran, en deux tracés : un clair, un foncé.
struct FeltTufts {
    private var paths = [Path(), Path()]

    /// Le brin de ce rang, tourné de `turn` : à 0, il monte.
    mutating func add(_ index: Int, at point: CGPoint, turn: CGFloat = 0) {
        let strand = Strand.all[index & (Strand.all.count - 1)]
        let (c, s) = turn == 0 ? (1, 0) : (cos(turn), sin(turn))
        func place(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: point.x + x * c - y * s, y: point.y + x * s + y * c) }
        paths[index & 1].move(to: place(0, strand.depth))
        paths[index & 1].addLine(to: place(strand.dx, strand.depth + strand.dy))
    }

    /// Les brins d'une ligne brisée ; `isLeft` : le dehors est à gauche quand on la suit.
    mutating func add(along points: [CGPoint], isLeft: Bool) {
        var index = 0
        for (a, b) in zip(points, points.dropFirst()) {
            let length = hypot(b.x - a.x, b.y - a.y), angle = atan2(b.y - a.y, b.x - a.x)
            for step in 0..<max(Int(length / 0.55), 0) {
                let along = CGFloat(step) * 0.55 / length
                add(index, at: CGPoint(x: a.x + (b.x - a.x) * along, y: a.y + (b.y - a.y) * along), turn: isLeft ? angle : angle + .pi)
                index += 1
            }
        }
    }

    func draw(_ tone: FeltTone, in context: GraphicsContext) {
        let style = StrokeStyle(lineWidth: 0.8, lineCap: .round)
        context.stroke(paths[0], with: .color(Color(tone.mixed(with: 0xFFFFFF, by: 0.07)).opacity(0.65)), style: style)
        context.stroke(paths[1], with: .color(Color(tone.mixed(with: 0x050D29, by: 0.05)).opacity(0.65)), style: style)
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
}

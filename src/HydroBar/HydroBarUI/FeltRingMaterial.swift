//
//  FeltRingMaterial.swift
//  HydroBarUI
//
//  Les images de l'anneau en feutrine : le rail cousu, le boudin et son bout rond,
//  son ombre, le trou, le bouton d'allure. Dessinées une fois par taille et par
//  couleur, hors du fil principal, puis gardées : à l'écran, seule la découpe du
//  boudin et les vagues bougent. Cotes en points de la maquette (trait de 26).
//

import SwiftUI

enum FeltRingMaterial {
    /// Un boudin entier et son bout rond, de la même matière.
    struct Roll {
        let ring, cap: CGImage

        fileprivate init(_ images: [CGImage]) { (ring, cap) = (images[0], images[1]) }
    }

    /// Le bout du boudin recouvre ses derniers points : le volume s'arrondit avant la fin.
    static func capTail(_ size: FeltRingSize) -> CGFloat { 10 * size.unit }

    enum Part: Hashable { case rail(thread: UInt32), roll(edge: UInt32?), shadow, hole(isPlain: Bool), button(holes: UInt32) }

    // Chaque image ou nil : pas encore dessinée, l'anneau montre son aplat au même niveau.

    @MainActor static func rail(_ size: FeltRingSize, tone: FeltTone, thread: FeltTone, scale: CGFloat, atOnce: Bool) -> CGImage? {
        FeltReserve.shared.awaited(.ring(.rail(thread: thread.hex), size, tone: tone.hex, scale: scale), atOnce: atOnce) {
            try drawRail(size, tone: tone, thread: thread, scale: scale)
        }?.first
    }

    @MainActor static func roll(_ size: FeltRingSize, tone: FeltTone, edge: FeltTone?, scale: CGFloat, atOnce: Bool) -> Roll? {
        FeltReserve.shared.awaited(.ring(.roll(edge: edge?.hex), size, tone: tone.hex, scale: scale), atOnce: atOnce) {
            try drawRoll(size, tone: tone, edge: edge, scale: scale)
        }.map(Roll.init)
    }

    /// Le boudin, son second tour et l'eau d'une couleur, dessinés à côté avant de servir :
    /// l'objectif passé en un verre, son vert est déjà là.
    @MainActor static func prepare(_ tones: RingFelt.Tones, _ size: FeltRingSize, isPlain: Bool, scale: CGFloat) {
        let reserve = FeltReserve.shared, edge = tones.edge
        for tone in [tones.tube, tones.secondLap] {
            reserve.prepare(.ring(.roll(edge: edge?.hex), size, tone: tone.hex, scale: scale)) { try drawRoll(size, tone: tone, edge: edge, scale: scale) }
        }
        for tone in tones.waves { FeltMaterial.prepareCloth(tone, grain: waterGrain(isPlain: isPlain), scale: scale) }
    }

    /// Un seul grand anneau à la fois : une autre taille, l'autre apparence ou une autre couleur s'en vont.
    /// Les vignettes ne pèsent rien. `theme` : la couleur choisie, avant et après l'objectif.
    @MainActor static func keepOnly(_ size: FeltRingSize, _ palette: FeltPalette, _ theme: RingTheme) {
        guard isLarge(size) else { return }
        let tones = [false, true].map { palette.ringTones(for: theme, isGoalReached: $0) }
        let kept = Set((tones.flatMap { [$0.tube, $0.secondLap] } + [palette.rail, palette.hole, palette.pace, shadowTone]).map(\.hex))
        let water = Set(tones.flatMap(\.waves).map(\.hex)), grain = waterGrain(isPlain: false)
        FeltReserve.shared.forget {
            switch $0 {
            case .ring(_, let other, let tone, _): isLarge(other) && (other != size || !kept.contains(tone))
            case .cloth(let tone, grain, _): !water.contains(tone)
            default: false
            }
        }
    }

    private static func isLarge(_ size: FeltRingSize) -> Bool { size.diameter >= 160 }
    private static let shadowTone = FeltTone(0x050D29)

    /// La trame de l'eau, retirée sous le pourcentage en contraste élevé.
    static func waterGrain(isPlain: Bool) -> Double { isPlain ? 0 : 0.6 }

    /// L'ombre du boudin, sans sa descente : l'écran la pose un peu plus bas, bouts tournés compris.
    @MainActor static func shadow(_ size: FeltRingSize, atOnce: Bool) -> Roll? {
        // Floue : un point par pixel suffit.
        FeltReserve.shared.awaited(.ring(.shadow, size, tone: shadowTone.hex, scale: 1), atOnce: atOnce) { try drawShadow(size) }.map(Roll.init)
    }

    /// Le trou : un rond de feutrine que l'eau recouvre. `isPlain` : sans trame sous le pourcentage.
    @MainActor static func hole(_ size: FeltRingSize, tone: FeltTone, isPlain: Bool, scale: CGFloat, atOnce: Bool) -> CGImage? {
        FeltReserve.shared.awaited(.ring(.hole(isPlain: isPlain), size, tone: tone.hex, scale: scale), atOnce: atOnce) {
            try drawHole(size, tone: tone, isPlain: isPlain, scale: scale)
        }?.first
    }

    /// Le bouton d'allure : quatre trous, un bord brun qui le détache du boudin clair.
    @MainActor static func button(_ size: FeltRingSize, palette: FeltPalette, scale: CGFloat, atOnce: Bool) -> CGImage? {
        FeltReserve.shared.awaited(.ring(.button(holes: palette.paceHoles.hex), size, tone: palette.pace.hex, scale: scale), atOnce: atOnce) {
            try drawButton(size, palette: palette, scale: scale)
        }?.first
    }

    // MARK: - Le dessin

    /// Le rail et sa couture, tout autour : le boudin la recouvre en avançant.
    static func drawRail(_ size: FeltRingSize, tone: FeltTone, thread: FeltTone, scale: CGFloat) throws -> [CGImage] {
        let cloth = try sheet(size, scale), rail = try sheet(size, scale)
        cloth.felt(ring(size), edges: edges(size), tone: tone, grain: 0.6, hair: 0.25 * size.hair, seed: 5, at: origin(size, scale))
        rail.drop(try cloth.image(), x: 0, y: 0, FeltLift(blur: 6 * size.unit, drop: 2 * size.unit, opacity: 0.3), scale: scale)
        if size.isSewn {
            let width = max(2.4 * size.unit, 1.4), step = width * 8 / 2.4
            rail.sew(circle(size.radius), thread: thread, width: width,
                     dash: FeltSeam.fitted([step, step], to: 2 * .pi * size.radius), at: origin(size, scale))
        }
        return [try rail.image()]
    }

    /// Le boudin : la trame, les brins, le creux des bords et la lumière du dessus. `edge` : une
    /// pièce de cette couleur dessous, qui dépasse d'un filet.
    static func drawRoll(_ size: FeltRingSize, tone: FeltTone, edge: FeltTone?, scale: CGFloat) throws -> [CGImage] {
        let whole = try sheet(size, scale), end = try capSheet(size, scale)
        let half = size.thickness / 2, far = -60 * size.unit, hem = edge == nil ? 0 : hem(size)
        let top = FeltRingSize(diameter: size.diameter - 2 * hem, thickness: size.thickness - 2 * hem)
        if let edge {
            let outline = capOutline(half: half, from: far)
            whole.felt(ring(size), edges: edges(size), tone: edge, grain: 1, hair: 0.3 * size.hair, seed: 33, at: origin(size, scale))
            end.felt(closed(outline), edges: [outline], tone: edge, grain: 1, hair: 0.3 * size.hair, seed: 34, at: capOrigin(size, scale))
        }
        let hair = (edge == nil ? 0.36 : 0.16) * size.hair, rim = edge ?? 0x08185A
        whole.felt(ring(top), edges: edges(top), tone: tone, grain: 1, hair: hair, seed: 31, at: origin(size, scale))
        whole.round(ring(top), rim: rim, light: circle(size.radius + 3 * size.unit), unit: size.unit, at: origin(size, scale))
        let outline = capOutline(half: half - hem, from: far)
        let light = CGMutablePath()
        light.move(to: CGPoint(x: far, y: -3 * size.unit))
        light.addLine(to: CGPoint(x: 0, y: -3 * size.unit))
        end.felt(closed(outline), edges: [outline], tone: tone, grain: 1, hair: hair, seed: 32, at: capOrigin(size, scale))
        end.round(closed(outline), rim: rim, light: light, unit: size.unit, at: capOrigin(size, scale))
        return [try whole.image(), try end.image()]
    }

    /// La largeur du bord d'un boudin clair : un filet, un point au moins.
    static func hem(_ size: FeltRingSize) -> CGFloat { max(1.7 * size.unit, min(1, size.thickness * 0.12)) }

    static func drawShadow(_ size: FeltRingSize) throws -> [CGImage] {
        let whole = try sheet(size, 1), end = try capSheet(size, 1)
        whole.shade(ring(size), blur: 9 * size.unit, opacity: 0.5, at: origin(size, 1))
        end.shade(closed(capOutline(half: size.thickness / 2, from: -60 * size.unit)), blur: 9 * size.unit, opacity: 0.5, at: capOrigin(size, 1))
        return [try whole.image(), try end.image()]
    }

    static func drawHole(_ size: FeltRingSize, tone: FeltTone, isPlain: Bool, scale: CGFloat) throws -> [CGImage] {
        let bitmap = try sheet(size, scale), edge = arc(size.holeRadius)
        bitmap.felt(closed(edge), edges: [edge], tone: tone, grain: isPlain ? 0 : 0.6, hair: 0.4 * size.hair, seed: 7, at: origin(size, scale))
        return [try bitmap.image()]
    }

    static func drawButton(_ size: FeltRingSize, palette: FeltPalette, scale: CGFloat) throws -> [CGImage] {
        let side = buttonSide(size), unit = size.unit, radius = 9 * unit
        let pixels = Int((side * scale).rounded()), at = FeltBitmap.Place(x: side / 2, y: side / 2, scale: scale)
        let cloth = try FeltBitmap(width: pixels, height: pixels), button = try FeltBitmap(width: pixels, height: pixels)
        let edge = arc(radius)
        cloth.felt(closed(edge), edges: [edge], tone: palette.pace, grain: 0.6, hair: 0.12 * size.hair, seed: 3, at: at)
        cloth.stroke(circle(radius - 0.4 * unit), tone: palette.paceHoles, width: max(0.8 * unit, 0.7), at: at)
        for (x, y) in [(-1.0, -1.0), (1, -1), (-1, 1), (1, 1)] {
            cloth.dot(CGPoint(x: x * 2.7 * unit, y: y * 2.7 * unit), radius: 1.25 * unit, tone: palette.paceHoles, at: at)
        }
        button.drop(try cloth.image(), x: 0, y: 0, FeltLift(blur: 5 * unit, drop: 2 * unit, opacity: 0.5), scale: scale)
        return [try button.image()]
    }

    static func buttonSide(_ size: FeltRingSize) -> CGFloat { (32 * size.unit).rounded(.up) }

    // MARK: - Les tracés, centrés sur l'anneau ou sur le bout du boudin

    /// L'image d'un anneau : son diamètre et le débord, en pixels entiers.
    private static func sheet(_ size: FeltRingSize, _ scale: CGFloat) throws -> FeltBitmap {
        let side = Int(((size.diameter + 2 * size.bleed) * scale).rounded())
        return try FeltBitmap(width: side, height: side)
    }

    private static func origin(_ size: FeltRingSize, _ scale: CGFloat) -> FeltBitmap.Place {
        let middle = size.diameter / 2 + size.bleed
        return FeltBitmap.Place(x: middle, y: middle, scale: scale)
    }

    /// Le bout : `capTail` à gauche de son centre, un demi-trait et le débord à droite.
    static func capFrame(_ size: FeltRingSize) -> CGRect {
        let reach = size.thickness / 2 + size.bleed
        return CGRect(x: -capTail(size) - 1, y: -reach, width: capTail(size) + 1 + reach, height: 2 * reach)
    }

    private static func capSheet(_ size: FeltRingSize, _ scale: CGFloat) throws -> FeltBitmap {
        let frame = capFrame(size)
        return try FeltBitmap(width: Int((frame.width * scale).rounded()), height: Int((frame.height * scale).rounded()))
    }

    private static func capOrigin(_ size: FeltRingSize, _ scale: CGFloat) -> FeltBitmap.Place {
        FeltBitmap.Place(x: -capFrame(size).minX, y: -capFrame(size).minY, scale: scale)
    }

    /// Un tour dans le sens des aiguilles d'une montre, le dehors à gauche du chemin.
    private static func arc(_ radius: CGFloat) -> [CGPoint] {
        let steps = 180
        return (0...steps).map { step in
            let angle = CGFloat(step) / CGFloat(steps) * 2 * .pi
            return CGPoint(x: cos(angle) * radius, y: sin(angle) * radius)
        }
    }

    private static func circle(_ radius: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: -radius, y: -radius, width: 2 * radius, height: 2 * radius), transform: nil)
    }

    private static func edges(_ size: FeltRingSize) -> [[CGPoint]] {
        [arc(size.radius + size.thickness / 2), arc(size.radius - size.thickness / 2).reversed()]
    }

    private static func ring(_ size: FeltRingSize) -> CGPath {
        circle(size.radius).copy(strokingWithWidth: size.thickness, lineCap: .butt, lineJoin: .round, miterLimit: 1)
    }

    private static func capOutline(half: CGFloat, from start: CGFloat) -> [CGPoint] {
        let turns = stride(from: -CGFloat.pi / 2, through: .pi / 2, by: .pi / 24).map { CGPoint(x: cos($0) * half, y: sin($0) * half) }
        return [CGPoint(x: start, y: -half)] + turns + [CGPoint(x: start, y: half)]
    }

    private static func closed(_ points: [CGPoint]) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: points)
        path.closeSubpath()
        return path
    }
}

// MARK: - Le pinceau

extension FeltBitmap {
    /// Où se trouve le zéro d'un tracé, en points, y vers le bas.
    struct Place {
        let x, y, scale: CGFloat
    }

    private func at(_ place: Place, _ draw: () -> Void) {
        context.saveGState()
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: place.scale, y: -place.scale)
        context.translateBy(x: place.x, y: place.y)
        draw()
        context.restoreGState()
    }

    /// Une pièce de forme libre : la trame dans son contour, puis les brins des bords.
    func felt(_ shape: CGPath, edges: [[CGPoint]], tone: FeltTone, grain: Double, hair: CGFloat, seed: UInt32, at place: Place) {
        context.saveGState()
        var transform = CGAffineTransform(translationX: 0, y: CGFloat(height)).scaledBy(x: place.scale, y: -place.scale)
            .translatedBy(x: place.x, y: place.y)
        if let outline = shape.copy(using: &transform) {
            context.addPath(outline)
            context.clip()
            weave(tone, grain: grain, scale: place.scale)
        }
        context.restoreGState()
        at(place) { edges.forEach { fray($0, tone: tone, reach: hair, seed: seed) } }
    }

    /// Les brins qui dépassent d'un bord, le dehors à gauche : ceux de felt-store.js, rangés par
    /// épaisseur, une couche chacune (`layer`), et par teinte.
    private func fray(_ edge: [CGPoint], tone: FeltTone, reach: CGFloat, seed: UInt32) {
        guard reach > 0 else { return }
        let tints = 8, weights = 3
        let strands = (0..<weights * tints).map { _ in CGMutablePath() }
        for (index, (a, b)) in zip(edge, edge.dropFirst()).enumerated() {
            let out = atan2(b.y - a.y, b.x - a.x) - .pi / 2
            let count = Int(hypot(b.x - a.x, b.y - a.y) * 3.4 + Self.chance(UInt32(index), seed))
            for strand in 0..<max(count, 0) {
                func random(_ rank: Int) -> CGFloat { Self.chance(UInt32(index * 128 + strand * 8 + rank), seed + 7) }
                let along = random(0), depth = random(1) * 4 * reach
                let from = CGPoint(x: a.x + (b.x - a.x) * along - cos(out) * depth, y: a.y + (b.y - a.y) * along - sin(out) * depth)
                let angle = out + (random(2) - 0.5) * 2.7, length = (2.6 + random(3) * random(3) * 5.4) * reach
                let to = CGPoint(x: from.x + cos(angle) * length, y: from.y + sin(angle) * length), bend = (random(4) - 0.5) * length
                let path = strands[min(Int(random(6) * CGFloat(weights)), weights - 1) * tints + min(Int(random(7) * CGFloat(tints)), tints - 1)]
                path.move(to: from)
                path.addQuadCurve(to: to, control: CGPoint(x: (from.x + to.x) / 2 - sin(angle) * bend, y: (from.y + to.y) / 2 + cos(angle) * bend))
            }
        }
        context.setLineCap(.round)
        for rank in 0..<weights {
            let weight = (CGFloat(rank) + 0.5) / CGFloat(weights)
            context.setLineWidth((0.5 + weight * 0.6) * min(reach * 3, 1))
            layer(0.4 + weight * 0.45) {
                for shade in 0..<tints {
                    let tint = ((CGFloat(shade) + 0.5) / CGFloat(tints) - 0.45) * 0.3
                    context.setStrokeColor(color(tone.mixed(with: tint > 0 ? 0xFFFFFF : 0x050D29, by: abs(tint))))
                    context.addPath(strands[rank * tints + shade])
                    context.strokePath()
                }
            }
        }
    }

    /// Un hasard qui ne dépend que de ses arguments : le même anneau a toujours les mêmes brins.
    static func chance(_ index: UInt32, _ seed: UInt32) -> CGFloat {
        var bits = ((index ^ 0x9E37_79B9) &* 0x85EB_CA6B) ^ ((seed &+ 1) &* 0xC2B2_AE35)
        bits = (bits ^ (bits >> 15)) &* 0x2C1B_3C6D
        bits = (bits ^ (bits >> 12)) &* 0x297A_2D39
        return CGFloat(bits ^ (bits >> 15)) / 4_294_967_296
    }

    /// Le volume d'un boudin : les bords s'assombrissent, le dessus prend la lumière.
    func round(_ shape: CGPath, rim: FeltTone, light: CGPath, unit: CGFloat, at place: Place) {
        at(place) {
            context.addPath(shape)
            context.clip(using: .evenOdd)
            glow(shape, width: 9 * unit, blur: 3.5 * unit * place.scale, tone: rim, opacity: 0.42)
            glow(light, width: 7 * unit, blur: 4 * unit * place.scale, tone: 0xFFFFFF, opacity: 0.34)
        }
    }

    /// Un trait flou : l'ombre d'un trait dessiné hors de l'image. CoreGraphics n'a pas d'autre flou.
    private func glow(_ path: CGPath, width line: CGFloat, blur: CGFloat, tone: FeltTone, opacity: CGFloat) {
        let away = CGFloat(width) * 2
        shadow(tone, opacity, blur: blur, away: away) {
            context.setLineWidth(line)
            context.setLineCap(.round)
            context.setStrokeColor(color(0x050D29))
            context.translateBy(x: -away / abs(context.ctm.a), y: 0)
            context.addPath(path)
            context.strokePath()
        }
    }

    /// L'ombre seule d'une forme, sans la forme.
    func shade(_ shape: CGPath, blur: CGFloat, opacity: CGFloat, at place: Place) {
        at(place) {
            let away = CGFloat(width) * 2
            shadow(FeltTone(0x050D29), opacity, blur: blur * place.scale, away: away) {
                context.setFillColor(color(0x050D29))
                context.translateBy(x: -away / place.scale, y: 0)
                context.addPath(shape)
                context.fillPath(using: .evenOdd)
            }
        }
    }

    /// Le creux du fil, puis le fil.
    func sew(_ path: CGPath, thread: FeltTone, width: CGFloat, dash: [CGFloat], at place: Place) {
        at(place) {
            context.setLineCap(.round)
            context.setLineDash(phase: 0, lengths: dash)
            for (tone, alpha, line, drop) in [(FeltTone(0x050D29), 0.3, width + 1, 1.4), (thread, 1, width, 0)] {
                layer(alpha) {
                    context.translateBy(x: 0, y: drop)
                    context.setStrokeColor(color(tone))
                    context.setLineWidth(line)
                    context.addPath(path)
                    context.strokePath()
                }
            }
        }
    }

    func stroke(_ path: CGPath, tone: FeltTone, width: CGFloat, at place: Place) {
        at(place) {
            context.setStrokeColor(color(tone))
            context.setLineWidth(width)
            context.addPath(path)
            context.strokePath()
        }
    }

    func dot(_ center: CGPoint, radius: CGFloat, tone: FeltTone, at place: Place) {
        at(place) {
            context.setFillColor(color(tone))
            context.fillEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius))
        }
    }
}

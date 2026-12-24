//
//  GlassCanvas.swift
//  HydroBariOS
//
//  Le verre de « Cul sec ! » (spec Sensations § 6.2) : un verre droit
//  légèrement évasé, dessiné par nous, et l'eau dont la surface reste
//  horizontale et ondule. Vue d'affichage : l'écran anime ses entrées.
//

import SwiftUI

struct GlassCanvas: View, Animatable {
    /// 1 plein, 0 vide ; s'anime au remplissage.
    var level: Double
    /// Angle de la surface dans le plan de l'écran, en radians.
    let tilt: Double
    let phase: Double
    let amplitudeScale: Double
    let bubbles: Bool
    /// Teinte de l'eau : celle de l'anneau (pack Soutien), Océan par défaut.
    @Environment(\.ringColors) private var ring

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    /// Épaisseur de la paroi.
    static let wall: CGFloat = 7

    var body: some View {
        Canvas { context, size in
            let outline = Self.glassPath(in: size, inset: 0)
            let inside = Self.glassPath(in: size, inset: Self.wall)
            context.fill(inside, with: .color(.white.opacity(0.06)))
            if level > 0 { drawWater(in: &context, inside: inside, size: size) }
            context.stroke(outline, with: .color(Brand.glassWall), lineWidth: 3)
            context.stroke(Self.shine(in: inside.boundingRect), with: .color(.white.opacity(0.22)),
                           style: StrokeStyle(lineWidth: 6, lineCap: .round))
        }
    }

    private func drawWater(in context: inout GraphicsContext, inside: Path, size: CGSize) {
        var water = context
        water.clip(to: inside)
        let bounds = inside.boundingRect
        let surfaceY = bounds.maxY - CGFloat(min(max(level, 0), 1)) * bounds.height
        water.translateBy(x: bounds.midX, y: surfaceY)
        water.rotate(by: .radians(tilt))
        let amplitude = bounds.width * 0.018 * CGFloat(max(amplitudeScale, 1))
        let wavelength = bounds.width * 0.7
        let span = max(size.width, size.height) * 1.5
        var edge = Path()
        var x = -span
        while x <= span {
            let y = amplitude * CGFloat(sin(Double(x / wavelength) * 2 * .pi + phase))
            if x == -span { edge.move(to: CGPoint(x: x, y: y)) } else { edge.addLine(to: CGPoint(x: x, y: y)) }
            x += 3
        }
        var body = edge
        body.addLine(to: CGPoint(x: span, y: span * 2))
        body.addLine(to: CGPoint(x: -span, y: span * 2))
        body.closeSubpath()
        water.fill(body, with: .linearGradient(
            Gradient(colors: [ring.waterLight.opacity(0.92), ring.water.opacity(0.95)]),
            startPoint: CGPoint(x: 0, y: -amplitude), endPoint: CGPoint(x: 0, y: bounds.height)))
        water.stroke(edge, with: .color(.white.opacity(0.6)), lineWidth: 2)
        guard bubbles else { return }
        let depth = bounds.height * CGFloat(level)
        for index in 0..<10 {
            let seed = Double(index)
            let rise = (phase * 0.25 + seed * 0.31).truncatingRemainder(dividingBy: 1)
            let y = depth * CGFloat(1 - rise) + amplitude
            let x = bounds.width * CGFloat(-0.4 + 0.09 * seed) + CGFloat(sin(phase + seed)) * 4
            let radius = CGFloat(2 + index % 3)
            water.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)),
                       with: .color(.white.opacity(0.35)))
        }
    }

    /// Verre droit légèrement évasé : le haut 12 % plus large que le fond,
    /// fond arrondi ; centré, proportions 0,62.
    /// `isOpen` : `inset` ne porte pas sur le haut, resté ouvert.
    static func glassPath(in size: CGSize, inset: CGFloat, isOpen: Bool = false) -> Path {
        let height = min(size.height, size.width / 0.62)
        let top = height * 0.62
        let bottom = top * 0.88
        let originX = (size.width - top) / 2
        let originY = (size.height - height) / 2
        let radius: CGFloat = 22
        let rim = originY + (isOpen ? 0 : inset)
        let left = CGPoint(x: originX + inset, y: rim)
        let right = CGPoint(x: originX + top - inset, y: rim)
        let bottomLeft = CGPoint(x: originX + (top - bottom) / 2 + inset, y: originY + height - inset)
        let bottomRight = CGPoint(x: originX + (top + bottom) / 2 - inset, y: originY + height - inset)
        var path = Path()
        path.move(to: left)
        path.addLine(to: CGPoint(x: bottomLeft.x, y: bottomLeft.y - radius))
        path.addQuadCurve(to: CGPoint(x: bottomLeft.x + radius, y: bottomLeft.y), control: bottomLeft)
        path.addLine(to: CGPoint(x: bottomRight.x - radius, y: bottomRight.y))
        path.addQuadCurve(to: CGPoint(x: bottomRight.x, y: bottomRight.y - radius), control: bottomRight)
        path.addLine(to: right)
        return path
    }

    /// Un reflet vertical le long de la paroi gauche.
    static func shine(in bounds: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: bounds.minX + bounds.width * 0.12, y: bounds.minY + bounds.height * 0.12))
        path.addLine(to: CGPoint(x: bounds.minX + bounds.width * 0.15, y: bounds.minY + bounds.height * 0.7))
        return path
    }
}

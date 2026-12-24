//
//  FeltBitmap.swift
//  HydroBarUI
//
//  Le pinceau de la Feutrine : une image en pixels où se dessinent, une fois,
//  les pièces et le fond (FeltMaterial.swift), l'anneau (FeltRingMaterial.swift).
//

import SwiftUI

/// Une image en pixels, origine en haut à gauche, y vers le bas.
@MainActor
final class FeltBitmap {
    let width, height: Int
    let context: CGContext

    init(width: Int, height: Int) {
        (self.width, self.height) = (max(width, 1), max(height, 1))
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: self.width, height: self.height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { preconditionFailure("image de \(width) × \(height) impossible") }
        self.context = context
    }

    var image: CGImage {
        guard let image = context.makeImage() else { preconditionFailure("image illisible") }
        return image
    }

    private var bounds: CGRect { CGRect(x: 0, y: 0, width: width, height: height) }

    private func rect(_ x: Int, _ y: Int, _ width: Int, _ height: Int) -> CGRect {
        CGRect(x: x, y: self.height - y - height, width: width, height: height)
    }

    func draw(_ image: CGImage, x: Int, y: Int) { context.draw(image, in: rect(x, y, image.width, image.height)) }

    func color(_ tone: FeltTone, _ alpha: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: tone.channels[0], green: tone.channels[1], blue: tone.channels[2], alpha: alpha)
    }

    /// L'aplat, le relief en multiplication, les brins en lumière douce : les
    /// mêmes proportions que felt-store.js.
    func weave(_ tone: FeltTone, grain: Double, scale: CGFloat) {
        context.setFillColor(color(tone))
        context.fill(bounds)
        guard grain > 0 else { return }
        let side = Int(FeltMaterial.tile * scale)
        context.saveGState()
        for (name, mode, alpha) in [("FeltTile", CGBlendMode.multiply, 0.22 * grain), ("FeltFibres", .softLight, grain)] {
            context.setBlendMode(mode)
            context.setAlpha(alpha)
            context.draw(FeltMaterial.asset(name), in: rect(0, 0, side, side), byTiling: true)
        }
        context.restoreGState()
    }

    /// Découpe la feutrine : `mask` est en gris moyen, plus clair ou plus sombre sur un brin.
    func cut(with mask: CGImage) {
        context.saveGState()
        context.setBlendMode(.hardLight)
        context.draw(mask, in: bounds)
        context.setBlendMode(.destinationIn)
        context.draw(mask, in: bounds)
        context.restoreGState()
    }

    /// Tout ce qui se dessine ensuite porte cette ombre.
    func drop(_ lift: FeltLift, scale: CGFloat) {
        context.setShadow(offset: CGSize(width: 0, height: -lift.drop * scale), blur: lift.blur * scale,
                          color: color(0x050D29, lift.opacity))
    }

    /// Les coins à leur taille, les bords et le cœur entre eux, sans les étirer.
    func nineSlices(of source: CGImage, corner: Int, into target: Int) {
        let columns = Self.spans(source: source.width, corner: corner, length: width, target: target)
        let rows = Self.spans(source: source.height, corner: corner, length: height, target: target)
        for column in columns {
            for row in rows where column.length > 0 && row.length > 0 {
                let part = CGRect(x: column.from, y: row.from, width: column.count, height: row.count)
                guard let slice = source.cropping(to: part) else { continue }
                context.draw(slice, in: rect(column.at, row.at, column.length, row.length))
            }
        }
    }

    private struct Span { let from, count, at, length: Int }

    private static func spans(source: Int, corner: Int, length: Int, target: Int) -> [Span] {
        [Span(from: 0, count: corner, at: 0, length: min(target, length / 2)),
         Span(from: corner, count: source - 2 * corner, at: target, length: length - 2 * target),
         Span(from: source - corner, count: corner, at: length - min(target, length - length / 2), length: min(target, length - length / 2))]
    }

    /// Une vague, son ombre et sa couture, sur toute la largeur.
    func wave(_ wave: FeltSea.Wave, tone: FeltTone, thread: FeltTone, scale: CGFloat) {
        // Elle déborde des deux côtés : son ombre ne s'éclaircit pas au bord de l'écran.
        let margin = 24 * scale
        let top = height - Int((wave.height + 2 * wave.swell + 20) * scale)
        let cloth = FeltBitmap(width: width + 2 * Int(margin), height: height - top)
        cloth.weave(tone, grain: 1, scale: scale)
        cloth.cut(with: Self.crest(of: wave, size: (cloth.width, cloth.height), margin: margin, scale: scale))
        context.saveGState()
        drop(FeltLift(blur: 16, drop: -5, opacity: 0.5), scale: scale)
        draw(cloth.image, x: -Int(margin), y: top)
        context.restoreGState()
        let seam = CGMutablePath()
        for x in stride(from: CGFloat(-80), through: CGFloat(width) / scale + 80, by: 2) {
            let point = CGPoint(x: x * scale, y: (wave.crest(at: x) - FeltSea.seam) * scale)
            if seam.isEmpty { seam.move(to: point) } else { seam.addLine(to: point) }
        }
        sew(seam, thread: thread, scale: scale)
    }

    /// La découpe d'une vague : la bande `FeltCrest`, colonne par colonne, puis du plein.
    private static func crest(of wave: FeltSea.Wave, size: (width: Int, height: Int), margin: CGFloat, scale: CGFloat) -> CGImage {
        // La bande préparée fait 288 × 26 points, son bord moyen à 15 du haut.
        let strip = FeltBitmap(width: Int(288 * scale), height: Int(26 * scale))
        strip.context.draw(FeltMaterial.asset("FeltCrest"), in: strip.bounds)
        let columns = strip.image
        let mask = FeltBitmap(width: size.width, height: size.height)
        mask.context.setFillColor(CGColor(srgbRed: 128 / 255, green: 128 / 255, blue: 128 / 255, alpha: 1))
        for x in 0..<size.width {
            guard let column = columns.cropping(to: CGRect(x: x % columns.width, y: 0, width: 1, height: columns.height)) else { continue }
            let crest = wave.crest(at: (CGFloat(x) - margin) / scale)
            let y = size.height - Int(((crest + 15) * scale).rounded())
            mask.context.draw(column, in: mask.rect(x, y, 1, columns.height))
            let below = y + columns.height
            if below < size.height { mask.context.fill(mask.rect(x, below, 1, size.height - below)) }
        }
        return mask.image
    }

    /// Le creux du fil, puis le fil.
    private func sew(_ path: CGPath, thread: FeltTone, scale: CGFloat) {
        context.saveGState()
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.setLineDash(phase: 0, lengths: [15 * scale, 12 * scale])
        for (tone, alpha, line, drop) in [(FeltTone(0x050D29), 0.3, 4.8, 1.4), (thread, 1, 3.8, 0)] {
            var move = CGAffineTransform(translationX: 0, y: -drop * scale)
            guard let moved = path.copy(using: &move) else { continue }
            context.setStrokeColor(color(tone, alpha))
            context.setLineWidth(line * scale)
            context.addPath(moved)
            context.strokePath()
        }
        context.restoreGState()
    }
}

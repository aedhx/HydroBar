//
//  FeltBitmap.swift
//  HydroBarUI
//
//  Le pinceau de la Feutrine : une image en pixels où se dessinent, une fois,
//  les pièces et le fond (FeltMaterial.swift), l'anneau (FeltRingMaterial.swift).
//

import SwiftUI

/// Une image en pixels, origine en haut à gauche, y vers le bas. Elle ne sert qu'au
/// fil qui la dessine, le plus souvent hors du fil principal.
final class FeltBitmap {
    let width, height: Int
    let context: CGContext

    init(width: Int, height: Int) throws {
        (self.width, self.height) = (max(width, 1), max(height, 1))
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: self.width, height: self.height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { throw FeltDrawingError() }
        self.context = context
    }

    func image() throws -> CGImage {
        guard let image = context.makeImage() else { throw FeltDrawingError() }
        return image
    }

    private var bounds: CGRect { CGRect(x: 0, y: 0, width: width, height: height) }

    private func rect(_ x: Int, _ y: Int, _ width: Int, _ height: Int) -> CGRect {
        CGRect(x: x, y: self.height - y - height, width: width, height: height)
    }

    func draw(_ image: CGImage, x: Int, y: Int) { context.draw(image, in: rect(x, y, image.width, image.height)) }

    /// Toujours pleine : une opacité passe par `layer`.
    func color(_ tone: FeltTone) -> CGColor {
        CGColor(srgbRed: tone.channels[0], green: tone.channels[1], blue: tone.channels[2], alpha: 1)
    }

    /// Ce que `draw` dessine, en couleurs pleines, posé d'un bloc à cette opacité. Pas de couleur
    /// transparente dans un tracé ou une ombre : CoreGraphics garde les opacités dans une réserve
    /// commune à tous les fils, et à partir de sept différentes, un fil abîme ce que dessinent les
    /// autres (macOS 27, mesuré ; `FeltDrawingRaceTests`). Une couche n'y touche pas.
    func layer(_ opacity: CGFloat, _ draw: () -> Void) {
        context.saveGState()
        context.setAlpha(opacity)
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        draw()
        context.endTransparencyLayer()
        context.restoreGState()
    }

    /// La feutrine, toujours pleine (l'opacité d'une couleur est l'affaire de la vue) : l'aplat, le relief
    /// en multiplication, les brins en lumière douce, aux proportions de felt-store.js.
    func weave(_ tone: FeltTone, grain: Double, scale: CGFloat) {
        context.setFillColor(color(FeltTone(tone.hex)))
        context.fill(bounds)
        guard grain > 0 else { return }
        let side = Int(FeltMaterial.tile * scale)
        context.saveGState()
        for (name, mode, alpha) in [("FeltTile", CGBlendMode.multiply, 0.22 * grain), ("FeltFibres", .softLight, grain)] {
            guard let tile = FeltMaterial.assets[name] else { continue }
            context.setBlendMode(mode)
            context.setAlpha(alpha)
            context.draw(tile, in: rect(0, 0, side, side), byTiling: true)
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

    /// L'ombre seule de ce que `draw` dessine hors de l'image, `away` pixels à gauche (flou en pixels).
    func shadow(_ tone: FeltTone, _ opacity: CGFloat, blur: CGFloat, away: CGFloat, drop: CGFloat = 0, _ draw: () -> Void) {
        layer(opacity) {
            context.setShadow(offset: CGSize(width: away, height: -drop), blur: blur, color: color(tone))
            draw()
        }
    }

    /// Pose une image avec son ombre.
    func drop(_ image: CGImage, x: Int, y: Int, _ lift: FeltLift, scale: CGFloat) {
        let away = 2 * width + image.width
        shadow(FeltTone(0x050D29), lift.opacity, blur: lift.blur * scale, away: CGFloat(away), drop: lift.drop * scale) {
            draw(image, x: x - away, y: y)
        }
        draw(image, x: x, y: y)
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
    func wave(_ wave: FeltSea.Wave, tone: FeltTone, thread: FeltTone, grain: Double, scale: CGFloat) throws {
        // Elle déborde des deux côtés : son ombre ne s'éclaircit pas au bord de l'écran.
        let margin = 24 * scale
        let top = height - Int((wave.height + 2 * wave.swell + 20) * scale)
        let cloth = try FeltBitmap(width: width + 2 * Int(margin), height: height - top)
        cloth.weave(tone, grain: grain, scale: scale)
        cloth.cut(with: try Self.crest(of: wave, size: (cloth.width, cloth.height), margin: margin, scale: scale))
        drop(try cloth.image(), x: -Int(margin), y: top, FeltLift(blur: 16, drop: -5, opacity: 0.5), scale: scale)
        let seam = CGMutablePath()
        for x in stride(from: CGFloat(-80), through: CGFloat(width) / scale + 80, by: 2) {
            let point = CGPoint(x: x * scale, y: (wave.crest(at: x) - FeltSea.seam) * scale)
            if seam.isEmpty { seam.move(to: point) } else { seam.addLine(to: point) }
        }
        sew(seam, thread: thread, scale: scale)
    }

    /// La découpe d'une vague : la bande `FeltCrest`, colonne par colonne, puis du plein.
    private static func crest(of wave: FeltSea.Wave, size: (width: Int, height: Int), margin: CGFloat, scale: CGFloat) throws -> CGImage {
        // La bande préparée fait 288 × 26 points, son bord moyen à 15 du haut.
        guard let crest = FeltMaterial.assets["FeltCrest"] else { throw FeltDrawingError() }
        let strip = try FeltBitmap(width: Int(288 * scale), height: Int(26 * scale))
        strip.context.draw(crest, in: strip.bounds)
        let columns = try strip.image()
        let mask = try FeltBitmap(width: size.width, height: size.height)
        mask.context.setFillColor(CGColor(srgbRed: 128 / 255, green: 128 / 255, blue: 128 / 255, alpha: 1))
        for x in 0..<size.width {
            guard let column = columns.cropping(to: CGRect(x: x % columns.width, y: 0, width: 1, height: columns.height)) else { continue }
            let top = wave.crest(at: (CGFloat(x) - margin) / scale) + 15
            let y = size.height - Int((top * scale).rounded())
            mask.context.draw(column, in: mask.rect(x, y, 1, columns.height))
            let below = y + columns.height
            if below < size.height { mask.context.fill(mask.rect(x, below, 1, size.height - below)) }
        }
        return try mask.image()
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
            layer(alpha) {
                context.setStrokeColor(color(tone))
                context.setLineWidth(line * scale)
                context.addPath(moved)
                context.strokePath()
            }
        }
        context.restoreGState()
    }
}

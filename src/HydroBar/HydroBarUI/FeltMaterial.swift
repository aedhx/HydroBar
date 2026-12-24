//
//  FeltMaterial.swift
//  HydroBarUI
//
//  La matière du thème Feutrine (spec 2026-12-24 § 3), iPhone et Mac. Chaque
//  pièce est dessinée une fois par couleur et par rayon, en neuf morceaux, bord
//  effiloché et ombre compris, puis gardée : à l'écran, il ne reste qu'une image
//  dont les bords et le cœur se répètent. Ni filtre, ni fondu, ni masque pendant
//  un défilement ou un geste. Les images viennent de
//  src/marketing/render-theme-felt.cjs, qui connaît les mêmes cotes.
//

import SwiftUI

/// L'ombre courte d'une pièce : flou et descente en points, opacité.
struct FeltLift: Hashable {
    let blur, drop, opacity: CGFloat

    static let card = FeltLift(blur: 18, drop: 6, opacity: 0.42)
    static let button = FeltLift(blur: 12, drop: 4, opacity: 0.45)
    static let piece = FeltLift(blur: 9, drop: 3, opacity: 0.3)
    static let badge = FeltLift(blur: 3, drop: 1, opacity: 0.3)

    /// La place de l'ombre et des brins autour de la pièce.
    var bleed: CGFloat { max(blur + drop, FeltMaterial.room) }
}

@MainActor
enum FeltMaterial {
    /// La trame et les bords se répètent tous les 144 points.
    static let tile: CGFloat = 144
    /// La place des brins autour d'une pièce, dans les images des bords.
    nonisolated static let room: CGFloat = 4

    /// Une pièce en neuf morceaux : l'image, ses coins et son débord, en points.
    final class Piece {
        let image: CGImage
        let corner, bleed: CGFloat

        init(image: CGImage, corner: CGFloat, bleed: CGFloat) {
            (self.image, self.corner, self.bleed) = (image, corner, bleed)
        }
    }

    private struct Key: Equatable {
        let radius: CGFloat, height: CGFloat?, tone: UInt32, grain: Double, lift: FeltLift, scale: CGFloat
    }

    /// Les pièces déjà dessinées, de la plus ancienne à la plus récente. Pas de NSCache : quand
    /// la mémoire manque, il jette une pièce entre deux images, et on la redessinerait sans fin.
    private static var pieces: [(key: Key, piece: Piece)] = []
    /// Un écran en montre une douzaine, le jour et la nuit le double ; un verre
    /// ou une boisson de plus ne chasse que la plus ancienne.
    static let capacity = 40

    /// `height` : la hauteur exacte d'une capsule, qui n'a pas de bord vertical à répéter.
    static func piece(radius: CGFloat, height: CGFloat? = nil, tone: FeltTone, grain: Double, lift: FeltLift, scale: CGFloat) -> Piece {
        let key = Key(radius: radius, height: height, tone: tone.hex, grain: grain, lift: lift, scale: scale)
        if let index = pieces.lastIndex(where: { $0.key == key }) {
            let known = pieces[index]
            if index < pieces.count - 1 { pieces.append(pieces.remove(at: index)) }
            return known.piece
        }
        let made = draw(key, tone: tone)
        if pieces.count == capacity { pieces.removeFirst() }
        pieces.append((key, made))
        return made
    }

    private static func draw(_ key: Key, tone: FeltTone) -> Piece {
        // Tout en pixels entiers : un demi-pixel laisserait un trait entre deux morceaux.
        let edge = Edge.nearest(to: key.radius)
        let ratio = key.radius / edge.radius
        let corner = Int(((edge.radius + room) * ratio * key.scale).rounded())
        let middle = Int(tile * key.scale)
        let outside = room * ratio
        let width = middle + 2 * corner
        let height = key.height.map { Int((($0 + 2 * outside) * key.scale).rounded()) } ?? width

        let shape = Bitmap(width: width, height: height)
        shape.nineSlices(of: asset("FeltEdge\(Int(edge.radius))"), corner: Int((edge.radius + room) * 3), into: corner)
        let mask = shape.image
        let cloth = Bitmap(width: width, height: height)
        cloth.weave(tone, grain: key.grain, scale: key.scale)
        cloth.cut(with: mask)

        let margin = Int(((key.lift.bleed - outside) * key.scale).rounded(.up))
        let piece = Bitmap(width: width + 2 * margin, height: height + 2 * margin)
        piece.drop(key.lift, scale: key.scale)
        piece.draw(cloth.image, x: margin, y: margin)
        return Piece(image: piece.image, corner: CGFloat(corner + margin) / key.scale, bleed: CGFloat(margin) / key.scale + outside)
    }

    /// Les bords préparés, par rayon ; un autre rayon prend le plus proche, à l'échelle.
    private struct Edge {
        let radius: CGFloat

        static func nearest(to radius: CGFloat) -> Edge {
            Edge(radius: [9, 14, 18, 22, 26].min { abs($0 - radius) < abs($1 - radius) } ?? 18)
        }
    }

    // MARK: - Le fond

    private struct Look: Equatable {
        let isNight, isPlain: Bool
        let scale: CGFloat
    }

    /// Un seul fond en mémoire : celui de l'apparence en cours, à la plus grande taille vue.
    private static var wallpaper: (look: Look, size: CGSize, image: CGImage)?

    /// Le ciel et la mer, au moins à cette taille. À poser par le bas et par le milieu :
    /// une feuille plus petite reçoit le même fond, et la tirer ne redessine rien.
    /// `isPlain` : sans trame sous les textes du ciel.
    static func wallpaper(size: CGSize, palette: FeltPalette, isPlain: Bool, scale: CGFloat) -> CGImage {
        let look = Look(isNight: palette.isNight, isPlain: isPlain, scale: scale)
        var full = size
        if let known = wallpaper {
            full = CGSize(width: max(size.width, known.size.width), height: max(size.height, known.size.height))
            if known.look == look, known.size == full { return known.image }
        }
        let sheet = Bitmap(width: Int((full.width * scale).rounded()), height: Int((full.height * scale).rounded()))
        sheet.weave(palette.sky, grain: isPlain ? 0 : 1, scale: scale)
        for (index, wave) in FeltSea.waves.enumerated() {
            sheet.wave(wave, tone: palette.sea[index], thread: palette.seaStitch[index], scale: scale)
        }
        let image = sheet.image
        wallpaper = (look, full, image)
        return image
    }

    // MARK: - Les images

    private static var assets: [String: CGImage] = [:]

    fileprivate static func asset(_ name: String) -> CGImage {
        if let known = assets[name] { return known }
        #if os(macOS)
        let image = NSImage(named: name)?.cgImage(forProposedRect: nil, context: nil, hints: nil)
        #else
        let image = UIImage(named: name)?.cgImage
        #endif
        guard let image else { preconditionFailure("\(name) manque dans CardAssets.xcassets") }
        assets[name] = image
        return image
    }
}

/// Les trois vagues cousues du bas de l'écran, du fond vers l'avant. Hauteurs
/// depuis le bas, en points : celles de la maquette, à peine retouchées pour que
/// chaque couture évite les brins de la vague de devant et les points de page.
enum FeltSea {
    struct Wave {
        let height, swell, length, phase: CGFloat

        /// La hauteur de la crête à l'abscisse `x`.
        func crest(at x: CGFloat) -> CGFloat {
            height - sin(x / length + phase) * swell - sin(x / (length * 0.47) + phase * 2) * swell * 0.22
        }
    }

    static let waves = [Wave(height: 118, swell: 9, length: 58, phase: 0.4), Wave(height: 84, swell: 7, length: 74, phase: 1.6),
                        Wave(height: 46, swell: 6, length: 52, phase: 4.1)]
    /// De la crête à sa couture.
    static let seam: CGFloat = 16
    /// Au-dessus, brins compris, il n'y a que du ciel.
    static let top: CGFloat = 145
}

// MARK: - Le dessin

/// Une image en pixels, origine en haut à gauche, y vers le bas.
@MainActor
private final class Bitmap {
    let width, height: Int
    private let context: CGContext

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

    private func color(_ tone: FeltTone, _ alpha: CGFloat = 1) -> CGColor {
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
        let cloth = Bitmap(width: width + 2 * Int(margin), height: height - top)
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
        let strip = Bitmap(width: Int(288 * scale), height: Int(26 * scale))
        strip.context.draw(FeltMaterial.asset("FeltCrest"), in: strip.bounds)
        let columns = strip.image
        let mask = Bitmap(width: size.width, height: size.height)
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

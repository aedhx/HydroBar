//
//  FeltMaterial.swift
//  HydroBarUI
//
//  La matière du thème Feutrine (spec 2026-12-24 § 3), iPhone et Mac. Chaque
//  pièce est dessinée une fois par couleur et par rayon, en neuf morceaux, bord
//  effiloché et ombre compris, puis gardée : à l'écran, il ne reste qu'une image
//  dont les bords et le cœur se répètent. Ni filtre, ni fondu, ni masque pendant
//  un défilement ou un geste. Les images viennent de
//  src/marketing/render-theme-felt.cjs, qui connaît les mêmes cotes. Ce qui est
//  dessiné vit dans FeltReserve.swift ; la mer est dans FeltWallpaper.swift.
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

enum FeltMaterial {
    /// La trame et les bords se répètent tous les 144 points.
    static let tile: CGFloat = 144
    /// La place des brins autour d'une pièce, dans les images des bords.
    static let room: CGFloat = 4

    // MARK: - Une pièce

    /// Une pièce en neuf morceaux : l'image, ses coins et son débord, en points.
    struct Piece {
        let image: CGImage
        let corner, bleed: CGFloat
    }

    /// Dessinée sur-le-champ (quelques millisecondes) si elle n'est pas prête ; nil si l'image est impossible.
    /// `height` : la hauteur exacte d'une capsule, qui n'a pas de bord vertical à répéter.
    @MainActor
    static func piece(radius: CGFloat, height: CGFloat? = nil, tone: FeltTone, grain: Double, lift: FeltLift, scale: CGFloat) -> Piece? {
        let cut = Cut(radius: radius, height: height, lift: lift, scale: scale)
        return FeltReserve.shared.images(cut.key(tone, grain), draw: { try cut.draw(tone, grain) })
            .map { Piece(image: $0[0], corner: cut.corner, bleed: cut.bleed) }
    }

    /// Un carré de feutrine qui se répète.
    @MainActor
    static func cloth(_ tone: FeltTone, grain: Double, scale: CGFloat, atOnce: Bool) -> CGImage? {
        FeltReserve.shared.awaited(.cloth(tone: tone.hex, grain: grain, scale: scale), atOnce: atOnce) { try weave(tone, grain, scale) }?.first
    }

    @MainActor
    static func prepareCloth(_ tone: FeltTone, grain: Double, scale: CGFloat) {
        FeltReserve.shared.prepare(.cloth(tone: tone.hex, grain: grain, scale: scale)) { try weave(tone, grain, scale) }
    }

    /// Le ciel et la mer, dessinés à côté avant qu'une vue ne les demande.
    @MainActor
    static func prepareWallpaper(_ palette: FeltPalette, width: CGFloat, isPlain: Bool, scale: CGFloat) {
        for grain in isPlain ? [0] : [1, FeltFill.grain] { prepareCloth(palette.sky, grain: grain, scale: scale) }
        FeltSea.prepare(palette, width: width, isPlain: isPlain, scale: scale)
    }

    /// Les pièces qu'Aujourd'hui montre toujours.
    @MainActor
    static func preparePieces(_ palette: FeltPalette, isPlain: Bool, scale: CGFloat) {
        let pieces: [(FeltShape, FeltTone, Double, FeltLift)] = [
            (.card, palette.card, FeltFill.cardGrain, .card), (.plate, palette.plate, FeltFill.grain, .piece),
            (.key, palette.key, FeltFill.grain, .piece), (.key, palette.action, FeltFill.grain, .piece),
            (.key, palette.action, FeltFill.grain, .button), (.key, palette.actionPressed, FeltFill.grain, .badge)
        ]
        for case (.rounded(let radius), let tone, let grain, let lift) in pieces {
            let cut = Cut(radius: radius, height: nil, lift: lift, scale: scale), grain = isPlain ? 0 : grain
            FeltReserve.shared.prepare(cut.key(tone, grain)) { try cut.draw(tone, grain) }
        }
    }

    static func weave(_ tone: FeltTone, _ grain: Double, _ scale: CGFloat) throws -> [CGImage] {
        let side = Int(tile * scale), bitmap = try FeltBitmap(width: side, height: side)
        bitmap.weave(tone, grain: grain, scale: scale)
        return [try bitmap.image()]
    }

    /// La découpe d'une pièce, tout en pixels entiers : un demi-pixel laisserait un trait entre deux morceaux.
    struct Cut {
        let radius: CGFloat, height: CGFloat?, lift: FeltLift, scale: CGFloat

        /// Les bords préparés, par rayon ; un autre rayon prend le plus proche, à l'échelle.
        private var edge: CGFloat { [9, 14, 18, 22, 26].min { abs($0 - radius) < abs($1 - radius) } ?? 18 }
        private var outside: CGFloat { room * radius / edge }
        private var corners: Int { Int(((edge + room) * radius / edge * scale).rounded()) }
        private var margin: Int { Int(((lift.bleed - outside) * scale).rounded(.up)) }

        var corner: CGFloat { CGFloat(corners + margin) / scale }
        var bleed: CGFloat { CGFloat(margin) / scale + outside }

        func key(_ tone: FeltTone, _ grain: Double) -> FeltKey {
            .piece(radius: radius, height: height, tone: tone.hex, grain: grain, lift: lift, scale: scale)
        }

        func draw(_ tone: FeltTone, _ grain: Double) throws -> [CGImage] {
            guard let border = assets["FeltEdge\(Int(edge))"] else { throw FeltDrawingError() }
            let width = Int(tile * scale) + 2 * corners
            let height = height.map { Int((($0 + 2 * outside) * scale).rounded()) } ?? width

            let shape = try FeltBitmap(width: width, height: height)
            shape.nineSlices(of: border, corner: Int((edge + room) * 3), into: corners)
            let cloth = try FeltBitmap(width: width, height: height)
            cloth.weave(tone, grain: grain, scale: scale)
            cloth.cut(with: try shape.image())

            let piece = try FeltBitmap(width: width + 2 * margin, height: height + 2 * margin)
            piece.drop(try cloth.image(), x: margin, y: margin, lift, scale: scale)
            return [try piece.image()]
        }
    }

    // MARK: - Les images du catalogue

    static let assetNames = ["FeltTile", "FeltFibres", "FeltEdge9", "FeltEdge14", "FeltEdge18", "FeltEdge22", "FeltEdge26", "FeltCrest"]

    /// Lues une fois, par le premier dessin.
    static let assets: [String: CGImage] = Dictionary(uniqueKeysWithValues: assetNames.compactMap { name in
        #if os(macOS)
        let image = NSImage(named: name)?.cgImage(forProposedRect: nil, context: nil, hints: nil)
        #else
        let image = UIImage(named: name)?.cgImage
        #endif
        return image.map { (name, $0) }
    })
}

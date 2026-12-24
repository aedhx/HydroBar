//
//  LandscapeView.swift
//  HydroBar
//
//  Le paysage du mois en feutrine (spec 2026-12-23-paysage-feutrine-design.md
//  § 4) : les pièces cousues du fond vers le premier plan, la goutte, et la
//  prochaine pièce en pointillés. Une trentaine de pièces ombrées coûteraient
//  trop à chaque image : l'écran montre un rendu, refait quand il change.
//

import SwiftUI

/// Tout ce que le dessin montre. `Equatable` : l'image n'est refaite que
/// lorsqu'il change.
struct LandscapePicture: Equatable {
    let scene: Landscape
    let sewn: [String]
    /// La pièce à venir, en pointillés.
    var next: String?
}

extension LandscapeState {
    /// La carte partagée ne montre que ce qui est cousu ; l'écran, la suite aussi.
    func picture(showsNext: Bool) -> LandscapePicture {
        LandscapePicture(scene: scene, sewn: sewn, next: showsNext ? next : nil)
    }
}

/// Le paysage d'un mois, en image. Rien pour un lieu qui n'est pas dessiné.
struct LandscapeView: View {
    let picture: LandscapePicture
    /// Une date quelconque du mois, pour VoiceOver.
    let month: Date
    /// Le côté de l'image, en pixels : moins pour une vignette.
    var side: CGFloat = LandscapeArt.side

    @State private var rendered: (picture: LandscapePicture, image: CGImage)?

    var body: some View {
        if let art = LandscapeArt.bundled(picture.scene.place) {
            ZStack {
                // Le ciel attend l'image, jamais un cadre blanc.
                art.colors["sky1"]?[picture.scene.light].map { FeltTint(hex: $0).color }
                if let image = LandscapeRenderer.known(picture, side: side) ?? rendered?.image {
                    Image(decorative: image, scale: 1).resizable().interpolation(.high)
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .task(id: picture) {
                if let image = LandscapeRenderer.image(picture, art: art, side: side) { rendered = (picture, image) }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isImage)
            .accessibilityLabel(Text(verbatim: LandscapeText.spoken(picture, month: month)))
        }
    }
}

/// Le dessin vivant, au repère de 1 080 de côté.
struct LandscapeDrawing: View {
    static let size = CGSize(width: LandscapeArt.side, height: LandscapeArt.side)

    let art: LandscapeArt
    let picture: LandscapePicture

    var body: some View {
        let sewn = Set(picture.sewn)
        ZStack {
            ForEach(Array(art.layers.enumerated()), id: \.offset) { _, layer in
                if let drop = layer.drop {
                    FeltMascot(frame: drop.rect)
                } else if layer.piece.map(sewn.contains) ?? true {
                    LandscapeLayer(shapes: layer.shapes, art: art, light: picture.scene.light)
                } else if layer.piece == picture.next {
                    // À sa place dans l'empilement : ce qui sera caché ne se dessine pas.
                    LandscapeDashes(path: layer.outline)
                }
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipped()
    }
}

/// Une pièce entière, ou un morceau de décor.
struct LandscapeLayer: View {
    let shapes: [LandscapeArt.Shape]
    let art: LandscapeArt
    let light: LandscapeLight

    var body: some View {
        ZStack {
            ForEach(Array(shapes.enumerated()), id: \.offset) { _, shape in
                if let hex = art.colors[shape.role]?[light] {
                    LandscapePatch(shape: shape, path: Path(shape.path), tint: FeltTint(hex: hex))
                }
            }
        }
        .frame(width: LandscapeDrawing.size.width, height: LandscapeDrawing.size.height)
    }
}

/// Une couleur du dessin, et celles de sa tranche.
struct FeltTint {
    let color: Color
    /// La tranche du feutre, dans l'ombre.
    let edge: Color
    /// À part : sous la trame, une couleur translucide la laisserait voir seule.
    let opacity: Double

    init(hex: String) {
        let value = UInt64(hex, radix: 16) ?? 0
        let hasAlpha = hex.count == 8
        let rgb = hasAlpha ? value >> 8 : value
        let channels = [rgb >> 16 & 0xFF, rgb >> 8 & 0xFF, rgb & 0xFF].map { Double($0) / 255 }
        opacity = hasAlpha ? Double(value & 0xFF) / 255 : 1
        color = Color(red: channels[0], green: channels[1], blue: channels[2])
        // Assombrie vers le bleu nuit des ombres, jamais vers le gris.
        let night = [0.02, 0.05, 0.16]
        let mixed = zip(channels, night).map { $0 * 0.62 + $1 * 0.38 }
        edge = Color(red: mixed[0], green: mixed[1], blue: mixed[2])
    }
}

/// Un tracé dans sa matière.
private struct LandscapePatch: View {
    let shape: LandscapeArt.Shape
    let path: Path
    let tint: FeltTint

    var body: some View {
        patch
            .opacity(tint.opacity)
            // Une lueur éclaire ce qu'elle touche, elle ne le voile pas.
            .blendMode(shape.kind == .glow ? .screen : .normal)
    }

    @ViewBuilder private var patch: some View {
        switch shape.kind {
        case .sheet: felt(shadow: 12, offset: -5, thickness: 0, relief: 1)
        case .felt:
            let size = min(path.boundingRect.width, path.boundingRect.height)
            felt(shadow: min(9, max(2.5, size * 0.09)), offset: min(7, max(2, size * 0.07)),
                 thickness: min(5, max(1, size * 0.045)), relief: min(1, max(0.35, size / 90)))
        case .flat: felt(shadow: 0, offset: 0, thickness: 0, relief: 0)
        case .thread: thread
        case .stitch:
            let width = shape.width ?? 4
            path.stroke(tint.color, style: StrokeStyle(lineWidth: width, lineCap: .round, dash: [width * 4.2, width * 3]))
        case .glow:
            let bounds = path.boundingRect
            RadialGradient(colors: [tint.color, tint.color.opacity(0)], center: .center, startRadius: 0, endRadius: bounds.width / 2)
                .frame(width: bounds.width, height: bounds.height)
                .position(x: bounds.midX, y: bounds.midY)
        }
    }

    /// `FeltPiece` dans un cadre à la mesure du tracé : une fleur ne coûte pas
    /// le prix d'une montagne.
    private func felt(shadow: CGFloat, offset: CGFloat, thickness: CGFloat, relief: CGFloat) -> some View {
        let bounds = path.boundingRect
        let local = path.offsetBy(dx: -bounds.minX, dy: -bounds.minY)
        return ZStack {
            if thickness > 0 { local.offsetBy(dx: 0, dy: thickness).fill(tint.edge) }
            if relief > 0 { FeltFuzz.path(along: shape.path).offsetBy(dx: -bounds.minX, dy: -bounds.minY).stroke(tint.color, lineWidth: 1.1) }
            FeltPiece(path: local, color: tint.color, shadowRadius: shadow, shadowOffset: offset, weave: 0.6)
            if relief > 0 { FeltRelief(path: local, strength: relief) }
        }
        .frame(width: bounds.width, height: bounds.height)
        .position(x: bounds.midX, y: bounds.midY)
    }

    private var thread: some View {
        let width = shape.width ?? 4
        let style = StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
        return ZStack {
            path.offsetBy(dx: 0, dy: width * 0.3).stroke(tint.edge, style: style)
            path.stroke(tint.color, style: style)
        }
    }
}

/// Le bord bombé d'une pièce : clair du côté de la lumière, sombre à l'opposé.
private struct FeltRelief: View {
    let path: Path
    let strength: CGFloat

    var body: some View {
        ZStack {
            ForEach([9.0, 5.0, 2.5], id: \.self) { width in
                let line = width * strength
                path.offsetBy(dx: line * 0.22, dy: line * 0.4).stroke(.white.opacity(0.13), lineWidth: line)
                path.offsetBy(dx: -line * 0.22, dy: -line * 0.4).stroke(FeltColor.shadow.opacity(0.1), lineWidth: line)
            }
        }
        .clipShape(path)
    }
}

/// Le duvet d'un bord coupé : de courts brins de part et d'autre du tracé.
/// Toujours les mêmes, d'un rendu à l'autre.
enum FeltFuzz {
    static func path(along segments: [LandscapeArt.Segment]) -> Path {
        var state: UInt64 = 0x9E37_79B9
        func random() -> Double {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Double(state >> 40) / Double(1 << 24)
        }
        return Path { path in
            for point in points(along: segments, every: 4) {
                let angle = random() * 2 * .pi
                let length = 1.5 + random() * 3
                let x = cos(angle) * length, y = sin(angle) * length
                path.move(to: CGPoint(x: point.x - x, y: point.y - y))
                path.addQuadCurve(to: CGPoint(x: point.x + x, y: point.y + y),
                                  control: CGPoint(x: point.x + y * 0.5, y: point.y - x * 0.5))
            }
        }
    }

    private static func points(along segments: [LandscapeArt.Segment], every step: Double) -> [CGPoint] {
        var result: [CGPoint] = []
        var here = LandscapeArt.Point(x: 0, y: 0), start = here
        func walk(length: Double, _ at: (Double) -> CGPoint) {
            let count = max(Int(length / step), 1)
            for index in 0..<count { result.append(at(Double(index) / Double(count))) }
        }
        func line(to end: LandscapeArt.Point) {
            let from = here
            walk(length: hypot(end.x - from.x, end.y - from.y)) {
                CGPoint(x: from.x + (end.x - from.x) * $0, y: from.y + (end.y - from.y) * $0)
            }
            here = end
        }
        for segment in segments {
            switch segment {
            case .move(let to): (here, start) = (to, to)
            case .line(let to): line(to: to)
            case .close: line(to: start)
            case .curve(let one, let two, let to):
                let from = here
                let length = hypot(one.x - from.x, one.y - from.y) + hypot(two.x - one.x, two.y - one.y) + hypot(to.x - two.x, to.y - two.y)
                walk(length: length * 0.9) { t in
                    let u = 1 - t
                    let a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t
                    return CGPoint(x: a * from.x + b * one.x + c * two.x + d * to.x, y: a * from.y + b * one.y + c * two.y + d * to.y)
                }
                here = to
            }
        }
        return result
    }
}

/// La pièce à venir : crème sur bleu nuit, lisible sur les trois lumières. Le
/// trait suit la taille de la pièce : une fleur n'a pas les points d'un lac.
struct LandscapeDashes: View {
    static let edgeOpacity = 0.8

    let path: Path

    var body: some View {
        let bounds = path.boundingRect
        let width = min(6, max(3.5, max(bounds.width, bounds.height) / 40))
        let dash = [width * 2.6, width * 2.8]
        ZStack {
            path.stroke(FeltColor.shadow.opacity(Self.edgeOpacity), style: StrokeStyle(lineWidth: width + 4, lineCap: .round, lineJoin: .round, dash: dash))
            path.stroke(FeltColor.cream, style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round, dash: dash))
        }
    }
}

extension Path {
    init(_ segments: [LandscapeArt.Segment]) {
        self.init { path in
            func point(_ point: LandscapeArt.Point) -> CGPoint { CGPoint(x: point.x, y: point.y) }
            for segment in segments {
                switch segment {
                case .move(let to): path.move(to: point(to))
                case .line(let to): path.addLine(to: point(to))
                case .curve(let one, let two, let to): path.addCurve(to: point(to), control1: point(one), control2: point(two))
                case .close: path.closeSubpath()
                }
            }
        }
    }
}

extension LandscapeArt.Layer {
    /// La silhouette de la pièce entière : ses matières et ses fils réunis.
    var silhouette: Path {
        shapes.reduce(Path()) { whole, shape in
            let path = Path(shape.path)
            switch shape.kind {
            case .sheet, .felt: return whole.isEmpty ? path : whole.union(path)
            case .thread:
                let line = path.strokedPath(StrokeStyle(lineWidth: shape.width ?? 4, lineCap: .round, lineJoin: .round))
                return whole.isEmpty ? line : whole.union(line)
            case .flat, .stitch, .glow: return whole
            }
        }
    }

    /// Son contour, un peu au large : les pétales d'un bouquet n'en font qu'un,
    /// et les creux de l'intérieur n'y sont pas.
    var outline: Path {
        let shape = silhouette
        let isSmall = max(shape.boundingRect.width, shape.boundingRect.height) < 400
        let wide = shape.union(shape.strokedPath(StrokeStyle(lineWidth: isSmall ? 26 : 12, lineCap: .round, lineJoin: .round)))
        var contours: [Path] = []
        wide.forEach { element in
            if case .move = element { contours.append(Path()) }
            guard !contours.isEmpty else { return }
            switch element {
            case .move(let to): contours[contours.count - 1].move(to: to)
            case .line(let to): contours[contours.count - 1].addLine(to: to)
            case .quadCurve(let to, let control): contours[contours.count - 1].addQuadCurve(to: to, control: control)
            case .curve(let to, let one, let two): contours[contours.count - 1].addCurve(to: to, control1: one, control2: two)
            case .closeSubpath: contours[contours.count - 1].closeSubpath()
            }
        }
        let frames = contours.map(\.boundingRect)
        return contours.enumerated().reduce(into: Path()) { outline, contour in
            let isInside = frames.enumerated().contains { $0.offset != contour.offset && $0.element.contains(frames[contour.offset]) }
            if !isInside { outline.addPath(contour.element) }
        }
    }
}

@MainActor
enum LandscapeRenderer {
    private struct Key: Equatable {
        let picture: LandscapePicture
        let side: CGFloat
    }

    /// Les derniers rendus : le même mois sert à plusieurs écrans.
    private static var recent: [(key: Key, image: CGImage)] = []
    private static let recentLimit = 6

    static func known(_ picture: LandscapePicture, side: CGFloat) -> CGImage? {
        let key = Key(picture: picture, side: side)
        return recent.first { $0.key == key }?.image
    }

    /// - Parameter side: le côté de l'image, en pixels.
    static func image(_ picture: LandscapePicture, art: LandscapeArt, side: CGFloat = LandscapeArt.side) -> CGImage? {
        if let image = known(picture, side: side) { return image }
        let renderer = ImageRenderer(content: LandscapeDrawing(art: art, picture: picture))
        renderer.scale = side / LandscapeArt.side
        renderer.isOpaque = true
        guard let image = renderer.cgImage else { return nil }
        recent = [(Key(picture: picture, side: side), image)] + recent.prefix(recentLimit - 1)
        return image
    }
}

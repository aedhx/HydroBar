//
//  FeltFill.swift
//  HydroBarUI
//
//  Les vues de la Feutrine, communes à l'iPhone et au popover du Mac : une
//  pièce (`FeltFill`), une couture (`FeltSeam`), un aplat de feutrine (`FeltCloth`).
//  Leur dessin est dans FeltMaterial.swift ; le fond de l'écran, dans FeltWallpaper.swift.
//

import SwiftUI

private struct KeepsFeltGrainKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    /// Un aperçu posé dans les Réglages, où le contraste est relevé pour les gris du système :
    /// sa trame reste, sauf si la personne a demandé « Augmenter le contraste ».
    var keepsFeltGrain: Bool {
        get { self[KeepsFeltGrainKey.self] }
        set { self[KeepsFeltGrainKey.self] = newValue }
    }

    /// Sans trame (« Augmenter le contraste »).
    var isFeltPlain: Bool { colorSchemeContrast == .increased && !keepsFeltGrain }
}

/// La découpe d'une pièce. Les coins sont des arcs de cercle, comme les bords préparés.
enum FeltShape: Hashable {
    case rounded(CGFloat), capsule

    static let card = FeltShape.rounded(26)
    static let plate = FeltShape.rounded(18)
    static let key = FeltShape.rounded(14)
}

extension FeltPalette {
    static func of(_ scheme: ColorScheme) -> FeltPalette { scheme == .dark ? night : day }
}

/// Une pièce de feutrine, à poser en fond : l'aplat, la trame, le bord à peine
/// effiloché, l'ombre courte et, là où la spec le dit, une couture.
/// L'ombre et les brins dépassent du cadre : ne pas découper la vue après elle.
struct FeltFill: View {
    /// La trame d'une pièce, puis celle de la grande carte ; 1 pour le fond de l'écran.
    static let grain = 0.45, cardGrain = 0.3

    let shape: FeltShape
    private let day, night: FeltTone
    private let grain: Double
    private let lift: FeltLift
    private let stitch: KeyPath<FeltPalette, FeltTone>?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isFeltPlain) private var isPlain
    @Environment(\.displayScale) private var scale

    /// Une couleur de la palette, de jour ou de nuit.
    init(_ shape: FeltShape, _ role: KeyPath<FeltPalette, FeltTone>, grain: Double = FeltFill.grain, lift: FeltLift = .piece,
         stitch: KeyPath<FeltPalette, FeltTone>? = nil) {
        self.init(shape, day: FeltPalette.day[keyPath: role], night: FeltPalette.night[keyPath: role], grain: grain, lift: lift, stitch: stitch)
    }

    /// Une couleur à soi, la même jour et nuit (la teinte d'une boisson).
    init(_ shape: FeltShape, tone: FeltTone, grain: Double = FeltFill.grain, lift: FeltLift = .piece) {
        self.init(shape, day: tone, night: tone, grain: grain, lift: lift, stitch: nil)
    }

    private init(_ shape: FeltShape, day: FeltTone, night: FeltTone, grain: Double, lift: FeltLift, stitch: KeyPath<FeltPalette, FeltTone>?) {
        (self.shape, self.day, self.night) = (shape, day, night)
        (self.grain, self.lift, self.stitch) = (grain, lift, stitch)
    }

    var body: some View {
        cloth
            .overlay {
                if let stitch, case .rounded(let radius) = shape {
                    FeltSeam(radius: radius, style: lift == .card ? .card : .button, stitch)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var tone: FeltTone { scheme == .dark ? night : day }

    /// La matière est toujours pleine : l'opacité d'une couleur porte sur la pièce entière.
    private var cloth: some View { cut.opacity(tone.alpha) }

    @ViewBuilder private var cut: some View {
        switch shape {
        case .rounded(let radius):
            image(piece(radius: radius), radius: radius)
        case .capsule:
            GeometryReader { proxy in
                // Au pixel : une hauteur qui varie d'un millième ne redessine rien.
                let height = (proxy.size.height * scale).rounded() / scale
                if height > 0 {
                    image(piece(radius: height / 2, height: height), radius: height / 2)
                        .frame(width: max(proxy.size.width, height), height: height)
                        .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                }
            }
        }
    }

    private func piece(radius: CGFloat, height: CGFloat? = nil) -> FeltMaterial.Piece? {
        FeltMaterial.piece(radius: radius, height: height, tone: tone, grain: isPlain ? 0 : grain, lift: lift, scale: scale)
    }

    /// Sans image (plus de mémoire), l'aplat de la même couleur.
    @ViewBuilder private func image(_ piece: FeltMaterial.Piece?, radius: CGFloat) -> some View {
        if let piece {
            let corner = piece.corner
            Image(decorative: piece.image, scale: scale)
                .resizable(capInsets: EdgeInsets(top: corner, leading: corner, bottom: corner, trailing: corner), resizingMode: .tile)
                .padding(-piece.bleed)
        } else {
            RoundedRectangle(cornerRadius: radius).fill(Color(FeltTone(tone.hex)))
        }
    }
}

/// Un aplat de feutrine sans bord, qui remplit son cadre : le feutre uni d'un fond.
struct FeltCloth: View {
    private let role: KeyPath<FeltPalette, FeltTone>
    private let grain: Double
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isFeltPlain) private var isPlain
    @Environment(\.displayScale) private var scale
    @Environment(\.drawsFeltAtOnce) private var atOnce

    init(_ role: KeyPath<FeltPalette, FeltTone>, grain: Double = FeltFill.grain) { (self.role, self.grain) = (role, grain) }

    var body: some View {
        let tone = FeltPalette.of(scheme)[keyPath: role]
        ZStack {
            Color(tone)
            if let tile = FeltMaterial.cloth(tone, grain: isPlain ? 0 : grain, scale: scale, atOnce: atOnce) {
                Image(decorative: tile, scale: scale).resizable(resizingMode: .tile).transition(.opacity)
            }
        }
    }
}

/// Une couture : le creux du fil, puis le fil. En rond à l'intérieur d'une
/// pièce (`radius`), ou droite dans son cadre.
struct FeltSeam: View {
    struct Style: Hashable {
        let gap, width: CGFloat
        let dash: [CGFloat]
        /// De combien l'ombre du fil descend.
        var drop: CGFloat = 1.4

        static let card = Style(gap: 8, width: 2, dash: [9, 8])
        static let button = Style(gap: 6, width: 1.9, dash: [7, 6])
        static let hairline = Style(gap: 0, width: 1.8, dash: [7, 7])
        static let divider = Style(gap: 0, width: 1.5, dash: [5, 5])
    }

    private let radius: CGFloat?
    private let style: Style
    private let role: KeyPath<FeltPalette, FeltTone>
    @Environment(\.colorScheme) private var scheme

    init(radius: CGFloat? = nil, style: Style, _ role: KeyPath<FeltPalette, FeltTone>) {
        (self.radius, self.style, self.role) = (radius, style, role)
    }

    var body: some View {
        GeometryReader { proxy in
            let (path, length) = trace(proxy.size)
            let dash = Self.fitted(style.dash, to: length)
            path.stroke(Color(FeltTone(0x050D29)).opacity(0.3), style: stroke(style.width + 1, dash)).offset(y: style.drop)
            path.stroke(Color(FeltPalette.of(scheme)[keyPath: role]), style: stroke(style.width, dash))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func stroke(_ width: CGFloat, _ dash: [CGFloat]) -> StrokeStyle {
        StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round, dash: dash)
    }

    private func trace(_ size: CGSize) -> (Path, CGFloat) {
        guard let radius else {
            let isWide = size.width >= size.height
            let path = Path { path in
                path.move(to: isWide ? CGPoint(x: 0, y: size.height / 2) : CGPoint(x: size.width / 2, y: 0))
                path.addLine(to: isWide ? CGPoint(x: size.width, y: size.height / 2) : CGPoint(x: size.width / 2, y: size.height))
            }
            // Un fil droit finit sur un point, pas sur un vide.
            return (path, max(size.width, size.height) + style.dash[1])
        }
        let rect = CGRect(origin: .zero, size: size).insetBy(dx: style.gap, dy: style.gap)
        guard rect.width > 0, rect.height > 0 else { return (Path(), 0) }
        let corner = max(2, min(radius - style.gap, rect.width / 2, rect.height / 2))
        return (Path(roundedRect: rect, cornerRadius: corner, style: .circular),
                2 * (rect.width + rect.height) - (8 - 2 * .pi) * corner)
    }

    /// Le même point, à peine plus long ou plus court, pour tomber juste au bout du fil.
    static func fitted(_ dash: [CGFloat], to length: CGFloat) -> [CGFloat] {
        let step = dash.reduce(0, +)
        guard length > step else { return dash }
        let factor = length / (length / step).rounded() / step
        return dash.map { $0 * factor }
    }
}

// MARK: - Selon le thème

/// Le fond d'un bouton ou d'une touche : l'aplat du Verre, ou une pièce de feutrine.
struct PieceFill<S: Shape>: View {
    private let shape: S
    private let color: Color
    private let felt: FeltFill
    @Environment(\.isFelt) private var isFelt

    init(_ shape: S, _ color: Color, felt: FeltFill) {
        (self.shape, self.color, self.felt) = (shape, color, felt)
    }

    var body: some View {
        if isFelt { felt } else { shape.fill(color) }
    }
}

/// Le liseré d'un bouton du Verre ; la feutrine n'en a pas, son bord suffit.
struct GlassRim<S: InsettableShape>: View {
    private let shape: S
    private let color: Color
    @Environment(\.isFelt) private var isFelt

    init(_ shape: S, _ color: Color) { (self.shape, self.color) = (shape, color) }

    var body: some View {
        if !isFelt { shape.strokeBorder(color, lineWidth: 1) }
    }
}

/// La découpe d'une pièce du Verre. Elle couperait les brins et l'ombre de la feutrine.
struct GlassClip<S: Shape>: ViewModifier {
    let shape: S
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        if isFelt { content } else { content.clipShape(shape) }
    }
}

#if os(iOS)
extension FeltTone {
    init(_ tint: DrinkTint) { self.init(tint.hex) }
}
#endif

//
//  FeltKit.swift
//  HydroBar
//
//  La matière des cartes de partage (spec Cartes en feutrine § 1.1 et 1.5) :
//  aplats, trame de feutrine, coutures et ombre courte. Les images viennent
//  de CardAssets.xcassets, préparées par src/marketing/render-cards.cjs.
//  Ni filtre calculé ni shader : `ImageRenderer` rend tout.
//

import SwiftUI

extension FeltCard {
    static let size = CGSize(width: width, height: height)
}

extension CardRect {
    var cgRect: CGRect { CGRect(x: x, y: y, width: width, height: height) }
}

enum FeltColor {
    static let cream = hex(0xFBF3E1)
    static let navy = hex(0x143A8C)
    static let night = hex(0x27306F)
    static let orange = hex(0xF2703F)
    static let yellow = hex(0xFFCF5C)
    static let paleBlue = hex(0xA9DCF0)
    static let water = hex(0x1C67D0)
    static let caption = hex(0xBFE2FF)
    static let goalLine = hex(0xFFB48F)
    static let paleStitch = hex(0xE9F9FF)
    static let blueStitch = hex(0x8FD0F7)
    static let starlight = hex(0xFFE9A8)
    static let shadow = hex(0x050D29)
    /// Du plus ancien jour (bleu clair) à aujourd'hui (bleu nuit).
    static let waves = [0x9FDCF2, 0x74C6EE, 0x4AA9EA, 0x2B87E3, 0x1C67D0, 0x174DB0, 0x143A8C].map(hex)

    static func hex(_ value: Int) -> Color {
        Color(red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
    }
}

/// Les polices des cartes : celles du site, sur iPhone comme sur Mac. Taille
/// fixe : une image partagée ignore Dynamic Type. Les écritures qu'elles n'ont
/// pas (japonais, chinois) passent par la police du système.
enum CardFont {
    static func display(_ size: CGFloat) -> Font {
        #if os(iOS)
        BrandFonts.display(size, weight: .heavy, relativeTo: .largeTitle)
        #else
        .custom(MacCardFonts.display, fixedSize: size)
        #endif
    }

    static func text(_ size: CGFloat) -> Font {
        #if os(iOS)
        BrandFonts.text(size, weight: .semibold, relativeTo: .body)
        #else
        .custom(MacCardFonts.text, fixedSize: size)
        #endif
    }
}

/// Une pièce de feutrine : l'aplat, la trame multipliée, l'ombre courte. La
/// trame est découpée avec l'aplat : posée tracé sur tracé, elle laisserait un
/// liseré clair sur le bord lissé.
///
/// `path` est dans le repère de la carte : la pièce se pose dans un cadre à la
/// taille de la carte (`FeltCard.size`), jamais dans un cadre à sa propre
/// taille. Au-delà de `bleed` autour de ce cadre, elle est coupée.
struct FeltPiece: View {
    let path: Path
    let color: Color
    var shadowRadius: CGFloat = 12
    var shadowOffset: CGFloat = -5
    /// L'échelle de la trame : plus fine pour les petites pièces d'un paysage.
    var weave: CGFloat = 1

    /// Débord de la matière autour du cadre : une vague qui sort de la carte
    /// garde son ombre jusqu'au bord.
    private static let bleed: CGFloat = 60

    var body: some View {
        ZStack {
            color
            Rectangle().fill(ImagePaint(image: Image("FeltTile"), scale: weave)).blendMode(.multiply)
        }
        .compositingGroup()
        .clipShape(path.offsetBy(dx: Self.bleed, dy: Self.bleed))
        .shadow(color: FeltColor.shadow.opacity(shadowRadius > 0 ? 0.5 : 0), radius: shadowRadius, y: shadowOffset)
        .padding(-Self.bleed)
    }
}

/// Une image découpée dans la feutrine (chiffre, anneau), teintée puis tramée.
struct FeltCutout: View {
    let asset: String
    let color: Color

    var body: some View {
        ZStack {
            color
            Rectangle().fill(ImagePaint(image: Image("FeltTile"))).blendMode(.multiply)
        }
        .compositingGroup()
        .mask { Image(asset).resizable() }
        .shadow(color: FeltColor.shadow.opacity(0.4), radius: 14, y: 6)
    }
}

/// Une couture en pointillés.
struct FeltStitch: View {
    let path: Path
    let color: Color
    var width: CGFloat = 5

    var body: some View {
        path.stroke(color.opacity(0.9), style: StrokeStyle(lineWidth: width, lineCap: .round, dash: [24, 17]))
    }
}

/// La goutte de l'icône, penchée, avec son ombre.
struct FeltMascot: View {
    let frame: CardRect

    var body: some View {
        Image("FeltDrop")
            .resizable()
            .interpolation(.high)
            .frame(width: frame.width, height: frame.height)
            .rotationEffect(.degrees(MilestoneScene.mascotTilt))
            .shadow(color: FeltColor.shadow.opacity(0.5), radius: 14, y: 14)
            .position(x: frame.midX, y: frame.midY)
    }
}

extension FeltWave {
    /// La ligne d'eau, d'un bord à l'autre de la carte, débordement compris.
    func line(offset: Double = 0) -> Path {
        Path { path in
            for x in stride(from: -40.0, through: FeltCard.width + 40, by: 20) {
                let point = CGPoint(x: x, y: y(at: x) + offset)
                if path.isEmpty { path.move(to: point) } else { path.addLine(to: point) }
            }
        }
    }

    /// La ligne d'eau, remplie jusqu'au bas de la carte.
    var body: Path {
        var path = line()
        path.addLine(to: CGPoint(x: FeltCard.width + 40, y: FeltCard.height + 40))
        path.addLine(to: CGPoint(x: -40, y: FeltCard.height + 40))
        path.closeSubpath()
        return path
    }
}

/// Une vague et sa couture.
struct FeltWaveView: View {
    let wave: FeltWave
    let color: Color
    let stitch: Color
    var shadowRadius: CGFloat = 12
    var shadowOffset: CGFloat = -5

    var body: some View {
        FeltPiece(path: wave.body, color: color, shadowRadius: shadowRadius, shadowOffset: shadowOffset)
        FeltStitch(path: wave.line(offset: 24), color: stitch)
    }
}

/// Rend une carte en image : 1 080 × 1 350, opaque, à l'identique partout.
@MainActor
enum FeltCardRenderer {
    static func image(_ card: some View) -> CGImage? {
        let renderer = ImageRenderer(content: card
            .frame(width: FeltCard.width, height: FeltCard.height)
            .clipped()
            .environment(\.dynamicTypeSize, .large)
            .environment(\.colorScheme, .light))
        renderer.scale = 1
        renderer.isOpaque = true
        return renderer.cgImage
    }
}

//
//  FeltWallpaper.swift
//  HydroBarUI
//
//  Le fond de la Feutrine : du feutre uni, et la mer cousue en bas là où l'écran
//  la laisse seule. Aucune encre ne se lit jour et nuit sur les trois bleus de la mer : rien ne
//  s'écrit ni ne défile dessus, sauf sur une plaque (`FeltSeaNote`).
//

import SwiftUI

/// Le ciel, abricot le jour et bleu nuit la nuit.
struct FeltWallpaperView: View {
    /// La mer, seulement si rien ne passe devant elle hors d'une carte fixe : ni texte
    /// posé à même le fond, ni liste qui défile. Faux : le feutre uni jusqu'en bas.
    let hasSea: Bool
    /// La nuit, trois petites étoiles en haut, si l'écran leur laisse la place.
    var hasStars = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Sur les 440 points de la maquette : à côté du titre et de la date, jamais dessous.
    private static let stars: [(x: CGFloat, y: CGFloat, radius: CGFloat)] = [(-124, 78, 5), (126, 108, 4), (96, 62, 3.5)]

    var body: some View {
        let palette = FeltPalette.of(scheme)
        GeometryReader { proxy in
            ZStack(alignment: .bottom) {
                // Une trame calme là où de petits textes s'écrivent dessus.
                FeltCloth(\.sky)
                if hasSea {
                    FeltCloth(\.sky, grain: 1)
                        .overlay(alignment: .bottom) { FeltSeaView(width: proxy.size.width) }
                        .transition(.opacity)
                }
                if hasStars, palette.isNight, typeSize <= .xLarge {
                    ForEach(Self.stars, id: \.x) { star in
                        FeltStar()
                            .fill(Color(palette.star))
                            .frame(width: star.radius * 2, height: star.radius * 2)
                            .shadow(color: Color(FeltTone(0x050D29)).opacity(0.55), radius: 3, y: 2)
                            .position(x: proxy.size.width / 2 + star.x, y: star.y)
                    }
                }
            }
        }
        .animation(.easeOut(duration: 0.25), value: hasSea)
        .animation(.easeOut(duration: 0.25), value: hasStars)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Un texte posé sur la mer : sur une plaque de feutrine. Le Verre n'a pas de mer, rien n'y change.
struct FeltSeaNote: ViewModifier {
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        if isFelt {
            content.minimumScaleFactor(0.7).padding(.horizontal, 16).padding(.vertical, 10).background { FeltFill(.plate, \.plate) }
        } else {
            content
        }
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
    /// La hauteur de l'image, brins et ombre de la première vague compris.
    static let height: CGFloat = 170

    /// La plus grande largeur demandée : une transition qui passe par un cadre plus petit ne redessine rien.
    @MainActor private static var widest: CGFloat = 0

    /// La mer sur fond transparent, à cette largeur au moins, ou nil si elle n'est pas prête.
    /// `isPlain` : sans trame (« Augmenter le contraste »).
    @MainActor
    static func image(_ palette: FeltPalette, width: CGFloat, isPlain: Bool, scale: CGFloat, atOnce: Bool) -> CGImage? {
        widest = max(widest, width)
        return FeltReserve.shared.awaited(key(palette, isPlain, scale), atOnce: atOnce, draw: drawing(palette, widest, isPlain, scale))?.first
    }

    @MainActor
    static func prepare(_ palette: FeltPalette, width: CGFloat, isPlain: Bool, scale: CGFloat) {
        widest = max(widest, width)
        FeltReserve.shared.prepare(key(palette, isPlain, scale), draw: drawing(palette, widest, isPlain, scale))
    }

    @MainActor
    private static func key(_ palette: FeltPalette, _ isPlain: Bool, _ scale: CGFloat) -> FeltKey {
        .sea(isNight: palette.isNight, isPlain: isPlain, width: widest, scale: scale)
    }

    static func drawing(_ palette: FeltPalette, _ width: CGFloat, _ isPlain: Bool, _ scale: CGFloat) -> FeltReserve.Drawing {
        {
            let sheet = try FeltBitmap(width: Int((width * scale).rounded()), height: Int((height * scale).rounded()))
            for (index, wave) in waves.enumerated() {
                try sheet.wave(wave, tone: palette.sea[index], thread: palette.seaStitch[index], grain: isPlain ? 0 : 1, scale: scale)
            }
            return [try sheet.image()]
        }
    }
}

/// La mer en bas de son cadre : les trois vagues en aplat, puis la feutrine une fois dessinée.
private struct FeltSeaView: View {
    let width: CGFloat
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.displayScale) private var scale
    @Environment(\.drawsFeltAtOnce) private var atOnce

    var body: some View {
        if width > 0 {
            let palette = FeltPalette.of(scheme)
            let image = FeltSea.image(palette, width: width, isPlain: contrast == .increased, scale: scale, atOnce: atOnce)
            FeltArrival(isReady: image != nil) {
                if let image { Image(decorative: image, scale: scale) }
            } flat: {
                ZStack {
                    ForEach(FeltSea.waves.indices, id: \.self) { index in
                        WaveShape(wave: FeltSea.waves[index]).fill(Color(palette.sea[index]))
                    }
                }
                .frame(width: width)
            }
            .frame(width: width, height: FeltSea.height, alignment: .leading)
            .clipped()
        }
    }

    private struct WaveShape: Shape {
        let wave: FeltSea.Wave

        func path(in rect: CGRect) -> Path {
            Path { path in
                path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
                for x in stride(from: 0, through: rect.width + 2, by: 2) { path.addLine(to: CGPoint(x: rect.minX + x, y: rect.maxY - wave.crest(at: x))) }
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            }
        }
    }
}

/// Une étoile à quatre branches, creux nets et pointes à peine arrondies.
struct FeltStar: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = min(rect.width, rect.height) / 2
        func point(_ angle: Double, _ reach: Double) -> CGPoint {
            CGPoint(x: rect.midX + cos(angle) * reach * radius, y: rect.midY + sin(angle) * reach * radius)
        }
        return Path { path in
            let points = (0..<4).flatMap { branch -> [CGPoint] in
                let angle = Double(branch) * .pi / 2
                return [point(angle - 0.12, 0.96), point(angle, 1), point(angle + 0.12, 0.96), point(angle + .pi / 4, 0.42)]
            }
            path.addLines(points)
            path.closeSubpath()
        }
    }
}

//
//  Wallpaper.swift
//  HydroBarBrand
//
//  Le fond d'écran du site, dessiné en vectoriel : dégradé vert-bleu,
//  deux taches de couleur, des rubans colorés et une tache marine floutés.
//

import SwiftUI

struct WallpaperView: View {
    var style: WallpaperStyle = .origin
    @Environment(\.isFelt) private var isFelt

    /// Feutrine : le ciel, en aplat en attendant la matière et la mer.
    @ViewBuilder var body: some View {
        if isFelt {
            Brand.sky.accessibilityHidden(true)
        } else {
            wallpaper
        }
    }

    private var wallpaper: some View {
        let colors = Self.palette(for: style)
        return Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            let path = Path(rect)

            // Fond : dégradé linéaire à 160° (CSS), du haut-gauche vers le bas-droit.
            let angle = Angle.degrees(160)
            let dx = CGFloat(sin(angle.radians)), dy = -CGFloat(cos(angle.radians))
            let half = (abs(size.width * dx) + abs(size.height * dy)) / 2
            let mid = CGPoint(x: size.width / 2, y: size.height / 2)
            context.fill(path, with: .linearGradient(
                Gradient(stops: [
                    .init(color: Color(ringHex: colors.stops[0]), location: 0),
                    .init(color: Color(ringHex: colors.stops[1]), location: 0.30),
                    .init(color: Color(ringHex: colors.stops[2]), location: 0.65),
                    .init(color: Color(ringHex: colors.stops[3]), location: 1)
                ]),
                startPoint: CGPoint(x: mid.x - dx * half, y: mid.y - dy * half),
                endPoint: CGPoint(x: mid.x + dx * half, y: mid.y + dy * half)))

            // Taches de couleur : vert en haut à gauche, bleu en bas à gauche.
            let radius = size.width * 1.2
            func blob(_ color: Color, at center: CGPoint) {
                context.fill(path, with: .radialGradient(
                    Gradient(stops: [
                        .init(color: color, location: 0),
                        .init(color: color.opacity(0), location: 0.6)
                    ]),
                    center: center, startRadius: 0, endRadius: radius))
            }
            blob(Color(ringHex: colors.blobs[0]).opacity(0.85), at: CGPoint(x: size.width * 0.1, y: size.height * 0.05))
            blob(Color(ringHex: colors.blobs[1]).opacity(0.8), at: CGPoint(x: size.width * 0.2, y: size.height * 0.85))

            // Formes colorées du site, floutées : rubans teal et bleu clair,
            // grande tache marine en bas à droite. Une seule couche floue.
            context.drawLayer { layer in
                layer.addFilter(.blur(radius: size.width * 0.04))
                let w = size.width, h = size.height

                /// Ruban : bord haut ondulé qui monte vers la droite, épaisseur `thick`.
                func ribbon(_ y: CGFloat, rise: CGFloat, thick: CGFloat, phase: CGFloat, color: Color) {
                    var path = Path()
                    let steps = 16
                    func edge(_ t: CGFloat, _ extra: CGFloat) -> CGPoint {
                        CGPoint(x: -w * 0.2 + t * w * 1.4,
                                y: h * (y - rise * t) + sin(t * .pi * 1.6 + phase) * h * 0.03 + extra)
                    }
                    path.move(to: edge(0, 0))
                    for i in 1...steps { path.addLine(to: edge(CGFloat(i) / CGFloat(steps), 0)) }
                    for i in stride(from: steps, through: 0, by: -1) {
                        path.addLine(to: edge(CGFloat(i) / CGFloat(steps), h * thick))
                    }
                    path.closeSubpath()
                    layer.fill(path, with: .color(color))
                }

                ribbon(0.20, rise: 0.12, thick: 0.08, phase: 2.0, color: Color(ringHex: colors.ribbons[0]).opacity(0.70)) // crête teal-bleu en haut
                ribbon(0.42, rise: 0.16, thick: 0.12, phase: 0.4, color: Color(ringHex: colors.ribbons[1]).opacity(0.85)) // bleu franc
                ribbon(0.50, rise: 0.08, thick: 0.06, phase: 1.5, color: Color(ringHex: colors.ribbons[2]).opacity(0.75)) // teal à gauche
                ribbon(0.62, rise: 0.14, thick: 0.08, phase: 0.2, color: Color(ringHex: colors.ribbons[3]).opacity(0.95)) // ruban bleu clair
                ribbon(0.82, rise: 0.05, thick: 0.05, phase: 2.4, color: Color(ringHex: colors.ribbons[4]).opacity(0.6))  // teal bas

                // Tache marine, en bas à droite, étirée et inclinée.
                var blobPath = Path(ellipseIn: CGRect(x: -w * 0.45, y: -h * 0.04, width: w * 0.95, height: h * 0.15))
                blobPath = blobPath.applying(CGAffineTransform(rotationAngle: -0.22))
                    .applying(CGAffineTransform(translationX: w * 0.85, y: h * 0.68))
                layer.fill(blobPath, with: .color(Color(ringHex: colors.navy).opacity(0.9)))
            }
        }
        .accessibilityHidden(true)
    }
}

extension WallpaperView {
    /// Les couleurs d'un fond : 4 arrêts du dégradé, 2 taches, 5 rubans, la tache marine.
    struct Palette {
        let stops: [UInt32]
        let blobs: [UInt32]
        let ribbons: [UInt32]
        let navy: UInt32
    }

    static func palette(for style: WallpaperStyle) -> Palette {
        switch style {
        case .origin:
            return Palette(stops: [0x5c9f92, 0x3f86a6, 0x3060c0, 0x22389e],
                           blobs: [0x6aa98f, 0x2a4fb0],
                           ribbons: [0x3f86b4, 0x2f6bd0, 0x3f9aa6, 0x5a9cec, 0x3f9aa6],
                           navy: 0x24379a)
        case .night:
            return Palette(stops: [0x1b2a4a, 0x16224a, 0x101a3e, 0x0a1030],
                           blobs: [0x2c3f6e, 0x1a2660],
                           ribbons: [0x26407a, 0x1f3a8a, 0x2a4f7a, 0x3a5fa8, 0x2a4f7a],
                           navy: 0x0b1440)
        case .aurora:
            return Palette(stops: [0x7a5ca8, 0x5a6ab8, 0x3f86a6, 0x2b9a8c],
                           blobs: [0xb06aa8, 0x3f6ac0],
                           ribbons: [0x8a6ad0, 0x5a7ad8, 0x4fb0a6, 0x7ab0ec, 0x4fb0a6],
                           navy: 0x3a2a7a)
        case .lagoon:
            return Palette(stops: [0x4fb39a, 0x2f9aa0, 0x1f7aa8, 0x17508a],
                           blobs: [0x6ac9a0, 0x1f6a9a],
                           ribbons: [0x3fa6a4, 0x2a86b0, 0x4fc0a6, 0x6ad0d0, 0x4fc0a6],
                           navy: 0x16406e)
        }
    }
}

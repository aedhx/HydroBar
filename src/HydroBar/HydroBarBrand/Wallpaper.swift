//
//  Wallpaper.swift
//  HydroBarBrand
//
//  Le fond d'écran du site, dessiné en vectoriel : dégradé vert-bleu,
//  deux taches de couleur et des vagues douces floutées.
//

import SwiftUI

struct WallpaperView: View {
    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            let path = Path(rect)

            // Fond : dégradé linéaire à 160° (CSS), du haut-gauche vers le bas-droit.
            let angle = Angle.degrees(160)
            let dx = CGFloat(sin(angle.radians)), dy = -CGFloat(cos(angle.radians))
            let half = (abs(size.width * dx) + abs(size.height * dy)) / 2
            let mid = CGPoint(x: size.width / 2, y: size.height / 2)
            context.fill(path, with: .linearGradient(
                Gradient(stops: [
                    .init(color: Color(hex: 0x5c9f92), location: 0),
                    .init(color: Color(hex: 0x3f86a6), location: 0.30),
                    .init(color: Color(hex: 0x3060c0), location: 0.65),
                    .init(color: Color(hex: 0x22389e), location: 1)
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
            blob(Color(hex: 0x6aa98f).opacity(0.85), at: CGPoint(x: size.width * 0.1, y: size.height * 0.05))
            blob(Color(hex: 0x2a4fb0).opacity(0.8), at: CGPoint(x: size.width * 0.2, y: size.height * 0.85))

            // Vagues : bandes ondulées blanches, floutées.
            context.drawLayer { layer in
                layer.addFilter(.blur(radius: 12))
                let bands: [(y: CGFloat, thickness: CGFloat, opacity: Double, phase: CGFloat)] = [
                    (0.30, 0.07, 0.06, 0), (0.55, 0.09, 0.07, 1.7), (0.80, 0.08, 0.06, 3.1)
                ]
                for band in bands {
                    var wave = Path()
                    let top = size.height * band.y
                    let thick = size.height * band.thickness
                    let slope = size.height * 0.06 // légère pente vers le bas à droite
                    let step = size.width / 24
                    wave.move(to: CGPoint(x: -20, y: top))
                    var x: CGFloat = -20
                    while x <= size.width + 20 {
                        let t = x / size.width
                        let y = top + slope * t + sin(t * .pi * 2.2 + band.phase) * thick * 0.7
                        wave.addLine(to: CGPoint(x: x, y: y))
                        x += step
                    }
                    x = size.width + 20
                    while x >= -20 {
                        let t = x / size.width
                        let y = top + slope * t + thick + sin(t * .pi * 2.2 + band.phase + 0.6) * thick * 0.7
                        wave.addLine(to: CGPoint(x: x, y: y))
                        x -= step
                    }
                    wave.closeSubpath()
                    layer.fill(wave, with: .color(.white.opacity(band.opacity)))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255)
    }
}

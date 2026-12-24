//
//  ScreenPixels.swift
//  HydroBarTests
//
//  Une vue rendue et relue pixel par pixel, transparence comprise, pour les
//  défauts qui ne se voient qu'à l'image (`ImageRenderer`, sans lancer l'app).
//

import AppKit
import SwiftUI
import Testing
@testable import HydroBar

struct ScreenPixels: Equatable {
    let width: Int
    let height: Int
    let scale: CGFloat
    private let bytes: [UInt8]

    /// `png` : nom du fichier écrit si `HB_CARDS_DIR` est défini.
    /// `felt` : faux pour voir l'aplat que la Feutrine montre avant sa matière.
    @MainActor init(_ view: some View, dark: Bool = true, scale: CGFloat = 2, felt: Bool = true, png: String? = nil) throws {
        let renderer = ImageRenderer(content: view.environment(\.colorScheme, dark ? .dark : .light).environment(\.drawsFeltAtOnce, felt))
        renderer.scale = scale
        // Les couleurs système suivent l'apparence du dessin, pas `colorScheme`.
        var rendered: CGImage?
        NSAppearance(named: dark ? .darkAqua : .aqua)?.performAsCurrentDrawingAppearance { rendered = renderer.cgImage }
        let image = try #require(rendered)
        if let png { try CardPNG.write(image, png) }
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let context = CGContext(data: &bytes, width: image.width, height: image.height, bitsPerComponent: 8,
                                bytesPerRow: image.width * 4, space: try #require(CGColorSpace(name: CGColorSpace.sRGB)),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        try #require(context).draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        width = image.width
        height = image.height
        self.scale = scale
        self.bytes = bytes
    }

    /// Rouge, vert, bleu (prémultipliés) et opacité au point `x`, `y`.
    func color(_ x: CGFloat, _ y: CGFloat) -> SIMD4<Int> {
        let start = (Int(y * scale) * width + Int(x * scale)) * 4
        return SIMD4(Int(bytes[start]), Int(bytes[start + 1]), Int(bytes[start + 2]), Int(bytes[start + 3]))
    }

    /// L'abscisse (en points) du dernier pixel dessiné ; `nil` si tout est vide.
    var lastInkedColumn: CGFloat? {
        for x in stride(from: width - 1, through: 0, by: -1) {
            for y in 0..<height where bytes[(y * width + x) * 4 + 3] > 12 { return CGFloat(x) / scale }
        }
        return nil
    }

    /// Les groupes de colonnes dessinées (en points) entre ces deux ordonnées ;
    /// `gap` : l'écart qui sépare deux groupes ; `grey` : les seuls gris (textes), ou les
    /// seules couleurs (barres).
    func inkedColumns(rows: ClosedRange<CGFloat>, gap: CGFloat = 1, grey: Bool? = nil) -> [ClosedRange<CGFloat>] {
        func isInked(_ x: Int, _ y: Int) -> Bool {
            let pixel = bytes[((y * width + x) * 4)...].prefix(4).map(Int.init)
            guard pixel[3] > 12 else { return false }
            return grey.map { $0 == (pixel[0..<3].max()! - pixel[0..<3].min()! < 12) } ?? true
        }
        var groups: [ClosedRange<CGFloat>] = []
        let lines = Int(rows.lowerBound * scale)...min(Int(rows.upperBound * scale), height - 1)
        for x in 0..<width where lines.contains(where: { isInked(x, $0) }) {
            let (left, right) = (CGFloat(x) / scale, CGFloat(x + 1) / scale)
            if let last = groups.last, left - last.upperBound <= gap {
                groups[groups.count - 1] = last.lowerBound...right
            } else {
                groups.append(left...right)
            }
        }
        return groups
    }

    static func gap(_ one: SIMD4<Int>, _ other: SIMD4<Int>) -> Int {
        (0..<4).map { abs(one[$0] - other[$0]) }.max() ?? 0
    }
}

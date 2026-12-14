//
//  ChipFlowLayout.swift
//  HydroBar
//
//  Disposition « à la ligne » des pastilles de filtre : rien n'est rogné ni
//  ne déborde, ni dans le popover Mac de 280 pt ni aux grandes tailles de texte.
//

import SwiftUI

struct ChipFlowLayout: Layout {
    var spacing: CGFloat = 6

    /// Répartition pure : indices des éléments par ligne, selon leurs largeurs.
    /// Un élément qui dépasse à lui seul occupe sa ligne (la vue le réduit).
    static func rows(widths: [CGFloat], available: CGFloat, spacing: CGFloat) -> [[Int]] {
        var rows: [[Int]] = []
        var current: [Int] = []
        var used: CGFloat = 0
        for (index, width) in widths.enumerated() {
            let needed = current.isEmpty ? width : used + spacing + width
            if !current.isEmpty && needed > available {
                rows.append(current)
                current = [index]
                used = width
            } else {
                current.append(index)
                used = needed
            }
        }
        if !current.isEmpty { rows.append(current) }
        return rows
    }

    private func measure(_ subviews: Subviews, available: CGFloat)
        -> (rows: [[Int]], sizes: [CGSize]) {
        let sizes = subviews.map { $0.sizeThatFits(ProposedViewSize(width: available, height: nil)) }
        let rows = Self.rows(widths: sizes.map { min($0.width, available) }, available: available, spacing: spacing)
        return (rows, sizes)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let available = proposal.width ?? .infinity
        let (rows, sizes) = measure(subviews, available: available)
        let heights = rows.map { row in row.map { sizes[$0].height }.max() ?? 0 }
        let widths = rows.map { row in
            row.map { min(sizes[$0].width, available) }.reduce(0, +) + spacing * CGFloat(max(row.count - 1, 0))
        }
        return CGSize(width: widths.max() ?? 0,
                      height: heights.reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let (rows, sizes) = measure(subviews, available: bounds.width)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            let height = row.map { sizes[$0].height }.max() ?? 0
            for index in row {
                let width = min(sizes[index].width, bounds.width)
                subviews[index].place(at: CGPoint(x: x, y: y + (height - sizes[index].height) / 2),
                                      proposal: ProposedViewSize(width: width, height: sizes[index].height))
                x += width + spacing
            }
            y += height + spacing
        }
    }
}

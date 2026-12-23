//
//  LabeledFieldsLayout.swift
//  HydroBar
//
//  Paires libellé / commande d'un formulaire. À côté tant que le plus long
//  libellé tient sur une ligne ; sinon chaque libellé passe au-dessus de sa
//  commande. Une seule mise en page pour les deux cas : les commandes gardent
//  leur identité, un calendrier ouvert ne se ferme pas quand la date s'allonge.
//

import SwiftUI

struct LabeledFieldsLayout: Layout {
    static let columnSpacing: CGFloat = 12
    static let rowSpacing: CGFloat = 12
    /// Entre un libellé et la commande sous lui.
    static let stackSpacing: CGFloat = 6
    /// En dessous de cette part de sa largeur, un libellé passe au-dessus.
    static let minimumLabelScale: CGFloat = 0.85

    /// Libellés toujours au-dessus (grandes tailles de texte).
    var stacksAlways = false

    /// Largeur de la colonne des libellés, ou `nil` s'ils passent au-dessus.
    static func labelColumn(ideal: CGFloat, controls: CGFloat, width: CGFloat) -> CGFloat? {
        let column = min(ideal, width - columnSpacing - controls)
        return column >= ideal * minimumLabelScale ? column : nil
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(subviews, width: proposal.width ?? .infinity).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, arrange(subviews, width: bounds.width).frames) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                          proposal: ProposedViewSize(frame.size))
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> (size: CGSize, frames: [CGRect]) {
        let rows = stride(from: 0, to: subviews.count - 1, by: 2).map { (label: subviews[$0], control: subviews[$0 + 1]) }
        let controls = rows.map { $0.control.sizeThatFits(.unspecified) }
        let ideal = rows.map { $0.label.sizeThatFits(.unspecified).width }.max() ?? 0
        let column = stacksAlways ? nil
            : Self.labelColumn(ideal: ideal, controls: controls.map(\.width).max() ?? 0, width: width)
        var frames: [CGRect] = []
        var y: CGFloat = 0
        for (row, control) in zip(rows, controls) {
            if y > 0 { y += Self.rowSpacing }
            let label = row.label.sizeThatFits(ProposedViewSize(width: column ?? width, height: nil))
            if let column {
                let height = max(label.height, control.height)
                frames.append(CGRect(origin: CGPoint(x: 0, y: y + (height - label.height) / 2), size: label))
                frames.append(CGRect(origin: CGPoint(x: column + Self.columnSpacing, y: y + (height - control.height) / 2),
                                     size: control))
                y += height
            } else {
                frames.append(CGRect(origin: CGPoint(x: 0, y: y), size: label))
                y += label.height + Self.stackSpacing
                frames.append(CGRect(origin: CGPoint(x: 0, y: y), size: control))
                y += control.height
            }
        }
        // La largeur proposée quand il y en a une : la mesure et la pose
        // doivent trouver la même disposition.
        let content = frames.map(\.maxX).max() ?? 0
        return (CGSize(width: width.isFinite ? max(width, content) : content, height: y), frames)
    }
}

//
//  ScrollsIntoView.swift
//  HydroBariOS
//
//  Remonte à l'écran la vue qu'il accompagne, dans la liste qui la contient :
//  une alerte apparue sous le clavier, ou plus bas que l'écran. Une ligne de
//  liste ne défile qu'en entier avec `ScrollViewReader` ; ici, c'est une partie
//  de la ligne.
//

import SwiftUI
import UIKit

struct ScrollsIntoView<Trigger: Equatable>: UIViewRepresentable {
    /// Quand il change, et à l'apparition.
    let trigger: Trigger

    func makeUIView(context: Context) -> Anchor { Anchor() }

    func updateUIView(_ view: Anchor, context: Context) {
        guard context.coordinator.trigger != trigger else { return }
        context.coordinator.trigger = trigger
        view.reveal()
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator { var trigger: Trigger? }

    final class Anchor: UIView {
        private static var margin: CGFloat { 12 }
        private var task: Task<Void, Never>?

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
        }

        @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Jamais lu d'un fichier") }

        /// Le clavier se ferme et la ligne grandit pendant ce temps : la place est relue.
        func reveal() {
            task?.cancel()
            task = Task { [weak self] in
                for delay in [100, 400, 400] {
                    guard (try? await Task.sleep(for: .milliseconds(delay))) != nil else { return }
                    self?.scroll()
                }
            }
        }

        private func scroll() {
            var parent = superview
            while let view = parent, !(view is UIScrollView) { parent = view.superview }
            guard let list = parent as? UIScrollView, window != nil else { return }
            list.layoutIfNeeded()
            let insets = list.adjustedContentInset, frame = convert(bounds, to: list).insetBy(dx: 0, dy: -Self.margin)
            let (top, bottom) = (list.contentOffset.y + insets.top, list.contentOffset.y + list.bounds.height - insets.bottom)
            var shift: CGFloat = 0
            if frame.maxY > bottom { shift = frame.maxY - bottom }
            // Trop haute pour l'écran : son début d'abord.
            if frame.minY < top + shift { shift = frame.minY - top }
            guard abs(shift) > 1 else { return }
            list.setContentOffset(CGPoint(x: list.contentOffset.x, y: list.contentOffset.y + shift), animated: !UIAccessibility.isReduceMotionEnabled)
        }
    }
}

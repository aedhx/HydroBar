//
//  FeltPopoverKeeper.swift
//  HydroBar
//
//  La réserve d'images de la Feutrine et la vie du popover : gardée tant qu'il
//  s'ouvre et se ferme, rendue quand il reste fermé, sur alerte mémoire et quand
//  on revient au Verre. Au repos, il ne reste que ce que la dernière page montrait.
//

import SwiftUI

@MainActor
final class FeltPopoverKeeper {
    static let shared = FeltPopoverKeeper(reserve: .shared)

    private let reserve: FeltReserve
    private let rest: Duration
    private var later: Task<Void, Never>?
    private var isOpen = false
    private var pressure: DispatchSourceMemoryPressure?

    /// `rest` : le temps fermé au bout duquel la matière est rendue. Rouvert avant, rien ne se redessine.
    init(reserve: FeltReserve, rest: Duration = .seconds(120)) {
        (self.reserve, self.rest) = (reserve, rest)
    }

    func opened() {
        isOpen = true
        later?.cancel()
        later = nil
        guard pressure == nil else { return }
        let source = DispatchSource.makeMemoryPressureSource(eventMask: [.warning, .critical], queue: .main)
        source.setEventHandler { [weak self] in MainActor.assumeIsolated { self?.release() } }
        source.activate()
        pressure = source
    }

    func closed() {
        isOpen = false
        later?.cancel()
        later = Task { [weak self, rest] in
            guard (try? await Task.sleep(for: rest)) != nil else { return }
            self?.later = nil
            self?.release()
        }
    }

    /// La vignette des Réglages n'est plus à l'écran : ce qu'elle a dessiné est rendu, même sous le Verre. Sous la
    /// Feutrine, le popover ouvert, ou fermé depuis peu, garde sa matière.
    func previewClosed(isFelt: Bool) {
        guard !isFelt || (!isOpen && later == nil) else { return }
        release()
    }

    /// Ce qui est à l'écran y reste. Sous le Verre, la réserve est vide : rien à rendre.
    func release() {
        guard reserve.weight > 0 || reserve.isDrawing else { return }
        reserve.release()
    }
}

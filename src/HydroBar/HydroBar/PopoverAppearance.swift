//
//  PopoverAppearance.swift
//  HydroBar
//
//  Clair ou sombre, sous la Feutrine : comme l'app. Sans rien dire, un popover
//  de la barre des menus prend l'apparence de la barre, que le fond d'écran peut
//  assombrir alors que le Mac est en clair. Sous le Verre, rien ne change : le
//  système choisit.
//

import AppKit
import Combine

@MainActor
final class PopoverAppearance {
    private weak var popover: NSPopover?
    private let app: NSApplication
    private var changes: Set<AnyCancellable> = []

    /// Suit le thème choisi et l'apparence de l'app, popover ouvert ou fermé.
    init(_ popover: NSPopover, app: NSApplication = .shared) {
        (self.popover, self.app) = (popover, app)
        app.publisher(for: \.effectiveAppearance)
            .sink { [weak self] _ in MainActor.assumeIsolated { self?.refresh() } }
            .store(in: &changes)
        NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in MainActor.assumeIsolated { self?.refresh() } }
            .store(in: &changes)
    }

    func refresh() {
        let isFelt = CardStyleRoot.theme(stored: UserDefaults.standard.string(forKey: AppTheme.storageKey)) == .felt
        let wanted = isFelt ? app.effectiveAppearance : nil
        guard let popover, popover.appearance?.name != wanted?.name else { return }
        popover.appearance = wanted
    }
}

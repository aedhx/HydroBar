//
//  HydrationManager+Watch.swift
//  HydroBar
//
//  Le manager vu par la montre : la suite des étapes est dans `WatchHost`.
//

import Foundation

extension Notification.Name {
    /// L'instantané des widgets vient d'être écrit : la montre aussi doit l'avoir.
    static let hydrationSnapshotWritten = Notification.Name("hydrationSnapshotWritten")
}

extension HydrationManager: WatchHost {
    var watchDefaults: UserDefaults { .standard }
    var hasPendingWrites: Bool { pendingPersist != nil }

    func applyPendingWatchDrinks() -> Bool { applyPendingDrinks() }
}

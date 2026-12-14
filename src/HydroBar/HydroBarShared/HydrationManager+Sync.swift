//
//  HydrationManager+Sync.swift
//  HydroBar
//
//  Le manager vu par la synchro (`SyncHost`). Complété à la Task 8 : d'ici
//  là, la barrière (`HBCloudKitEnabled = NO` hors build signé) garde la
//  synchro coupée et rien de ceci n'est appelé.
//

import Combine
import Foundation

extension HydrationManager: SyncHost {
    var syncLog: IntakeLog { journal.log }

    var journalChanges: AnyPublisher<HydrationStore.Change, Never> { journal.changes.eraseToAnyPublisher() }

    func applyRemoteSync(_ outcome: SyncMerge.Outcome) {
        // Task 8.
    }

    func remoteSettingsDidChange() {
        // Task 8 : relire les touches depuis leur JSON, replanifier les rappels.
    }

    func writeSyncBackup() -> Bool {
        // Task 8.
        false
    }
}

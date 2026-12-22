//
//  AppSync.swift
//  HydroBar
//
//  Le coordinateur de l'app et sa barrière (spec § 8, « Builds de test »).
//

import Foundation

@MainActor
enum AppSync {
    static let containerIdentifier = "iCloud.com.adxcool.HydroBar"

    static let coordinator: SyncCoordinator = {
        let manager = HydrationManager.shared
        let coordinator = SyncCoordinator(host: manager,
                               driver: CloudSyncEngine(containerIdentifier: containerIdentifier),
                               store: SyncStateStore(directory: IntakeLogStore.applicationSupport().directory),
                               gate: gate)
        #if DEBUG
        // `-HBSyncState uptodate|syncing|noaccount|quotafull|newer|accountchanged|clouddeleted|error|disabled`
        if let name = UserDefaults.standard.string(forKey: "HBSyncState"),
           let state = SyncState(debugName: name, now: Date()) {
            coordinator.freezeStateForScreenshots(state)
        }
        #endif
        return coordinator
    }()

    /// La barrière de ce lancement. Lue aussi sans le coordinateur, qui a
    /// besoin du manager pour naître (`applyPendingWidgetDrinks`).
    nonisolated static var gate: SyncCoordinator.Gate {
        gate(cloudKitFlag: Bundle.main.object(forInfoDictionaryKey: "HBCloudKitEnabled"),
             defaults: .standard,
             environment: ProcessInfo.processInfo.environment)
    }

    /// `HBCloudKitEnabled` vaut `$(CODE_SIGNING_ALLOWED)` : `NO` dans les
    /// builds de test et la CI, qui n'ont pas d'entitlements iCloud.
    /// `CKContainer` planterait sans eux : tant que la barrière est fermée, le
    /// coordinateur ne crée ni conteneur ni moteur.
    ///
    /// `-HBSync off` (argument de lancement, donc domaine des arguments de
    /// UserDefaults) coupe aussi la synchro, dans toutes les configurations :
    /// c'est une issue de secours, jamais une façon de l'allumer.
    nonisolated static func gate(cloudKitFlag: Any?, defaults: UserDefaults, environment: [String: String]) -> SyncCoordinator.Gate {
        let underTests = environment["XCTestConfigurationFilePath"] != nil
        let switchedOff = defaults.string(forKey: "HBSync") == "off"
        return SyncCoordinator.Gate(cloudKitAvailable: (cloudKitFlag as? String) == "YES",
                                    forcedOff: underTests || switchedOff)
    }
}

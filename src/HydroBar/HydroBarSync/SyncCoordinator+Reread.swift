//
//  SyncCoordinator+Reread.swift
//  HydroBar
//
//  Une version ancienne reçoit et ignore les réglages qu'elle ne connaît pas ;
//  le moteur, lui, les croit lus. Quand la liste des réglages connus s'agrandit,
//  iCloud est relu en entier, une fois.
//

import Foundation

extension SyncCoordinator {
    /// Cette version connaît des réglages que la dernière lecture a pu ignorer.
    var isRereadDue: Bool { !SyncedSettings.keys.isSubset(of: store.knownSettingKeys ?? []) }

    /// Au démarrage, avant le moteur. Sans état, il va tout lire : la liste est
    /// à jour. Une liste plus longue vient d'une version plus récente, qui
    /// devra relire ce que celle-ci ignore.
    func prepareReread() {
        guard store.engineState != nil, isRereadDue else {
            store.knownSettingKeys = SyncedSettings.keys
            return
        }
        // Jamais lues : avec leur étiquette, iCloud prendrait une valeur d'ici
        // sans la comparer. Sans elle, il renvoie la sienne et la fusion tranche.
        for key in SyncedSettings.keys.subtracting(store.knownSettingKeys ?? []) {
            store.setSystemFields(nil, forRecordName: key)
        }
        store.saveSystemFields()
    }

    /// Après une récupération réussie avec l'ancien état : lui seul annonce les
    /// fiches et les données effacées d'iCloud. La file du moteur passe d'abord
    /// dans les réglages, elle repartira après la lecture. Le reste (compte,
    /// étiquettes, refus, date) ne bouge pas.
    func rereadEverything() async {
        let queue = driver.pendingSaves.map(\.recordName)
        stopEngine()
        store.addPendingRecordNames(queue)
        store.engineState = nil
        store.knownSettingKeys = SyncedSettings.keys
        setState(.syncing)
        driver.start(stateData: nil)
        if store.hasPendingOverflow { resendRefused() }
        await syncRound(afterStart: true)
    }
}

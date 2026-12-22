//
//  JournalRecovery.swift
//  HydroBarCore
//
//  Journal perdu, en tout ou partie, sur un appareil déjà synchronisé : un
//  repère demande à la synchro de tout relire. Sans lui, le moteur croit que
//  cet appareil a déjà tout reçu.
//

import Foundation

enum JournalRecovery {
    static let firstSyncKey = "syncFirstSyncDone"
    static let lossKey = "syncJournalWasLost"

    /// Cet appareil a déjà échangé avec iCloud : son historique v1 y est, le
    /// re-migrer ferait revenir des jours supprimés.
    static func hasSynced(in defaults: UserDefaults) -> Bool {
        defaults.bool(forKey: firstSyncKey) || defaults.bool(forKey: lossKey)
    }

    /// Sans effet sur un appareil jamais synchronisé.
    static func noteLoss(in defaults: UserDefaults) {
        guard hasSynced(in: defaults) else { return }
        defaults.set(true, forKey: lossKey)
    }
}

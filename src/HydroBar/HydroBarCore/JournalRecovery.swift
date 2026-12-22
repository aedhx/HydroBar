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
    static let enabledKey = "syncEnabled"
    /// Au dernier essai, l'appareil n'avait pas de compte iCloud.
    static let accountMissingKey = "syncAccountMissing"
    /// Une touche du widget n'attend pas sa boisson plus longtemps, quoi qu'il
    /// arrive à iCloud (hors ligne, plein, en erreur).
    static let longestWait: TimeInterval = 86_400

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

    /// iCloud peut encore rendre une boisson perso absente du journal :
    /// journal perdu, ou première récupération pas finie. Faux dès que la
    /// synchro est coupée ou sans compte : attendre ne servirait à rien.
    static func mayReturnDrinks(in defaults: UserDefaults) -> Bool {
        guard defaults.object(forKey: enabledKey) as? Bool ?? true, !defaults.bool(forKey: accountMissingKey) else { return false }
        return defaults.bool(forKey: lossKey) || !defaults.bool(forKey: firstSyncKey)
    }
}

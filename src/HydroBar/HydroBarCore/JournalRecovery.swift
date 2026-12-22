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
    /// Journal perdu, état de synchro vidé, et iCloud pas encore tout relu.
    static let recoveringKey = "syncJournalRecovering"
    static let enabledKey = "syncEnabled"
    /// Au dernier essai, l'appareil n'avait pas de compte iCloud. Effacé à
    /// chaque démarrage de la synchro, qui relit l'état du compte.
    static let accountMissingKey = "syncAccountMissing"
    /// Écart maximal entre la date d'une touche du widget et maintenant pour
    /// qu'elle attende sa boisson, quoi qu'il arrive à iCloud (hors ligne,
    /// plein, en erreur).
    static let longestWait: TimeInterval = 86_400

    /// Cet appareil a déjà échangé avec iCloud : son historique v1 y est, le
    /// re-migrer ferait revenir des jours supprimés.
    static func hasSynced(in defaults: UserDefaults) -> Bool {
        [firstSyncKey, lossKey, recoveringKey].contains { defaults.bool(forKey: $0) }
    }

    /// Sans effet sur un appareil jamais synchronisé.
    static func noteLoss(in defaults: UserDefaults) {
        guard hasSynced(in: defaults) else { return }
        defaults.set(true, forKey: lossKey)
    }

    /// iCloud peut encore rendre une boisson perso absente du journal :
    /// journal perdu, ou première récupération pas finie. Faux dès que la
    /// synchro est coupée ou sans compte : attendre ne servirait à rien.
    /// - Parameter syncAllowed: `SyncCoordinator.Gate.allowsSync`. Barrière
    ///   fermée, la synchro ne tourne pas, même interrupteur allumé.
    static func mayReturnDrinks(in defaults: UserDefaults, syncAllowed: Bool) -> Bool {
        guard syncAllowed, defaults.object(forKey: enabledKey) as? Bool ?? true,
              !defaults.bool(forKey: accountMissingKey) else { return false }
        return defaults.bool(forKey: lossKey) || !defaults.bool(forKey: firstSyncKey)
    }
}

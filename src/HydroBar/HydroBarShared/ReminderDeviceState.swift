//
//  ReminderDeviceState.swift
//  HydroBar
//
//  Ce que le système impose à un appareil n'est pas une décision de
//  l'utilisateur : les notifications refusées ici et la fin d'une pause ne
//  s'écrivent jamais dans les réglages synchronisés, sinon l'autre appareil
//  perdrait ses rappels ou sa pause en cours. `HydrationManager` en est
//  l'hôte ; les tests en ont un autre, sur un domaine de test.
//

import Foundation

// MARK: - Autorisation des notifications

protocol ReminderPermissionHost: AnyObject {
    /// Le réglage « Rappels », synchronisé.
    var notificationsEnabled: Bool { get set }
    /// Ce que le système permet sur cet appareil. Jamais persisté ni synchronisé.
    var notificationsAuthorized: Bool { get set }
    /// Rappels à reprogrammer (ou à retirer) et pastille à réévaluer.
    func reminderAuthorizationDidChange()
}

extension ReminderPermissionHost {
    /// Les rappels tournent sur cet appareil : réglés, et permis par le système.
    var remindersActive: Bool { notificationsEnabled && notificationsAuthorized }

    /// Résultat d'une vérification de l'autorisation (lancement, retour au
    /// premier plan). Le réglage synchronisé n'est pas touché.
    func noteNotificationAuthorization(_ authorized: Bool) {
        guard authorized != notificationsAuthorized else { return }
        notificationsAuthorized = authorized
        reminderAuthorizationDidChange()
    }

    /// Réponse du système quand l'utilisateur allume les rappels. Accepté,
    /// c'est son choix : il s'écrit et se synchronise. Refusé, rien ne
    /// s'écrit ; l'interrupteur reste éteint par l'autorisation.
    func remindersRequestAnswered(granted: Bool) {
        noteNotificationAuthorization(granted)
        if granted { notificationsEnabled = true }
    }
}

// MARK: - Fin d'une pause des rappels

protocol ReminderSnoozeHost: AnyObject {
    /// Fin de la pause, en secondes depuis 1970 ; 0 sans pause. Synchronisée.
    var snoozedUntilTimestamp: Double { get }
    /// Dernière fin de pause déjà traitée sur cet appareil. En mémoire seulement.
    var handledSnoozeEnd: Double { get set }
    /// La pause vient de finir : rafraîchir l'affichage, reprogrammer.
    func remindersDidResume()
}

extension ReminderSnoozeHost {
    /// Appelée par le minuteur, au réveil et au retour au premier plan. Une
    /// pause passée ne compte plus (`remindersSnoozedUntil` vaut `nil`) : on
    /// reprend les rappels une fois, sans remettre la valeur à 0, ce qui
    /// annulerait une pause plus récente posée sur l'autre appareil.
    func resumeRemindersIfSnoozeEnded(now: Date = Date()) {
        let until = snoozedUntilTimestamp
        guard until > 0, until <= now.timeIntervalSince1970, until != handledSnoozeEnd else { return }
        handledSnoozeEnd = until
        remindersDidResume()
    }
}

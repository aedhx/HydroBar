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
import UserNotifications

// MARK: - Autorisation des notifications

/// Ce que le système permet sur cet appareil. Seule une autorisation donnée
/// laisse partir les rappels ; « pas encore demandée » ne suffit pas.
enum NotificationPermission: Equatable {
    case authorized, denied, notDetermined

    init(_ status: UNAuthorizationStatus) {
        switch status {
        case .denied: self = .denied
        case .notDetermined: self = .notDetermined
        default: self = .authorized // .authorized, .provisional, .ephemeral
        }
    }
}

protocol ReminderPermissionHost: AnyObject {
    /// Le réglage « Rappels », synchronisé.
    var notificationsEnabled: Bool { get set }
    /// Ce que le système permet sur cet appareil. Jamais persisté ni synchronisé.
    var notificationPermission: NotificationPermission { get set }
    /// « Sur cet iPhone » : coupe les rappels ici sans toucher aux autres
    /// appareils. Jamais synchronisé (`DeviceOnlyKeys`).
    var remindersOnThisDevice: Bool { get set }
    /// La demande automatique a déjà été faite pendant ce lancement.
    var hasRequestedNotificationPermission: Bool { get set }
    /// Demande au système ; la réponse arrive sur le fil principal.
    func requestNotificationPermission(completion: @escaping (Bool) -> Void)
    /// Rappels à reprogrammer (ou à retirer) et pastille à réévaluer.
    func reminderAuthorizationDidChange()
}

extension ReminderPermissionHost {
    var notificationsAuthorized: Bool { notificationPermission == .authorized }

    /// Réglés, et permis par le système : ce que montre l'interrupteur principal.
    var remindersAllowed: Bool { notificationsEnabled && notificationsAuthorized }

    /// Les rappels tournent sur cet appareil : permis, et pas coupés ici.
    var remindersActive: Bool { remindersAllowed && remindersOnThisDevice }

    /// Coupe ou rend les rappels de cet appareil seul. Rien ne se synchronise ;
    /// l'hôte retire ou reprogramme rappels et bilan.
    func setRemindersOnThisDevice(_ on: Bool) {
        guard on != remindersOnThisDevice else { return }
        remindersOnThisDevice = on
        reminderAuthorizationDidChange()
    }

    /// « Sur cet iPhone » n'a de sens qu'avec d'autres appareils, ou pour
    /// revenir sur une coupure faite quand la synchro était allumée.
    func showsDeviceSwitch(syncEnabled: Bool) -> Bool {
        remindersAllowed && (syncEnabled || !remindersOnThisDevice)
    }

    /// Résultat d'une vérification de l'autorisation (lancement, retour au
    /// premier plan, popover). Le réglage synchronisé n'est pas touché.
    /// Des rappels allumés par l'autre appareil sur un appareil jamais
    /// interrogé (accueil sauté) déclenchent une seule demande ; après un
    /// refus, le système répond `.denied` et l'on ne redemande plus. Un
    /// appareil coupé n'a rien à demander.
    func noteNotificationPermission(_ permission: NotificationPermission) {
        if permission != notificationPermission {
            notificationPermission = permission
            reminderAuthorizationDidChange()
        }
        guard permission == .notDetermined, notificationsEnabled, remindersOnThisDevice,
              !hasRequestedNotificationPermission else { return }
        hasRequestedNotificationPermission = true
        requestNotificationPermission { [weak self] granted in
            self?.noteNotificationPermission(granted ? .authorized : .denied)
        }
    }

    /// Réponse du système quand l'utilisateur allume les rappels. Accepté,
    /// c'est son choix : il s'écrit et se synchronise. Refusé, rien ne
    /// s'écrit ; l'interrupteur reste éteint par l'autorisation.
    func remindersRequestAnswered(granted: Bool) {
        hasRequestedNotificationPermission = true
        noteNotificationPermission(granted ? .authorized : .denied)
        guard granted else { return }
        // Allumés d'ici : ils doivent sonner ici.
        remindersOnThisDevice = true
        notificationsEnabled = true
    }
}

// MARK: - Fin d'une pause des rappels

protocol ReminderSnoozeHost: AnyObject {
    /// Fin de la pause, en secondes depuis 1970 ; 0 ou négatif sans pause. Synchronisée.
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

//
//  ReminderDeviceStateTests.swift
//  HydroBarTests
//
//  Ce que le système impose à un appareil (notifications refusées, fin d'une
//  pause) n'est pas une décision de l'utilisateur : rien ne s'écrit dans les
//  réglages synchronisés, donc rien ne part vers l'autre appareil.
//

import Testing
import Foundation
import SwiftUI
import UserNotifications
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.reminders.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

/// Les rappels d'un appareil, comme dans `HydrationManager` : réglages en
/// `@AppStorage` observés par `SettingsSyncStore`, autorisation en mémoire.
private final class ReminderDevice: ReminderPermissionHost, ReminderSnoozeHost {
    @AppStorage var notificationsEnabled: Bool
    @AppStorage var snoozedUntilTimestamp: Double
    var notificationPermission: NotificationPermission = .authorized
    var hasRequestedNotificationPermission = false
    var handledSnoozeEnd: Double = 0
    /// Demandes d'autorisation adressées au système, en attente de réponse.
    private(set) var permissionRequests = 0
    private var pendingAnswer: ((Bool) -> Void)?
    private let defaults: UserDefaults
    var remindersOnThisDevice: Bool {
        get { defaults.object(forKey: DeviceOnlyKeys.remindersOnThisDevice) as? Bool ?? true }
        set { defaults.set(newValue, forKey: DeviceOnlyKeys.remindersOnThisDevice) }
    }
    let settings: SettingsSyncStore
    private(set) var localChanges: [String] = []
    /// Programmations demandées alors que les rappels étaient actifs, ou non.
    private(set) var scheduledActive = 0
    private(set) var scheduledInactive = 0
    private(set) var resumes = 0

    init(enabled: Bool, snoozedUntil: Date? = nil) {
        let defaults = freshDefaults()
        self.defaults = defaults
        _notificationsEnabled = AppStorage(wrappedValue: false, "notificationsEnabled", store: defaults)
        _snoozedUntilTimestamp = AppStorage(wrappedValue: 0, "remindersSnoozedUntil", store: defaults)
        settings = SettingsSyncStore(defaults: defaults, now: { t0 })
        notificationsEnabled = enabled
        snoozedUntilTimestamp = snoozedUntil?.timeIntervalSince1970 ?? 0
        settings.onLocalChange = { [unowned self] in localChanges.append($0) }
        settings.startObserving()
    }

    /// Le réglage tel que la synchro l'enverrait (JSON).
    var storedEnabled: String? { settings.syncedValue(forKey: "notificationsEnabled")?.json }

    func reminderAuthorizationDidChange() {
        if remindersActive { scheduledActive += 1 } else { scheduledInactive += 1 }
    }

    func remindersDidResume() { resumes += 1 }

    func requestNotificationPermission(completion: @escaping (Bool) -> Void) {
        permissionRequests += 1
        pendingAnswer = completion
    }

    /// L'utilisateur répond à l'invite du système.
    func answerPermissionRequest(_ granted: Bool) {
        let answer = pendingAnswer
        pendingAnswer = nil
        answer?(granted)
    }
}

// MARK: - Autorisation des notifications

@Test @MainActor func aDeniedPermissionNeverTouchesTheSyncedSetting() {
    let device = ReminderDevice(enabled: true)
    device.noteNotificationPermission(.denied)

    #expect(device.storedEnabled == "true")
    #expect(device.settings.stamp(forKey: "notificationsEnabled") == nil)
    #expect(device.localChanges.isEmpty)
    #expect(!device.remindersActive)
    // Les rappels sont réévalués, et aucun n'est programmé.
    #expect(device.scheduledInactive == 1)
    #expect(device.scheduledActive == 0)

    // Une vérification identique ne refait rien.
    device.noteNotificationPermission(.denied)
    #expect(device.scheduledInactive == 1)
}

@Test @MainActor func aPermissionGrantedAgainBringsTheSyncedRemindersBack() {
    let device = ReminderDevice(enabled: true)
    device.noteNotificationPermission(.denied)
    device.noteNotificationPermission(.authorized)
    #expect(device.remindersActive)
    #expect(device.scheduledActive == 1)
    #expect(device.localChanges.isEmpty)
}

@Test @MainActor func turningRemindersOnIsSyncedOnlyWhenTheSystemAgrees() {
    let refused = ReminderDevice(enabled: false)
    refused.remindersRequestAnswered(granted: false)
    #expect(refused.storedEnabled == "false")
    #expect(refused.localChanges.isEmpty)
    #expect(refused.notificationPermission == .denied)

    // Le choix de l'utilisateur, accepté par le système, se synchronise.
    let granted = ReminderDevice(enabled: false)
    granted.remindersRequestAnswered(granted: true)
    #expect(granted.storedEnabled == "true")
    #expect(granted.localChanges == ["notificationsEnabled"])
    #expect(granted.remindersActive)
}

// MARK: - Jamais demandée sur cet appareil

/// Accueil sauté (les données du Mac sont arrivées) : les rappels sont
/// allumés par la synchro, mais le système n'a jamais été interrogé ici.
@Test @MainActor func syncedRemindersAskForPermissionOnceThenRun() {
    let device = ReminderDevice(enabled: true)
    device.noteNotificationPermission(.notDetermined)
    #expect(!device.remindersActive)
    #expect(device.permissionRequests == 1)

    device.answerPermissionRequest(true)
    #expect(device.notificationPermission == .authorized)
    #expect(device.remindersActive)
    #expect(device.scheduledActive == 1)
    #expect(device.localChanges.isEmpty)
}

@Test @MainActor func aRefusedRequestWritesNothingAndIsNeverRepeated() {
    let device = ReminderDevice(enabled: true)
    device.noteNotificationPermission(.notDetermined)
    device.answerPermissionRequest(false)

    #expect(device.notificationPermission == .denied)
    #expect(!device.remindersActive)
    #expect(device.scheduledActive == 0)
    #expect(device.storedEnabled == "true")
    #expect(device.settings.stamp(forKey: "notificationsEnabled") == nil)
    #expect(device.localChanges.isEmpty)

    // Vérifications suivantes (premier plan, popover) : plus de demande.
    device.noteNotificationPermission(.denied)
    device.noteNotificationPermission(.notDetermined)
    #expect(device.permissionRequests == 1)
}

@Test @MainActor func remindersOffNeverAskForPermission() {
    let device = ReminderDevice(enabled: false)
    device.noteNotificationPermission(.notDetermined)
    #expect(device.permissionRequests == 0)
    #expect(!device.remindersActive)
}

@Test func onlyAnAnsweredYesAllowsReminders() {
    #expect(NotificationPermission(.authorized) == .authorized)
    #expect(NotificationPermission(.provisional) == .authorized)
    #expect(NotificationPermission(.denied) == .denied)
    #expect(NotificationPermission(.notDetermined) == .notDetermined)
}

// MARK: - Cet appareil seulement

@Test @MainActor func remindersRingOnThisDeviceByDefault() {
    let device = ReminderDevice(enabled: true)
    #expect(device.remindersOnThisDevice)
    #expect(device.remindersAllowed)
    #expect(device.remindersActive)
    #expect(DeviceOnlyKeys.all.contains(DeviceOnlyKeys.remindersOnThisDevice))
}

/// Couper un appareil n'envoie rien : les autres gardent leurs rappels.
@Test @MainActor func silencingThisDeviceNeverReachesTheOthers() {
    let device = ReminderDevice(enabled: true)
    device.setRemindersOnThisDevice(false)
    #expect(!device.remindersActive)
    // Le réglage commun n'a pas bougé, l'interrupteur principal reste allumé.
    #expect(device.notificationsEnabled)
    #expect(device.remindersAllowed)
    #expect(device.storedEnabled == "true")
    // Rappels en attente et bilan retirés par l'hôte.
    #expect(device.scheduledInactive == 1)

    let key = DeviceOnlyKeys.remindersOnThisDevice
    #expect(device.localChanges.isEmpty)
    #expect(device.settings.syncedValue(forKey: key) == nil)
    #expect(device.settings.stamp(forKey: key) == nil)
    // Et rien n'entre non plus : un autre appareil ne peut pas le rallumer.
    #expect(!device.settings.applyRemote(.init(key: key, json: "true", modifiedAt: t0)))
    #expect(!device.remindersOnThisDevice)

    device.setRemindersOnThisDevice(true)
    #expect(device.remindersActive)
    #expect(device.scheduledActive == 1)
    #expect(device.localChanges.isEmpty)
}

@Test @MainActor func turningRemindersOnFromThisDeviceEndsItsSilence() {
    let device = ReminderDevice(enabled: false)
    device.remindersOnThisDevice = false
    device.remindersRequestAnswered(granted: false)
    #expect(!device.remindersOnThisDevice)
    device.remindersRequestAnswered(granted: true)
    #expect(device.remindersOnThisDevice)
    #expect(device.remindersActive)
    #expect(device.localChanges == ["notificationsEnabled"])
}

/// Rappels coupés ici : rien à demander au système.
@Test @MainActor func aSilencedDeviceNeverAsksForPermission() {
    let device = ReminderDevice(enabled: true)
    device.remindersOnThisDevice = false
    device.noteNotificationPermission(.notDetermined)
    #expect(device.permissionRequests == 0)
}

@Test @MainActor func theDeviceSwitchShowsWithSyncOrOnceSilenced() {
    let device = ReminderDevice(enabled: true)
    #expect(device.showsDeviceSwitch(syncEnabled: true))
    #expect(!device.showsDeviceSwitch(syncEnabled: false))
    device.remindersOnThisDevice = false
    #expect(device.showsDeviceSwitch(syncEnabled: false))
    // Rappels coupés partout : rien à régler ici.
    device.notificationsEnabled = false
    #expect(!device.showsDeviceSwitch(syncEnabled: true))
}

/// Rappels coupés ici seulement : la note ne dit pas d'allumer un interrupteur
/// déjà allumé.
@Test func theProgramsNoteSaysWhichSwitchIsOff() throws {
    #expect(ProgramsNote.text(allowed: true, onThisDevice: true) == nil)
    let everywhere = try #require(ProgramsNote.text(allowed: false, onThisDevice: true))
    #expect(ProgramsNote.text(allowed: false, onThisDevice: false) == everywhere)
    let here = try #require(ProgramsNote.text(allowed: true, onThisDevice: false))
    #expect(here != everywhere)
}

// MARK: - Fin d'une pause

@Test @MainActor func anEndedSnoozeResumesOnceWithoutWriting() {
    let device = ReminderDevice(enabled: true, snoozedUntil: t0.addingTimeInterval(-60))
    device.resumeRemindersIfSnoozeEnded(now: t0)
    #expect(device.resumes == 1)
    #expect(device.snoozedUntilTimestamp == t0.addingTimeInterval(-60).timeIntervalSince1970)
    #expect(device.settings.stamp(forKey: "remindersSnoozedUntil") == nil)
    #expect(device.localChanges.isEmpty)

    // Le minuteur repasse chaque minute : une seule reprise par pause.
    device.resumeRemindersIfSnoozeEnded(now: t0.addingTimeInterval(60))
    #expect(device.resumes == 1)
}

@Test @MainActor func aRunningSnoozeOrNoSnoozeDoesNotResume() {
    let running = ReminderDevice(enabled: true, snoozedUntil: t0.addingTimeInterval(600))
    running.resumeRemindersIfSnoozeEnded(now: t0)
    #expect(running.resumes == 0)

    let none = ReminderDevice(enabled: true)
    none.resumeRemindersIfSnoozeEnded(now: t0)
    #expect(none.resumes == 0)
}

/// « Reprendre » sur l'autre appareil arrive en négatif. Lu comme avant
/// (`> maintenant`, `> 0`), c'est « pas de pause », sans rien réécrire.
@Test @MainActor func aResumeFromTheOtherDeviceReadsAsNoSnooze() throws {
    let device = ReminderDevice(enabled: true, snoozedUntil: t0.addingTimeInterval(600))
    let value = -t0.timeIntervalSince1970
    #expect(device.settings.applyRemote(.init(key: "remindersSnoozedUntil", json: "\(value)", modifiedAt: t0)))
    let received = try #require(device.settings.syncedValue(forKey: "remindersSnoozedUntil"))
    #expect(Double(received.json) == value)
    // `@AppStorage` se relit à la réception, comme `reloadSyncedStorage`.
    device.snoozedUntilTimestamp = value
    #expect(!(device.snoozedUntilTimestamp > t0.timeIntervalSince1970))
    device.resumeRemindersIfSnoozeEnded(now: t0.addingTimeInterval(660))
    #expect(device.resumes == 0)
    #expect(device.snoozedUntilTimestamp == value)
}

@Test @MainActor func aNewSnoozeFromTheOtherDeviceEndsOnItsOwn() {
    let device = ReminderDevice(enabled: true, snoozedUntil: t0.addingTimeInterval(-60))
    device.resumeRemindersIfSnoozeEnded(now: t0)
    // Une nouvelle pause arrive (l'autre appareil), puis se termine.
    device.snoozedUntilTimestamp = t0.addingTimeInterval(600).timeIntervalSince1970
    device.resumeRemindersIfSnoozeEnded(now: t0.addingTimeInterval(660))
    #expect(device.resumes == 2)
}

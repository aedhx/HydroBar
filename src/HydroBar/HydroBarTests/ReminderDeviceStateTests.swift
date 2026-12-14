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
    var notificationsAuthorized = true
    var handledSnoozeEnd: Double = 0
    let settings: SettingsSyncStore
    private(set) var localChanges: [String] = []
    /// Programmations demandées alors que les rappels étaient actifs, ou non.
    private(set) var scheduledActive = 0
    private(set) var scheduledInactive = 0
    private(set) var resumes = 0

    init(enabled: Bool, snoozedUntil: Date? = nil) {
        let defaults = freshDefaults()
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
}

// MARK: - Autorisation des notifications

@Test @MainActor func aDeniedPermissionNeverTouchesTheSyncedSetting() {
    let device = ReminderDevice(enabled: true)
    device.noteNotificationAuthorization(false)

    #expect(device.storedEnabled == "true")
    #expect(device.settings.stamp(forKey: "notificationsEnabled") == nil)
    #expect(device.localChanges.isEmpty)
    #expect(!device.remindersActive)
    // Les rappels sont réévalués, et aucun n'est programmé.
    #expect(device.scheduledInactive == 1)
    #expect(device.scheduledActive == 0)

    // Une vérification identique ne refait rien.
    device.noteNotificationAuthorization(false)
    #expect(device.scheduledInactive == 1)
}

@Test @MainActor func aPermissionGrantedAgainBringsTheSyncedRemindersBack() {
    let device = ReminderDevice(enabled: true)
    device.noteNotificationAuthorization(false)
    device.noteNotificationAuthorization(true)
    #expect(device.remindersActive)
    #expect(device.scheduledActive == 1)
    #expect(device.localChanges.isEmpty)
}

@Test @MainActor func turningRemindersOnIsSyncedOnlyWhenTheSystemAgrees() {
    let refused = ReminderDevice(enabled: false)
    refused.remindersRequestAnswered(granted: false)
    #expect(refused.storedEnabled == "false")
    #expect(refused.localChanges.isEmpty)
    #expect(!refused.notificationsAuthorized)

    // Le choix de l'utilisateur, accepté par le système, se synchronise.
    let granted = ReminderDevice(enabled: false)
    granted.remindersRequestAnswered(granted: true)
    #expect(granted.storedEnabled == "true")
    #expect(granted.localChanges == ["notificationsEnabled"])
    #expect(granted.remindersActive)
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

@Test @MainActor func aNewSnoozeFromTheOtherDeviceEndsOnItsOwn() {
    let device = ReminderDevice(enabled: true, snoozedUntil: t0.addingTimeInterval(-60))
    device.resumeRemindersIfSnoozeEnded(now: t0)
    // Une nouvelle pause arrive (l'autre appareil), puis se termine.
    device.snoozedUntilTimestamp = t0.addingTimeInterval(600).timeIntervalSince1970
    device.resumeRemindersIfSnoozeEnded(now: t0.addingTimeInterval(660))
    #expect(device.resumes == 2)
}

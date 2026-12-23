//
//  ReminderContextTests.swift
//  HydroBarTests
//
//  Ce que le manager donne au planificateur : « S'adapter à mon rythme » éteint
//  rend l'intervalle fixe, et la fin d'une pause reste connue une fois passée.
//  Le manager lit UserDefaults.standard, isolé pendant les tests.
//

import Testing
import Foundation
@testable import HydroBar

@MainActor
private func withKeys(_ keys: [String], _ body: (UserDefaults) -> Void) {
    precondition(TestIsolation.home != nil, "Écrirait dans les vrais réglages")
    let defaults = UserDefaults.standard
    let saved = keys.map { ($0, defaults.object(forKey: $0)) }
    defer { for (key, value) in saved { defaults.set(value, forKey: key) } }
    body(defaults)
}

@Suite(.serialized) @MainActor struct ReminderContextTests {
    @Test func adaptingTurnsTheSpacingOnAndOff() {
        withKeys(["adaptiveReminders"]) { defaults in
            defaults.set(true, forKey: "adaptiveReminders")
            #expect(HydrationManager.shared.reminderContext(now: Date()).spacesOut)
            defaults.set(false, forKey: "adaptiveReminders")
            let fixed = HydrationManager.shared.reminderContext(now: Date())
            #expect(!fixed.spacesOut)
            #expect(!fixed.behindPace)
        }
    }

    @Test func anEndedSnoozeIsStillKnownToThePlanner() {
        withKeys(["remindersSnoozedUntil"]) { defaults in
            let manager = HydrationManager.shared
            defaults.set(0.0, forKey: "remindersSnoozedUntil")
            #expect(manager.reminderContext(now: Date()).resumedAt == nil)
            #expect(manager.reminderContext(now: Date()).notBefore == nil)
            let ended = Date(timeIntervalSince1970: (Date().timeIntervalSince1970 - 600).rounded())
            defaults.set(ended.timeIntervalSince1970, forKey: "remindersSnoozedUntil")
            #expect(manager.remindersSnoozedUntil == nil)
            #expect(manager.reminderContext(now: Date()).notBefore == ended)
        }
    }

    @Test func theManagerKeepsTheDeviceSwitchLocal() {
        withKeys([DeviceOnlyKeys.remindersOnThisDevice]) { defaults in
            let manager = HydrationManager.shared
            defaults.removeObject(forKey: DeviceOnlyKeys.remindersOnThisDevice)
            #expect(manager.remindersOnThisDevice)
            let enabled = manager.notificationsEnabled
            manager.setRemindersOnThisDevice(false)
            #expect(defaults.object(forKey: DeviceOnlyKeys.remindersOnThisDevice) as? Bool == false)
            #expect(!manager.remindersActive)
            #expect(manager.notificationsEnabled == enabled)
        }
    }

    /// Écran verrouillé dans la minute qui suit un appel : le rappel retiré avant
    /// d'avoir sonné n'écarte plus ses voisins. Parti, il les écarte encore.
    @Test func aReminderAfterACallRemovedBeforeRingingIsForgotten() {
        let manager = HydrationManager.shared
        let saved = (manager.afterCallReminder, manager.isUserAway)
        defer { (manager.afterCallReminder, manager.isUserAway) = saved }
        manager.isUserAway = true
        manager.afterCallReminder = Date().addingTimeInterval(30)
        manager.scheduleNotifications()
        #expect(manager.afterCallReminder == nil)
        let rung = Date().addingTimeInterval(-30)
        manager.afterCallReminder = rung
        manager.scheduleNotifications()
        #expect(manager.afterCallReminder == rung)
    }

    /// « Reprendre » finit la pause maintenant : le compte repart d'ici. Une
    /// version sans ce signe lit une valeur négative comme « pas de pause ».
    @Test func resumingEndsTheSnoozeNow() {
        withKeys(["remindersSnoozedUntil"]) { defaults in
            let manager = HydrationManager.shared
            let before = Date()
            defaults.set(before.addingTimeInterval(3_600).timeIntervalSince1970, forKey: "remindersSnoozedUntil")
            manager.resumeReminders()
            #expect(manager.remindersSnoozedUntil == nil)
            #expect(manager.snoozedUntilTimestamp < 0)
            let context = manager.reminderContext(now: Date())
            #expect(context.notBefore == nil)
            #expect(context.resumedAt.map { abs($0.timeIntervalSince(before)) < 60 } == true)
        }
    }
}

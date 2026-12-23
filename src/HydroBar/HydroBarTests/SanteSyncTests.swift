//
//  SanteSyncTests.swift
//  HydroBarTests
//
//  Les six réglages synchronisés du sous-projet Santé, et l'absence de toute
//  donnée de Santé ou de météo dans la synchro (spec Santé § 3.4, 4.3, 5, 6.2).
//

import Testing
import Foundation
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.santeSync.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@Test func santeSyncAddsTheSixSharedKeys() {
    let added: [String: SyncedSettings.ValueType] = [
        "goalBonus": .string, "programWake": .bool, "programBedtime": .bool,
        "programBedtimeLeadMinutes": .int, "challengeActive": .string, "challengeHistory": .string,
    ]
    for (key, type) in added {
        #expect(SyncedSettings.registry[key] == type, "\(key)")
    }
    // `usageReason` (raison d'usage), son drapeau neutre, les pauses, les jalons fêtés et le coach sont lus directement eux aussi.
    #expect(SyncedSettings.directKeys == Set(added.keys).union(["usageReason", "goalSuggestionsOff", StreakPauseStore.key,
                                                                MilestoneTracker.celebratedKey,
                                                                Coach.enabledKey, CoachLog.key, HabitCue.key]))
}

@Test func streakAndUsageReasonJoinTheSyncedSettings() {
    // Fusion de la série calme et de la raison d'usage : la série, ses pauses,
    // ses jalons fêtés et la raison suivent l'utilisateur ; « déjà demandé »
    // et « amorcé » restent locaux.
    #expect(SyncedSettings.registry["showStreak"] == .bool)
    #expect(SyncedSettings.registry[UsageReasonStore.reasonKey] == .string)
    #expect(SyncedSettings.registry[UsageReasonStore.suggestionsOffKey] == .bool)
    #expect(SyncedSettings.registry[UsageReasonStore.askedKey] == nil)
    #expect(SyncedSettings.registry[MilestoneTracker.seededKey] == nil)
    #expect(UsageReasonGate.key == UsageReasonStore.reasonKey)
    #expect(UsageReasonGate.medical == UsageReason.medical.rawValue)
}

@Test func santeSyncCarriesNoHealthNorWeatherKey() {
    #expect(SyncedSettings.keys.isDisjoint(with: DeviceOnlyKeys.all))
    let forbidden = ["health", "workout", "weather", "heat", "temperature", "celsius", "location"]
    for key in SyncedSettings.keys {
        let lowered = key.lowercased()
        #expect(!forbidden.contains { lowered.contains($0) }, "\(key)")
    }
}

@Test func santeSyncDirectKeysAreReadWithoutAProperty() {
    let defaults = freshDefaults()
    let direct = SyncedStorage.entries(for: HydrationManager.self).filter { SyncedSettings.directKeys.contains($0.key) }
    #expect(Set(direct.map(\.key)) == SyncedSettings.directKeys)
    defaults.set("x", forKey: GoalBonusState.key)
    // Lues à la demande dans UserDefaults : rien à recharger.
    for entry in direct {
        #expect(!entry.reload(HydrationManager.shared, defaults), "\(entry.key)")
    }
}

@Test @MainActor func santeSyncNewKeysTravelAsJSON() throws {
    let source = freshDefaults()
    let bonus = GoalBonusState(day: "2026-12-14", ml: 400).encoded()
    source.set(bonus, forKey: GoalBonusState.key)
    source.set(60, forKey: ReminderPrograms.bedtimeLeadKey)
    source.set(true, forKey: ReminderPrograms.wakeKey)
    let bonusJSON = try #require(SyncedSettings.json(forKey: GoalBonusState.key, in: source))
    #expect(SyncedSettings.json(forKey: ReminderPrograms.bedtimeLeadKey, in: source) == "60")
    #expect(SyncedSettings.json(forKey: ReminderPrograms.wakeKey, in: source) == "true")

    let target = freshDefaults()
    let settings = SettingsSyncStore(defaults: target, now: { t0 })
    settings.startObserving()
    #expect(settings.applyRemote(.init(key: GoalBonusState.key, json: bonusJSON, modifiedAt: t0)))
    #expect(settings.applyRemote(.init(key: ReminderPrograms.bedtimeLeadKey, json: "60", modifiedAt: t0)))
    #expect(target.string(forKey: GoalBonusState.key) == bonus)
    #expect(ReminderPrograms.load(from: target).bedtimeLeadMinutes == 60)
}

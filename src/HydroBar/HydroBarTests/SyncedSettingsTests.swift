//
//  SyncedSettingsTests.swift
//  HydroBarTests
//
//  Réglages synchronisés (spec § 6) : registre, tampons, absence de boucle.
//  Chaque test a sa propre suite UserDefaults ; ceux qui écrivent tournent
//  sur le fil principal, comme l'exige `SettingsSyncStore`.
//

import Testing
import Foundation
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.synced.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@Test func theRegistryHoldsTheSharedSettingsOnly() {
    // 24, plus `showStreak` et `usageReason` depuis la fusion de la série calme,
    // puis les pauses, les jalons fêtés et `goalSuggestionsOff`.
    #expect(SyncedSettings.keys.count == 29)
    #expect(SyncedSettings.keys.isSuperset(of: ["targetMl", "quickPresets", "dayPlan", "hiddenDrinks", "remindersSnoozedUntil"]))
    // Propres à l'appareil (spec § 6.3) : jamais synchronisés.
    #expect(SyncedSettings.keys.isDisjoint(with: ["menuBarIconStyle", "appLanguage", "doNotDisturb", "lastWaterAddedDate",
                                                   "allowDestructiveDeepLinks", "focusDayKind", "bottleNumber"]))
}

@Test func valuesTravelAsJSONOfTheirType() {
    let defaults = freshDefaults()
    defaults.set(2250.0, forKey: "targetMl")
    defaults.set(true, forKey: "lastCallEnabled")
    defaults.set(8, forKey: "activeHoursStart")
    defaults.set("cl", forKey: "selectedUnit")
    #expect(SyncedSettings.json(forKey: "targetMl", in: defaults) == "2250")
    #expect(SyncedSettings.json(forKey: "lastCallEnabled", in: defaults) == "true")
    #expect(SyncedSettings.json(forKey: "activeHoursStart", in: defaults) == "8")
    #expect(SyncedSettings.json(forKey: "selectedUnit", in: defaults) == "\"cl\"")
    #expect(SyncedSettings.json(forKey: "weekdayGoals", in: defaults) == nil)

    let other = freshDefaults()
    #expect(SyncedSettings.write(json: "2250", forKey: "targetMl", to: other))
    #expect(other.double(forKey: "targetMl") == 2250)
    #expect(!SyncedSettings.write(json: "\"many\"", forKey: "targetMl", to: other))
    #expect(!SyncedSettings.write(json: "true", forKey: "menuBarIconStyle", to: other))
}

@Test @MainActor func aLocalWriteIsStampedAndAnnounced() {
    let defaults = freshDefaults()
    let store = SettingsSyncStore(defaults: defaults, now: { t0.addingTimeInterval(0.7) })
    var announced: [String] = []
    store.onLocalChange = { announced.append($0) }
    store.startObserving()
    defer { store.stopObserving() }

    defaults.set(2400.0, forKey: "targetMl")
    #expect(announced == ["targetMl"])
    // Tampon à la seconde entière : il se compare égal après un passage par iCloud.
    #expect(store.stamp(forKey: "targetMl") == t0)
    // Une clé hors registre n'est ni tamponnée ni annoncée.
    defaults.set("drop", forKey: "menuBarIconStyle")
    #expect(announced == ["targetMl"])
}

@Test @MainActor func writingTheSameValueAgainIsNotAChange() {
    let defaults = freshDefaults()
    defaults.set(2400.0, forKey: "targetMl")
    let store = SettingsSyncStore(defaults: defaults, now: { t0 })
    var announced = 0
    store.onLocalChange = { _ in announced += 1 }
    store.startObserving()
    defer { store.stopObserving() }
    defaults.set(2400.0, forKey: "targetMl")
    #expect(announced == 0)
    #expect(store.stamp(forKey: "targetMl") == nil)
}

@Test @MainActor func aReceivedValueIsWrittenWithoutEcho() {
    let defaults = freshDefaults()
    let store = SettingsSyncStore(defaults: defaults, now: { t0 })
    var announced = 0
    store.onLocalChange = { _ in announced += 1 }
    store.startObserving()
    defer { store.stopObserving() }

    let applied = store.applyRemote(SyncMerge.SettingUpdate(key: "targetMl", json: "2600", modifiedAt: t0.addingTimeInterval(-90)))
    #expect(applied)
    #expect(defaults.double(forKey: "targetMl") == 2600)
    // Pas de renvoi, et le tampon est celui de la fiche, pas « maintenant ».
    #expect(announced == 0)
    #expect(store.stamp(forKey: "targetMl") == t0.addingTimeInterval(-90))
    #expect(!store.applyRemote(SyncMerge.SettingUpdate(key: "menuBarIconStyle", json: "\"drop\"", modifiedAt: t0)))
}

@Test func onlyStoredKeysAreSentAndUnstampedOnesDateFromTheEpoch() {
    let defaults = freshDefaults()
    defaults.set(2400.0, forKey: "targetMl")
    defaults.set("drop", forKey: "menuBarIconStyle")
    let store = SettingsSyncStore(defaults: defaults, now: { t0 })
    #expect(store.storedKeys == ["targetMl"])
    let value = store.syncedValue(forKey: "targetMl")
    #expect(value?.json == "2400")
    #expect(value?.modifiedAt == Date(timeIntervalSince1970: 0))
    #expect(store.syncedValue(forKey: "bottleCapacityMl") == nil)
}

@Test func debugStateNamesMapToStates() {
    #expect(SyncState(debugName: "quotafull", now: t0) == .quotaFull)
    #expect(SyncState(debugName: "uptodate", now: t0) == .upToDate(lastSync: t0.addingTimeInterval(-120)))
    #expect(SyncState(debugName: "newer", now: t0) == .newerVersionElsewhere)
    #expect(SyncState(debugName: "clouddeleted", now: t0) == .cloudDataDeleted)
    #expect(SyncState(debugName: "bogus", now: t0) == nil)
}

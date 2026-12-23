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
    // puis les pauses, les jalons fêtés, `goalSuggestionsOff`, le coach, son journal et le déclic.
    // Le seul test qui compte : un réglage de plus ne change que ce nombre.
    #expect(SyncedSettings.keys.count == 32)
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

/// Le coach (spec Coach § A2, A3) : allumé ou non, ce qu'il retient, le déclic.
@Test @MainActor func coachSettingsTravelAndComeBackIdentical() throws {
    #expect(SyncedSettings.registry[Coach.enabledKey] == .bool)
    #expect(SyncedSettings.registry[CoachLog.key] == .string)
    #expect(SyncedSettings.registry[HabitCue.key] == .string)
    let keys = ["coachEnabled", "coachLog", "habitCue"]
    #expect(SyncedSettings.directKeys.isSuperset(of: keys))

    var log = CoachLog()
    log.noteDismissed(.coffee, day: "2026-12-16")
    let cue = HabitCue(moment: .custom, text: "je sors le « chien » 🐕", minuteOfDay: 510, startDay: "2026-12-16")
    let source = freshDefaults(), target = freshDefaults()
    source.set(false, forKey: Coach.enabledKey)
    source.set(log.encoded(), forKey: CoachLog.key)
    source.set(cue.encoded(), forKey: HabitCue.key)

    let store = SettingsSyncStore(defaults: target, now: { t0 })
    var announced = 0
    store.onLocalChange = { _ in announced += 1 }
    store.startObserving()
    defer { store.stopObserving() }
    for key in keys {
        let json = try #require(SyncedSettings.json(forKey: key, in: source))
        // Clés de jour toujours grégoriennes : rien à réparer à la réception.
        #expect(SyncedSettings.repairingDayKeys(json, forKey: key, calendar: .current, now: t0) == json)
        #expect(store.applyRemote(.init(key: key, json: json, modifiedAt: t0)))
        #expect(SyncedSettings.json(forKey: key, in: target) == json)
    }
    #expect(announced == 0)
    #expect(target.object(forKey: Coach.enabledKey) as? Bool == false)
    #expect(CoachLog.decode(target.string(forKey: CoachLog.key) ?? "") == log)
    // Le déclic arrive sans son texte libre, resté sur l'appareil d'origine.
    let received = target.string(forKey: HabitCue.key) ?? ""
    #expect(!received.contains("chien"))
    #expect(HabitCue.decode(received)?.text == nil)
    #expect(HabitCue.decode(received, localText: cue.encodedText()) == cue)
}

/// Le texte libre du déclic peut parler de santé (« je prends mes
/// médicaments ») : jamais dans iCloud (règle App Store 5.1.3).
@Test func theCueTextNeverSyncs() {
    #expect(DeviceOnlyKeys.habitCueText == HabitCue.textKey)
    #expect(DeviceOnlyKeys.all.contains(HabitCue.textKey))
    #expect(SyncedSettings.registry[HabitCue.textKey] == nil)
    #expect(!SyncedSettings.directKeys.contains(HabitCue.textKey))
    let defaults = freshDefaults()
    let cue = HabitCue(moment: .custom, text: "je prends mes médicaments", minuteOfDay: 510, startDay: "2026-12-16")
    defaults.set(cue.encoded(), forKey: HabitCue.key)
    defaults.set(cue.encodedText(), forKey: HabitCue.textKey)
    let store = SettingsSyncStore(defaults: defaults, now: { t0 })
    #expect(store.storedKeys == [HabitCue.key])
    #expect(store.syncedValue(forKey: HabitCue.key)?.json.contains("médicaments") == false)
}

/// Le texte libre part avec le déclic qu'il complétait : retiré ou remplacé
/// ailleurs, il ne reste pas ici. Le même déclic reçu le garde, et à une autre
/// heure le texte la suit.
@Test @MainActor func theCueTextLeavesWithItsCue() throws {
    let cue = HabitCue(moment: .custom, text: "je prends mes médicaments", minuteOfDay: 510, startDay: "2026-12-16")
    var later = cue, restarted = cue, waking = cue
    later.minuteOfDay = 520
    restarted.startDay = "2026-12-20"
    waking.moment = .wakeUp
    let newer = #"{"minuteOfDay":510,"moment":"nap","startDay":"2026-12-16"}"#
    let cases = [(cue.encoded(), cue.encodedText()), (later.encoded(), later.encodedText()), ("", ""),
                 (restarted.encoded(), ""), (waking.encoded(), ""), (newer, "")]
    for (raw, expected) in cases {
        let defaults = freshDefaults(), source = freshDefaults()
        defaults.set(cue.encoded(), forKey: HabitCue.key)
        defaults.set(cue.encodedText(), forKey: HabitCue.textKey)
        source.set(raw, forKey: HabitCue.key)
        let json = try #require(SyncedSettings.json(forKey: HabitCue.key, in: source))
        let store = SettingsSyncStore(defaults: defaults, now: { t0 })
        // Un autre réglage reçu n'y touche pas.
        store.applyRemote(.init(key: Coach.enabledKey, json: "true", modifiedAt: t0))
        #expect(defaults.string(forKey: HabitCue.textKey) == cue.encodedText())
        #expect(store.applyRemote(.init(key: HabitCue.key, json: json, modifiedAt: t0)))
        #expect((defaults.string(forKey: HabitCue.textKey) ?? "") == expected, "\(raw)")
        #expect(HabitCue.decode(raw, localText: defaults.string(forKey: HabitCue.textKey) ?? "")?.text == (expected.isEmpty ? nil : cue.text))
    }
}

@Test @MainActor func anUnreadableCoachValueIsHarmless() {
    let defaults = freshDefaults()
    let store = SettingsSyncStore(defaults: defaults, now: { t0 })
    // Mauvais type : refusée, la valeur d'ici reste.
    defaults.set(true, forKey: Coach.enabledKey)
    #expect(!store.applyRemote(.init(key: Coach.enabledKey, json: "\"oui\"", modifiedAt: t0)))
    #expect(!store.applyRemote(.init(key: CoachLog.key, json: "{\"advice\":{}}", modifiedAt: t0)))
    #expect(defaults.bool(forKey: Coach.enabledKey))
    // Bon type, contenu illisible : aucun conseil arrêté ni refusé, aucun déclic.
    // Un champ inconnu reste dans le journal, sans effet.
    for text in ["", "???", "{\"advice\":[1]}", "{\"moment\":null}"] {
        defaults.set(text, forKey: CoachLog.key)
        defaults.set(text, forKey: HabitCue.key)
        let log = CoachLog.decode(defaults.string(forKey: CoachLog.key) ?? "")
        for kind in CoachAdviceKind.allCases {
            #expect(!log.isStopped(kind))
            #expect(log.allows(kind, on: t0, calendar: Calendar(identifier: .gregorian)))
        }
        #expect(HabitCue.decode(defaults.string(forKey: HabitCue.key) ?? "") == nil)
    }
}

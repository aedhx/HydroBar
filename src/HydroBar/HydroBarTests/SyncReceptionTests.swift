//
//  SyncReceptionTests.swift
//  HydroBarTests
//
//  Ce que fait une réception (spec § 5.4) : la dernière prise pour les
//  rappels, la notification affichée à retirer, et les réglages reçus relus
//  par le manager sans devenir des modifications locales.
//

import Testing
import Foundation
import SwiftUI
import Combine
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000) // 2026-09-21 14:13:20 UTC

private var utc: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}

private func outcome(adding events: [IntakeEvent]) -> SyncMerge.Outcome {
    SyncMerge.Outcome(log: IntakeLog(), logChanged: !events.isEmpty, addedEvents: events)
}

// MARK: - Prises reçues

@Test func theLatestReceivedIntakeRestartsTheReminders() {
    let received = outcome(adding: [
        IntakeEvent(date: t0.addingTimeInterval(-3600), amountMl: 250),
        IntakeEvent(date: t0.addingTimeInterval(-600), amountMl: 200),
        // Un total repris de l'ancien format n'est pas une prise réelle.
        IntakeEvent(date: t0.addingTimeInterval(-60), amountMl: 1500, isAggregate: true),
        // Une horloge en avance sur l'autre appareil : pas de date à venir.
        IntakeEvent(date: t0.addingTimeInterval(600), amountMl: 300),
    ])
    #expect(received.latestIntakeDate(notAfter: t0) == t0.addingTimeInterval(-600))
    #expect(outcome(adding: []).latestIntakeDate(notAfter: t0) == nil)
}

@Test func onlyAnIntakeOfTodayClearsTheShownReminder() {
    let yesterday = outcome(adding: [IntakeEvent(date: t0.addingTimeInterval(-86_400), amountMl: 250)])
    let today = outcome(adding: [IntakeEvent(date: t0.addingTimeInterval(-3600), amountMl: 250)])
    #expect(!yesterday.addsIntake(sameDayAs: t0, calendar: utc))
    #expect(today.addsIntake(sameDayAs: t0, calendar: utc))
    #expect(!outcome(adding: []).addsIntake(sameDayAs: t0, calendar: utc))
}

// MARK: - Réglages reçus

/// `@AppStorage` dans un objet, comme dans `HydrationManager`.
private final class StoredModel {
    @AppStorage private var raw: String
    @AppStorage private var goal: Double

    init(store: UserDefaults) {
        _raw = AppStorage(wrappedValue: "", "quickPresets", store: store)
        _goal = AppStorage(wrappedValue: 2000, "targetMl", store: store)
    }

    var presetsRaw: String {
        get { raw }
        set { raw = newValue }
    }

    var targetMl: Double {
        get { goal }
        set { goal = newValue }
    }
}

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.reception.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@Test @MainActor func aReceivedSettingIsReloadedWithoutBecomingALocalEdit() {
    let defaults = freshDefaults()
    let model = StoredModel(store: defaults)
    let settings = SettingsSyncStore(defaults: defaults, now: { t0 })
    var localChanges: [String] = []
    settings.onLocalChange = { localChanges.append($0) }
    // Écrites par le modèle avant la réception : `@AppStorage` les garde.
    model.presetsRaw = "[local]"
    model.targetMl = 1800
    settings.startObserving()

    let remoteDate = t0.addingTimeInterval(-60)
    #expect(settings.applyRemote(.init(key: "quickPresets", json: "\"[remote]\"", modifiedAt: remoteDate)))
    #expect(settings.applyRemote(.init(key: "targetMl", json: "2400", modifiedAt: remoteDate)))
    #expect(defaults.string(forKey: "quickPresets") == "[remote]")

    #expect(StoredSettingReload.reload(\.presetsRaw, of: model, fromKey: "quickPresets", in: defaults))
    #expect(StoredSettingReload.reload(\.targetMl, of: model, fromKey: "targetMl", in: defaults))
    #expect(model.presetsRaw == "[remote]")
    #expect(model.targetMl == 2400)
    // Déjà à jour : rien à refaire.
    #expect(!StoredSettingReload.reload(\.presetsRaw, of: model, fromKey: "quickPresets", in: defaults))
    // Ni tampon local ni renvoi : la valeur reste datée de sa fiche.
    #expect(localChanges.isEmpty)
    #expect(settings.stamp(forKey: "quickPresets") == remoteDate)
    #expect(settings.stamp(forKey: "targetMl") == remoteDate)
}

@Test func everySyncedSettingIsReloadedByTheManager() {
    #expect(Set(SyncedStorage.entries(for: HydrationManager.self).map(\.key)) == SyncedSettings.keys)
    #expect(SyncedStorage.entries(for: HydrationManager.self).count == SyncedSettings.keys.count)
}

// MARK: - Réglages reçus, valeur par valeur

/// Les 19 `@AppStorage` synchronisés du manager, mêmes noms et mêmes clés,
/// sur un domaine de test. Le manager de l'app (hôte des tests) écrit dans
/// les vraies préférences : on ne le fait pas tourner ici.
private final class SyncedStorageModel: SyncedSettingsStorage {
    @AppStorage var storedTargetMl: Double
    @AppStorage var weekdayGoalsRaw: String
    @AppStorage var quickPresetsRaw: String
    @AppStorage var storedSelectedUnitRaw: String
    @AppStorage var dismissedSuggestionsRaw: String
    @AppStorage var activeHoursStart: Int
    @AppStorage var activeHoursEnd: Int
    @AppStorage var dayPlanRaw: String
    @AppStorage var bottleModeEnabled: Bool
    @AppStorage var bottleCapacityMl: Double
    @AppStorage var notificationsEnabled: Bool
    @AppStorage var storedNotificationInterval: String
    @AppStorage var customNotificationMinutes: Int
    @AppStorage var adaptiveReminders: Bool
    @AppStorage var lastCallEnabled: Bool
    @AppStorage var snoozedUntilTimestamp: Double
    @AppStorage var weeklySummaryEnabled: Bool
    @AppStorage var hiddenDrinksRaw: String
    @AppStorage var showStreak: Bool

    init(store: UserDefaults) {
        _storedTargetMl = AppStorage(wrappedValue: 2000, "targetMl", store: store)
        _weekdayGoalsRaw = AppStorage(wrappedValue: "", "weekdayGoals", store: store)
        _quickPresetsRaw = AppStorage(wrappedValue: "", QuickPresetStorage.key, store: store)
        _storedSelectedUnitRaw = AppStorage(wrappedValue: "cl", "selectedUnit", store: store)
        _dismissedSuggestionsRaw = AppStorage(wrappedValue: "", "dismissedPresetSuggestions", store: store)
        _activeHoursStart = AppStorage(wrappedValue: 8, "activeHoursStart", store: store)
        _activeHoursEnd = AppStorage(wrappedValue: 22, "activeHoursEnd", store: store)
        _dayPlanRaw = AppStorage(wrappedValue: "", "dayPlan", store: store)
        _bottleModeEnabled = AppStorage(wrappedValue: false, "bottleModeEnabled", store: store)
        _bottleCapacityMl = AppStorage(wrappedValue: 750, "bottleCapacityMl", store: store)
        _notificationsEnabled = AppStorage(wrappedValue: false, "notificationsEnabled", store: store)
        _storedNotificationInterval = AppStorage(wrappedValue: "30", "notificationInterval", store: store)
        _customNotificationMinutes = AppStorage(wrappedValue: 60, "customNotificationMinutes", store: store)
        _adaptiveReminders = AppStorage(wrappedValue: true, "adaptiveReminders", store: store)
        _lastCallEnabled = AppStorage(wrappedValue: true, "lastCallEnabled", store: store)
        _snoozedUntilTimestamp = AppStorage(wrappedValue: 0, "remindersSnoozedUntil", store: store)
        _weeklySummaryEnabled = AppStorage(wrappedValue: true, "weeklySummaryEnabled", store: store)
        _hiddenDrinksRaw = AppStorage(wrappedValue: "", "hiddenDrinks", store: store)
        _showStreak = AppStorage(wrappedValue: true, "showStreak", store: store)
    }
}

/// `nom de la propriété → clé UserDefaults` de chaque `@AppStorage` d'un
/// objet, lus par réflexion (sans rien lire ni écrire dans UserDefaults).
private func appStorageKeys(of object: Any) -> [String: String] {
    var keys: [String: String] = [:]
    for child in Mirror(reflecting: object).children {
        guard let label = child.label, label.hasPrefix("_"),
              String(describing: type(of: child.value)).hasPrefix("AppStorage<"),
              let location = Mirror(reflecting: child.value).children.first(where: { $0.label == "location" }),
              let key = Mirror(reflecting: location.value).children.first(where: { $0.label == "key" })?.value as? String
        else { continue }
        keys[String(label.dropFirst())] = key
    }
    return keys
}

@Test func theTestModelReadsTheSameKeysAsTheManager() {
    let model = appStorageKeys(of: SyncedStorageModel(store: freshDefaults()))
    let manager = appStorageKeys(of: HydrationManager.shared)
    #expect(model.count == 19)
    for (property, key) in model {
        #expect(manager[property] == key, "\(property)")
    }
}

@Test @MainActor func everyReceivedSettingReachesItsPropertyWithItsValue() {
    let defaults = freshDefaults()
    let model = SyncedStorageModel(store: defaults)
    // Écrites par le modèle d'abord : chaque `@AppStorage` garde sa valeur.
    model.storedTargetMl = 2000
    model.weekdayGoalsRaw = "w0"
    model.quickPresetsRaw = "q0"
    model.storedSelectedUnitRaw = "cl"
    model.dismissedSuggestionsRaw = "d0"
    model.activeHoursStart = 8
    model.activeHoursEnd = 22
    model.dayPlanRaw = "p0"
    model.bottleModeEnabled = false
    model.bottleCapacityMl = 750
    model.notificationsEnabled = false
    model.storedNotificationInterval = "30"
    model.customNotificationMinutes = 60
    model.adaptiveReminders = true
    model.lastCallEnabled = true
    model.snoozedUntilTimestamp = 0
    model.weeklySummaryEnabled = true
    model.hiddenDrinksRaw = "h0"
    model.showStreak = true

    // Puis reçues, une valeur distincte par clé, sans passer par le modèle.
    let settings = SettingsSyncStore(defaults: defaults, now: { t0 })
    settings.startObserving()
    let received: [String: String] = [
        "targetMl": "2450", "weekdayGoals": "\"w1\"", "quickPresets": "\"q1\"", "selectedUnit": "\"ml\"",
        "dismissedPresetSuggestions": "\"d1\"", "activeHoursStart": "7", "activeHoursEnd": "21",
        "dayPlan": "\"p1\"", "bottleModeEnabled": "true", "bottleCapacityMl": "1000",
        "notificationsEnabled": "true", "notificationInterval": "\"60\"", "customNotificationMinutes": "45",
        "adaptiveReminders": "false", "lastCallEnabled": "false", "remindersSnoozedUntil": "1790003600",
        "weeklySummaryEnabled": "false", "hiddenDrinks": "\"h1\"",
        "goalBonus": "\"g1\"", "programWake": "true", "programBedtime": "true",
        "programBedtimeLeadMinutes": "30", "challengeActive": "\"a1\"", "challengeHistory": "\"c1\"",
        "showStreak": "false", "usageReason": "\"habit\"", "goalSuggestionsOff": "true",
        "streakPauses": "\"AQID\"", "celebratedMilestones": "[\"days7\"]",
        "coachEnabled": "false", "coachLog": "\"l1\"", "habitCue": "\"u1\"",
    ]
    #expect(Set(received.keys) == SyncedSettings.keys)
    for (key, json) in received {
        #expect(settings.applyRemote(.init(key: key, json: json, modifiedAt: t0)), "\(key)")
    }

    SyncedStorage.reload(model, from: defaults)

    #expect(model.storedTargetMl == 2450)
    #expect(model.weekdayGoalsRaw == "w1")
    #expect(model.quickPresetsRaw == "q1")
    #expect(model.storedSelectedUnitRaw == "ml")
    #expect(model.dismissedSuggestionsRaw == "d1")
    #expect(model.activeHoursStart == 7)
    #expect(model.activeHoursEnd == 21)
    #expect(model.dayPlanRaw == "p1")
    #expect(model.bottleModeEnabled)
    #expect(model.bottleCapacityMl == 1000)
    #expect(model.notificationsEnabled)
    #expect(model.storedNotificationInterval == "60")
    #expect(model.customNotificationMinutes == 45)
    #expect(!model.adaptiveReminders)
    #expect(!model.lastCallEnabled)
    #expect(model.snoozedUntilTimestamp == 1_790_003_600)
    #expect(!model.weeklySummaryEnabled)
    #expect(model.hiddenDrinksRaw == "h1")
    #expect(!model.showStreak)
    // La raison d'usage n'a pas de propriété : lue dans UserDefaults.
    #expect(defaults.string(forKey: "usageReason") == "habit")
    #expect(defaults.bool(forKey: "goalSuggestionsOff"))
    // Les pauses (données) et les jalons fêtés (liste) non plus.
    #expect(defaults.data(forKey: "streakPauses") == Data([1, 2, 3]))
    #expect(defaults.stringArray(forKey: "celebratedMilestones") == ["days7"])
    // Les six réglages du sous-projet Santé n'ont pas de propriété : lus dans UserDefaults.
    #expect(defaults.string(forKey: "goalBonus") == "g1")
    #expect(defaults.bool(forKey: "programWake"))
    #expect(defaults.bool(forKey: "programBedtime"))
    #expect(defaults.integer(forKey: "programBedtimeLeadMinutes") == 30)
    #expect(defaults.string(forKey: "challengeActive") == "a1")
    #expect(defaults.string(forKey: "challengeHistory") == "c1")
    // Le coach non plus.
    #expect(defaults.object(forKey: "coachEnabled") as? Bool == false)
    #expect(defaults.string(forKey: "coachLog") == "l1")
    #expect(defaults.string(forKey: "habitCue") == "u1")
}

// MARK: - Une réception dans le journal et ses effets

/// L'hôte d'une réception, sans le manager de l'app : journal réel (sans
/// fichier), effets notés dans l'ordre.
private final class ReceptionHost: SyncReceptionHost {
    let journal: HydrationStore
    let settingsSync: SettingsSyncStore
    var targetMl: Double = 2000
    var lastDrinkDate: Date?
    private(set) var effects: [String] = []
    var knownBottleCapacityMl = Bottle.defaultCapacityMl
    private var storedBottle = 1
    var currentBottle: Int { Bottle.current(stored: storedBottle, events: journal.log.events, on: t0, calendar: utc) }

    init(journal: HydrationStore) {
        self.journal = journal
        settingsSync = SettingsSyncStore(defaults: freshDefaults(), now: { t0 })
    }

    func rollOverIfNewDay() -> Bool { false }
    func reloadSyncedStorage() { effects.append("reload") }
    func startNewBottle() {
        storedBottle = currentBottle + 1
        effects.append("newBottle")
    }
    func publishJournal() { effects.append("publish") }
    func reminderAnsweredElsewhere() { effects.append("answered") }
    func scheduleNotifications() { effects.append("schedule") }
    func celebrateIfGoalJustReached(previousTotal: Double) { effects.append("celebrate") }
    func skipGoalCelebration(on day: Date) { effects.append("skipCelebration") }
    func syncToAppGroup() { effects.append("widget") }
}

/// Le journal local (250 ml bus ici) et la prise de 300 ml reçue de l'autre
/// appareil, fusionnée comme le fait le coordinateur.
@MainActor
private func receptionOfAnotherDevicesDrink(goal: Double, initialSync: Bool)
    -> (host: ReceptionHost, outcome: SyncMerge.Outcome, localChanges: () -> Int) {
    let journal = HydrationStore(calendar: utc, now: { t0 })
    let host = ReceptionHost(journal: journal)
    host.targetMl = goal
    host.lastDrinkDate = t0.addingTimeInterval(-3600)
    _ = journal.add(amountMl: 250, goalMl: goal)
    var changes = 0
    let subscription = journal.changes.sink { _ in changes += 1 }
    let drunkElsewhere = IntakeEvent(date: t0.addingTimeInterval(-60), amountMl: 300)
    var outcome = SyncMerge.apply([SyncMapper.record(for: drunkElsewhere)], to: journal.log,
                                  settingKeys: SyncedSettings.keys, localSetting: { _ in nil })
    outcome.isInitialSync = initialSync
    return (host, outcome, { withExtendedLifetime(subscription) { changes } })
}

@Test @MainActor func aReceivedDrinkCountsWithoutUndoNorLocalChange() {
    let (host, outcome, localChanges) = receptionOfAnotherDevicesDrink(goal: 2000, initialSync: false)
    #expect(host.journal.canUndo)

    SyncReception.apply(outcome, to: host, now: t0)

    #expect(host.journal.todayTotal == 550)
    #expect(localChanges() == 0)
    // La pile d'annulation est celle d'avant : « annuler » retire le verre
    // bu ici, jamais celui de l'autre appareil.
    #expect(host.journal.undo())
    #expect(host.journal.todayTotal == 300)
    #expect(host.lastDrinkDate == t0.addingTimeInterval(-60))
    #expect(host.effects == ["publish", "answered", "schedule", "celebrate", "widget"])
}

@Test @MainActor func aFirstSyncThatReachesTheGoalDoesNotCelebrateLate() {
    let (host, outcome, _) = receptionOfAnotherDevicesDrink(goal: 500, initialSync: true)
    SyncReception.apply(outcome, to: host, now: t0)
    #expect(host.journal.todayTotal == 550)
    #expect(host.effects.contains("skipCelebration"))
    #expect(!host.effects.contains("celebrate"))
    // Marqué avant que l'anneau ne bouge : la fête de l'iPhone ne part pas non plus.
    #expect(host.effects.firstIndex(of: "skipCelebration")! < host.effects.firstIndex(of: "publish")!)
}

@Test @MainActor func anOrdinaryReceivedDrinkCanStillCelebrate() {
    let (host, outcome, _) = receptionOfAnotherDevicesDrink(goal: 500, initialSync: false)
    SyncReception.apply(outcome, to: host, now: t0)
    #expect(host.effects.contains("celebrate"))
    #expect(!host.effects.contains("skipCelebration"))
}

@Test @MainActor func aFirstSyncBelowTheGoalLeavesTheCelebrationForLater() {
    let (host, outcome, _) = receptionOfAnotherDevicesDrink(goal: 2000, initialSync: true)
    SyncReception.apply(outcome, to: host, now: t0)
    #expect(!host.effects.contains("skipCelebration"))
    #expect(!host.effects.contains("celebrate"))
}

// MARK: - Contenance de la gourde agrandie ailleurs

/// Des prises (minutes avant `t0`, ml, gourde) et une contenance passée de
/// 750 ml à 1 L dix minutes avant `t0`, reçues dans le même lot.
@MainActor
private func receptionOfABiggerBottle(_ drinks: [(minutesAgo: Double, ml: Double, bottle: Int)]) -> ReceptionHost {
    let host = ReceptionHost(journal: HydrationStore(calendar: utc, now: { t0 }))
    let events = drinks.map { IntakeEvent(date: t0.addingTimeInterval(-60 * $0.minutesAgo), amountMl: $0.ml, bottle: $0.bottle) }
    var outcome = SyncMerge.apply(events.map { SyncMapper.record(for: $0) }, to: host.journal.log,
                                  settingKeys: SyncedSettings.keys, localSetting: { _ in nil })
    outcome.settings = [.init(key: "bottleCapacityMl", json: "1000", modifiedAt: t0.addingTimeInterval(-600))]
    SyncReception.apply(outcome, to: host, now: t0)
    #expect(host.knownBottleCapacityMl == 1000)
    #expect(host.effects.contains("reload"))
    return host
}

/// Sinon elle se rouvrirait ici, à 750 ml sur 1 L.
@Test @MainActor func aBottleFinishedThenEnlargedElsewhereGivesWayToANewOne() {
    let host = receptionOfABiggerBottle([(30, 500, 1), (20, 250, 1)])
    #expect(host.effects.first == "newBottle")
    #expect(host.currentBottle == 2)
}

/// 500 ml au moment du changement, 900 à l'arrivée : la gourde continue.
@Test @MainActor func aBottleEnlargedThenDrunkElsewhereGoesOn() {
    let host = receptionOfABiggerBottle([(30, 500, 1), (5, 400, 1)])
    #expect(!host.effects.contains("newBottle"))
    #expect(host.currentBottle == 1)
}

/// L'autre appareil a déjà ouvert la suivante : pas une troisième.
@Test @MainActor func aNextBottleStartedElsewhereIsKept() {
    let host = receptionOfABiggerBottle([(30, 750, 1), (5, 800, 2)])
    #expect(!host.effects.contains("newBottle"))
    #expect(host.currentBottle == 2)
}

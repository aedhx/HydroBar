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
    #expect(Set(HydrationManager.syncedStorage.map(\.key)) == SyncedSettings.keys)
    #expect(HydrationManager.syncedStorage.count == SyncedSettings.keys.count)
}

//
//  HealthAnswersTests.swift
//  HydroBarTests
//
//  Règle App Store 5.1.3 (ii) : « Je suis un avis médical » et une pause
//  « malade » restent sur l'appareil. L'autre reçoit une raison vide et
//  « pas d'objectif plus haut », sans savoir pourquoi.
//

import Testing
import Foundation
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)
private let reasonKey = UsageReasonStore.reasonKey
private let offKey = UsageReasonStore.suggestionsOffKey

/// Un appareil : ses préférences, observées comme dans l'app, et son horloge.
private final class Device {
    let defaults: UserDefaults
    let sync: SettingsSyncStore
    let clock = Clock()
    final class Clock { var now = t0 }

    init(observing: Bool = true) {
        let name = "HydroBarTests.healthAnswers.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        sync = SettingsSyncStore(defaults: defaults, now: { [clock] in clock.now })
        if observing { sync.startObserving() }
    }

    var reasons: UsageReasonStore { UsageReasonStore(defaults: defaults, sync: sync) }
    var isMedical: Bool { UsageReasonGate.isMedical(defaults: defaults) }
    var suggestionsAreOff: Bool { UsageReasonGate.suggestionsAreOff(defaults: defaults) }

    func answer(_ reason: UsageReason?, after seconds: TimeInterval) {
        clock.now = t0.addingTimeInterval(seconds)
        reasons.setReason(reason)
    }

    /// Tout ce que cet appareil enverrait.
    var records: [SyncRecord] {
        sync.storedKeys.compactMap { key in
            sync.syncedValue(forKey: key).map { SyncMapper.settingRecord(key: key, json: $0.json, modifiedAt: $0.modifiedAt) }
        }
    }

    func receive(_ records: [SyncRecord]) {
        let outcome = SyncMerge.apply(records, to: IntakeLog(), settingKeys: SyncedSettings.keys,
                                      localSetting: { self.sync.syncedValue(forKey: $0) })
        for update in outcome.settings { sync.applyRemote(update) }
    }
}

/// Chacun reçoit ce que l'autre avait avant l'échange.
private func exchange(_ one: Device, _ other: Device) {
    let (mine, theirs) = (one.records, other.records)
    one.receive(theirs)
    other.receive(mine)
}

@MainActor @Suite struct HealthAnswersTests {
    // MARK: - Avis médical

    @Test func medicalStaysOnTheDevice() {
        let phone = Device()
        phone.answer(.medical, after: 0)
        #expect(phone.reasons.reason == .medical)
        #expect(phone.isMedical)
        #expect(phone.suggestionsAreOff)
        // Comme « Non précisé », plus un drapeau neutre.
        #expect(phone.sync.syncedValue(forKey: reasonKey)?.json == "\"\"")
        #expect(phone.sync.syncedValue(forKey: offKey)?.json == "true")
        #expect(Set(phone.sync.storedKeys) == [reasonKey, offKey])
        #expect(!SyncedSettings.keys.contains(DeviceOnlyKeys.usageReasonMedical))
    }

    @Test func theEndOfOnboardingKeepsItToo() {
        let phone = Device()
        #expect(phone.reasons.completeOnboarding(with: .medical, showStreak: true))
        #expect(phone.isMedical)
        #expect(phone.sync.syncedValue(forKey: reasonKey)?.json == "\"\"")
    }

    @Test(arguments: [UsageReason.forget, .habit, .active, .track])
    func theOtherReasonsStillTravel(reason: UsageReason) {
        let phone = Device()
        phone.answer(.medical, after: 0)
        phone.answer(reason, after: 60)
        #expect(!phone.isMedical)
        #expect(!phone.suggestionsAreOff)
        #expect(phone.sync.syncedValue(forKey: reasonKey)?.json == "\"\(reason.rawValue)\"")
        #expect(phone.sync.syncedValue(forKey: offKey)?.json == "false")
    }

    @Test func notSpecifiedClearsIt() {
        let phone = Device()
        phone.answer(.medical, after: 0)
        phone.answer(nil, after: 60)
        #expect(phone.reasons.reason == nil)
        #expect(!phone.suggestionsAreOff)
    }

    /// Une valeur restée sous la clé partagée (version antérieure, reçue d'un
    /// appareil pas à jour) ne repart pas non plus.
    @Test func aRawMedicalValueIsNeverSent() {
        let phone = Device()
        phone.defaults.set("medical", forKey: reasonKey)
        #expect(phone.isMedical)
        #expect(phone.sync.syncedValue(forKey: reasonKey)?.json == "\"\"")
    }

    // MARK: - L'autre appareil

    @Test func theOtherDeviceStopsSuggestingWithoutKnowingWhy() {
        let phone = Device(), mac = Device()
        mac.answer(.active, after: -60)
        phone.answer(.medical, after: 0)
        exchange(phone, mac)
        #expect(mac.reasons.reason == nil)
        #expect(!mac.isMedical)
        #expect(mac.suggestionsAreOff)
        // La question n'y revient pas.
        #expect(!UsageReasonCard.isNeeded(onboardingCompleted: true, reason: mac.reasons.reason, asked: mac.reasons.asked))
        // Et l'ancienne raison de l'autre n'efface rien ici.
        #expect(phone.isMedical)
    }

    /// Chaque moitié peut arriver seule : tant que le drapeau tient, la
    /// réponse médicale tient.
    @Test func aRemoteReasonAloneNeverErasesMedical() {
        let phone = Device()
        phone.answer(.medical, after: 0)
        phone.receive([SyncMapper.settingRecord(key: reasonKey, json: "\"habit\"", modifiedAt: t0.addingTimeInterval(600))])
        #expect(phone.reasons.reason == .medical)
        #expect(phone.suggestionsAreOff)
    }

    @Test func aNewerAnswerElsewhereWinsEverywhere() {
        let phone = Device(), mac = Device()
        phone.answer(.medical, after: 0)
        exchange(phone, mac)
        mac.answer(.habit, after: 600)
        exchange(phone, mac)
        for device in [phone, mac] {
            #expect(device.reasons.reason == .habit)
            #expect(!device.suggestionsAreOff)
        }
    }

    /// Hors ligne des deux côtés : la dernière réponse gagne en entier, même
    /// si l'une de ses deux valeurs n'a pas changé sur son appareil.
    @Test func theLatestOfflineAnswerWinsWhole() {
        let phone = Device(), mac = Device()
        mac.answer(.habit, after: -600)
        phone.answer(.medical, after: 0)
        mac.answer(.track, after: 600)
        exchange(phone, mac)
        for device in [phone, mac] {
            #expect(device.reasons.reason == .track)
            #expect(!device.suggestionsAreOff)
        }

        let late = Device(), early = Device()
        late.answer(nil, after: -600)
        early.answer(.habit, after: 0)
        late.answer(.medical, after: 600)
        exchange(late, early)
        #expect(late.isMedical)
        #expect(early.reasons.reason == nil)
        #expect(early.suggestionsAreOff)
    }

    /// Répondu pendant que les réglages ne sont pas observés (journal
    /// illisible) : la réponse a quand même son heure.
    @Test func anAnswerIsStampedWithoutTheObserver() {
        let phone = Device(observing: false)
        phone.answer(.medical, after: 0)
        phone.receive([SyncMapper.settingRecord(key: offKey, json: "false", modifiedAt: t0.addingTimeInterval(-60))])
        #expect(phone.isMedical)
    }

    // MARK: - Pauses

    @Test func aSickPauseLeavesAsRest() throws {
        let phone = Device()
        let sick = StreakPause(id: UUID(), startDay: "2026-12-01", endDay: "2026-12-03", reason: .sick)
        let trip = StreakPause(id: UUID(), startDay: "2026-12-10", endDay: "2026-12-12", reason: .travel)
        StreakPauseStore(defaults: phone.defaults).save([sick, trip])
        let json = try #require(phone.sync.syncedValue(forKey: StreakPauseStore.key)?.json)
        // Le même texte à chaque lecture : sinon il passerait pour un changement.
        #expect(phone.sync.syncedValue(forKey: StreakPauseStore.key)?.json == json)
        let mac = Device()
        mac.receive(phone.records)
        var rested = sick
        rested.reason = .rest
        #expect(StreakPauseStore(defaults: mac.defaults).load() == [rested, trip])
    }

    // MARK: - Valeurs d'avant

    @Test func oldValuesMoveOnceAndReplaceWhatICloudHas() {
        let phone = Device(observing: false)
        phone.defaults.set("medical", forKey: reasonKey)
        let sick = StreakPause(id: UUID(), startDay: "2026-12-01", endDay: "2026-12-03", reason: .sick)
        StreakPauseStore(defaults: phone.defaults).save([sick])
        let sent = t0.addingTimeInterval(-3_600)
        for key in [reasonKey, StreakPauseStore.key] {
            phone.sync.applyRemote(.init(key: key, json: SyncedSettings.json(forKey: key, in: phone.defaults)!, modifiedAt: sent))
        }
        phone.defaults.set("medical", forKey: reasonKey)
        StreakPauseStore(defaults: phone.defaults).save([sick])

        let moved = HealthAnswers.moveOffSync(in: phone.defaults, stamping: phone.sync)
        #expect(Set(moved) == [reasonKey, offKey, StreakPauseStore.key])
        #expect(phone.isMedical)
        #expect(phone.defaults.string(forKey: reasonKey) == "")
        #expect(StreakPauseStore(defaults: phone.defaults).load().map(\.reason) == [.rest])
        for key in moved { #expect((phone.sync.stamp(forKey: key) ?? .distantPast) > sent, "\(key)") }

        // Ce qu'iCloud garde encore perd contre la valeur neutre, qui repart.
        let outcome = SyncMerge.apply([SyncMapper.settingRecord(key: reasonKey, json: "\"medical\"", modifiedAt: sent)],
                                      to: IntakeLog(), settingKeys: SyncedSettings.keys,
                                      localSetting: { phone.sync.syncedValue(forKey: $0) })
        #expect(outcome.settings.isEmpty)
        #expect(outcome.staleRemote == [.setting(reasonKey)])

        let stamps = moved.map { phone.sync.stamp(forKey: $0) }
        #expect(HealthAnswers.moveOffSync(in: phone.defaults, stamping: phone.sync).isEmpty)
        #expect(moved.map { phone.sync.stamp(forKey: $0) } == stamps)
    }

    @Test func nothingMovesOnAPlainDevice() {
        let phone = Device(observing: false)
        phone.answer(.habit, after: 0)
        #expect(HealthAnswers.moveOffSync(in: phone.defaults, stamping: phone.sync).isEmpty)
        #expect(phone.reasons.reason == .habit)
    }

    /// Avant l'observation des réglages, et vers la file de la synchro.
    @Test(.enabled(if: SourceCatalog.isReadable)) func theLaunchMovesThemBeforeObserving() {
        let load = SourceCatalog.declaration("func loadLog()", in: "HydroBarShared/HydrationManager+Journal.swift")
        #expect(load.contains("moveHealthAnswersOffSync()"))
        let move = SourceCatalog.declaration("func moveHealthAnswersOffSync()", in: "HydroBarShared/HydrationManager+Journal.swift")
        #expect(move.contains("HealthAnswers.moveOffSync(") && move.contains("addPendingRecordNames("))
    }

    // MARK: - Textes

    @Test(.enabled(if: SourceCatalog.isReadable)) func theNeutralNoteAndTheHealthFooterAreTranslated() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        let form = SourceCatalog.source("HydroBariOS/AdaptiveGoalSettingsForm.swift")
        let health = SourceCatalog.source("HydroBariOS/HealthSettingsForm.swift")
        let keys = [("Goal suggestions are off.", form),
                    ("To turn them back on, choose an answer for “Why HydroBar” in Settings › Hydration.", form),
                    ("HydroBar never reads water logged by other apps. Nothing it reads from Health goes to iCloud: "
                        + "only the goal bonus you accept syncs, like your goal.", health)]
        for (key, source) in keys {
            #expect(source.contains(key), "\(key)")
            for language in SourceCatalog.languages {
                #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(key) [\(language)]")
            }
            #expect(SourceCatalog.hasFrenchSpacing(SourceCatalog.value(strings, key: key, language: "fr") ?? ""), "\(key)")
        }
        // Plus rien de la raison d'une pause, ni l'ancienne promesse absolue.
        for old in ["Reason", "Sick", "Travelling", "Rest",
                    "HydroBar never reads water logged by other apps, and nothing from Health goes to iCloud."] {
            #expect(strings[old] == nil, "\(old)")
        }
    }
}

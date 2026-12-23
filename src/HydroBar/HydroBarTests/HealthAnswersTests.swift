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
import CloudKit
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
        for update in outcome.restamped { sync.adoptStamp(update) }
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

    /// Une pause illisible : « malade » pourrait être à côté. Rien ne part.
    @Test func unreadablePausesAreNotSent() throws {
        let phone = Device()
        let sick = StreakPause(id: UUID(), startDay: "2026-12-01", endDay: "2026-12-03", reason: .sick)
        let good = String(data: try JSONEncoder().encode(sick), encoding: .utf8)!
        phone.defaults.set(Data("[\(good),{\"reason\":\"flu\"}]".utf8), forKey: StreakPauseStore.key)
        #expect(phone.sync.syncedValue(forKey: StreakPauseStore.key) == nil)
        #expect(!phone.sync.storedKeys.contains(StreakPauseStore.key))
        #expect(HealthAnswers.moveOffSync(phone.sync).isEmpty)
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

        let moved = HealthAnswers.moveOffSync(phone.sync)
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
        #expect(HealthAnswers.moveOffSync(phone.sync).isEmpty)
        #expect(moved.map { phone.sync.stamp(forKey: $0) } == stamps)
    }

    @Test func nothingMovesOnAPlainDevice() {
        let phone = Device(observing: false)
        phone.answer(.habit, after: 0)
        #expect(HealthAnswers.moveOffSync(phone.sync).isEmpty)
        #expect(phone.reasons.reason == .habit)
    }

    /// La nouvelle date suit celle de l'ancienne valeur : une réponse donnée
    /// depuis sur un autre appareil reste la plus récente.
    @Test func aMovedValueNeverBeatsANewerAnswer() {
        let phone = Device(), mac = Device()
        phone.sync.applyRemote(.init(key: reasonKey, json: "\"medical\"", modifiedAt: t0))
        phone.clock.now = t0.addingTimeInterval(3_600)
        mac.answer(.habit, after: 600)
        #expect(!HealthAnswers.moveOffSync(phone.sync).isEmpty)
        for key in UsageReasonStore.syncedKeys { #expect(phone.sync.stamp(forKey: key) == t0.addingTimeInterval(1), "\(key)") }
        exchange(phone, mac)
        for device in [phone, mac] {
            #expect(device.reasons.reason == .habit)
            #expect(!device.suggestionsAreOff)
        }
    }

    /// iCloud connaît déjà la fiche : le filet des fiches inconnues ne la
    /// rattraperait pas, la file si.
    @Test func aMovedAnswerIsResentThroughTheCoordinator() async throws {
        let h = SyncHarness()
        h.store.firstSyncDone = true
        h.host.defaults.set("medical", forKey: reasonKey)
        for key in UsageReasonStore.syncedKeys { h.store.setSystemFields(Data([1]), forRecordName: key) }
        let moved = HealthAnswers.moveOffSync(h.host.settingsSync)
        h.store.addPendingRecordNames(moved.map { SyncRecordRef.setting($0).recordName })
        h.coordinator.activate()
        await settleSync { h.driver.sendCount == 1 }
        let id = RecordCodec.recordID(for: .setting(reasonKey))
        #expect(h.driver.pending.contains(id))
        #expect(h.driver.pending.contains(RecordCodec.recordID(for: .setting(offKey))))
        let record = try #require(h.coordinator.makeRecord(for: id))
        guard case .setting(_, let json, _) = RecordCodec.decode(record).map({ SyncMapper.decode($0) }) else {
            Issue.record("fiche illisible")
            return
        }
        #expect(json == "\"\"")
    }

    // MARK: - Dates

    /// Horloge de l'iPhone en avance de 10 s, et une valeur égale des deux
    /// côtés : sans la date de l'autre, la réponse suivante perdrait.
    @Test func anEqualValueStillTeachesItsDate() {
        let mac = Device(), phone = Device()
        mac.answer(.active, after: 101)
        exchange(mac, phone)
        phone.answer(.active, after: 1_010)
        exchange(mac, phone)
        mac.answer(.medical, after: 1_005)
        exchange(mac, phone)
        #expect(mac.isMedical)
        #expect(mac.suggestionsAreOff && phone.suggestionsAreOff)

        // L'inverse : une réponse qui lève le drapeau n'est pas refusée.
        phone.answer(.medical, after: 2_010)
        exchange(mac, phone)
        mac.answer(.habit, after: 2_005)
        exchange(mac, phone)
        for device in [mac, phone] {
            #expect(device.reasons.reason == .habit)
            #expect(!device.suggestionsAreOff)
        }
    }

    /// Reprendre une date ne renvoie rien, ne relit rien, et ne se répète pas.
    @Test func adoptingADateIsSilent() async {
        let h = SyncHarness()
        h.store.firstSyncDone = true
        h.host.settingsSync.applyRemote(.init(key: "targetMl", json: "2400", modifiedAt: t0))
        h.host.settingsSync.startObserving()
        await h.coordinator.start()
        h.driver.enqueueSaves([])
        let waiting = h.driver.pending, newer = t0.addingTimeInterval(60)
        for _ in 0..<2 { h.deliver([SyncMapper.settingRecord(key: "targetMl", json: "2400", modifiedAt: newer)]) }
        #expect(h.host.settingsSync.stamp(forKey: "targetMl") == newer)
        #expect(h.host.applied == 0)
        #expect(h.host.settingsReloads == 0)
        #expect(h.driver.pending == waiting)
        // Une date plus ancienne ne fait pas reculer la nôtre.
        h.deliver([SyncMapper.settingRecord(key: "targetMl", json: "2400", modifiedAt: t0)])
        #expect(h.host.settingsSync.stamp(forKey: "targetMl") == newer)
    }

    /// Envoi refusé, le serveur a la même valeur, datée d'avant : la nôtre
    /// repart, une fois. Sinon l'autre appareil n'apprendrait jamais sa date.
    @Test func aNewerDateIsNotLostInAConflict() async throws {
        let h = SyncHarness()
        h.store.firstSyncDone = true
        await h.coordinator.start()
        let newer = t0.addingTimeInterval(1_010)
        h.host.settingsSync.applyRemote(.init(key: offKey, json: "false", modifiedAt: newer))
        let server = syncCKRecord(SyncMapper.settingRecord(key: offKey, json: "false", modifiedAt: t0))
        h.coordinator.sent(saved: [], failed: [FailedRecordSave(recordID: server.recordID, code: .serverRecordChanged, serverRecord: server)])
        #expect(h.driver.pending.contains(server.recordID))
        // Même date des deux côtés : plus rien à dire.
        h.driver.stop()
        h.driver.start(stateData: nil)
        h.deliver([SyncMapper.settingRecord(key: offKey, json: "false", modifiedAt: newer)])
        #expect(!h.driver.pending.contains(server.recordID))
    }

    /// Une date reprise vaut aussi pour la suite du même lot.
    @Test func anAdoptedDateCountsWithinTheBatch() {
        let key = "targetMl"
        let lot = [("2400", 60.0), ("2500", 30.0)].map {
            SyncMapper.settingRecord(key: key, json: $0.0, modifiedAt: t0.addingTimeInterval($0.1))
        }
        let outcome = SyncMerge.apply(lot, to: IntakeLog(), settingKeys: SyncedSettings.keys, localSetting: { _ in ("2400", t0) })
        #expect(outcome.settings.isEmpty)
        #expect(outcome.restamped == [.init(key: key, json: "2400", modifiedAt: t0.addingTimeInterval(60))])
        // L'ordre inverse finit pareil, sur la même valeur.
        let reversed = SyncMerge.apply(lot.reversed(), to: IntakeLog(), settingKeys: SyncedSettings.keys, localSetting: { _ in ("2400", t0) })
        #expect(reversed.settings == [.init(key: key, json: "2400", modifiedAt: t0.addingTimeInterval(60))])
        #expect(reversed.restamped.isEmpty)
    }

    /// Une réponse, une date : une seconde d'écart ne la coupe pas en deux.
    @Test(arguments: [(UsageReason.habit, UsageReason.medical), (.medical, .habit)])
    func oneSecondApartNeverMixesTwoAnswers(first: UsageReason, last: UsageReason) {
        let phone = Device(), mac = Device()
        phone.answer(.track, after: -600)
        phone.answer(first, after: 0)
        mac.answer(last, after: 1)
        #expect(phone.sync.stamp(forKey: reasonKey) == phone.sync.stamp(forKey: offKey))
        #expect(phone.sync.stamp(forKey: reasonKey) == t0)
        exchange(phone, mac)
        #expect(phone.suggestionsAreOff == (last == .medical))
        #expect(mac.suggestionsAreOff == (last == .medical))
        #expect(phone.sync.syncedValue(forKey: reasonKey)?.json == mac.sync.syncedValue(forKey: reasonKey)?.json)
        #expect(mac.reasons.reason == last)
        #expect(phone.reasons.reason == (last == .medical ? nil : last))
    }

    // MARK: - Repère local

    /// Les deux appareils avaient reçu « medical » d'une version antérieure :
    /// chacun a son repère. Une autre réponse, reçue, l'efface ; l'avis médical
    /// choisi ensuite sur l'iPhone reste un secret pour le Mac.
    @Test func anAnswerElsewhereForgetsTheLocalMarker() {
        let phone = Device(), mac = Device()
        for device in [phone, mac] {
            device.sync.applyRemote(.init(key: reasonKey, json: "\"medical\"", modifiedAt: t0))
            #expect(!HealthAnswers.moveOffSync(device.sync).isEmpty)
            #expect(device.isMedical)
        }
        phone.answer(.habit, after: 60)
        exchange(phone, mac)
        #expect(mac.reasons.reason == .habit)
        phone.answer(.medical, after: 120)
        exchange(phone, mac)
        #expect(phone.isMedical)
        #expect(!mac.isMedical)
        #expect(mac.reasons.reason == nil)
        #expect(phone.suggestionsAreOff && mac.suggestionsAreOff)
    }

    /// Une raison seule, une valeur égale, un « faux » plus ancien : rien de
    /// tout cela n'est une nouvelle réponse.
    @Test(arguments: [(reasonKey, "\"habit\"", 60.0), (offKey, "true", 60), (offKey, "false", -60)])
    func theLocalMarkerSurvivesTheRest(key: String, json: String, seconds: Double) {
        let phone = Device()
        phone.answer(.medical, after: 0)
        phone.receive([SyncMapper.settingRecord(key: key, json: json, modifiedAt: t0.addingTimeInterval(seconds))])
        #expect(phone.defaults.bool(forKey: DeviceOnlyKeys.usageReasonMedical))
        #expect(phone.isMedical)
    }

    // MARK: - Drapeau seul

    /// Drapeau levé par l'autre appareil et raison restée ici : elle se lit
    /// « Non précisé », donc chaque réponse, la même comprise, est un choix.
    @Test func theFlagAloneReadsAsNotSpecified() {
        let mac = Device()
        mac.receive([SyncMapper.settingRecord(key: reasonKey, json: "\"habit\"", modifiedAt: t0),
                     SyncMapper.settingRecord(key: offKey, json: "true", modifiedAt: t0)])
        #expect(mac.reasons.reason == nil)
        #expect(mac.reasons.asked)
        #expect(!mac.isMedical)
        mac.answer(.habit, after: 60)
        #expect(mac.reasons.reason == .habit)
        #expect(!mac.suggestionsAreOff)
    }

    @Test func theWeightSuggestionFollowsTheAnswerThenTheFlag() {
        let mac = Device()
        #expect(UsageReasonGate.offersWeightSuggestion(for: nil, defaults: mac.defaults))
        #expect(!UsageReasonGate.offersWeightSuggestion(for: .medical, defaults: mac.defaults))
        mac.receive([SyncMapper.settingRecord(key: offKey, json: "true", modifiedAt: t0)])
        #expect(!UsageReasonGate.offersWeightSuggestion(for: nil, defaults: mac.defaults))
        // Répondre pendant cet accueil, c'est répondre de nouveau.
        #expect(UsageReasonGate.offersWeightSuggestion(for: .habit, defaults: mac.defaults))
    }

    // MARK: - Textes

    @Test(.enabled(if: SourceCatalog.isReadable)) func theNeutralNoteAndTheHealthFooterAreTranslated() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        let form = SourceCatalog.source("HydroBariOS/AdaptiveGoalSettingsForm.swift")
        let health = SourceCatalog.source("HydroBariOS/HealthSettingsForm.swift")
        let picker = SourceCatalog.source("HydroBarUI/UsageReasonText.swift")
        let keys = [("Suggestions for a higher goal are off. Choosing another answer turns them back on.", picker),
                    ("Goal suggestions are off.", form),
                    ("To turn them back on, choose another answer for “Why HydroBar” in Settings › Hydration.", form),
                    ("HydroBar never reads water logged by other apps. Nothing it reads from Health goes to iCloud: "
                        + "only the goal bonus you accept syncs, like your goal.", health)]
        for (key, source) in keys {
            #expect(source.contains(key), "\(key)")
            for language in SourceCatalog.languages {
                #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(key) [\(language)]")
            }
            #expect(SourceCatalog.hasFrenchSpacing(SourceCatalog.value(strings, key: key, language: "fr") ?? ""), "\(key)")
        }
        for file in ["HydroBariOS/HydrationSettingsForm.swift", "HydroBar/HydrationSettingsPage.swift"] {
            #expect(SourceCatalog.source(file).contains("UsageReasonText.suggestionsOffNote"), "\(file)")
        }
        // Plus rien de la raison d'une pause, ni l'ancienne promesse absolue.
        for old in ["Reason", "Sick", "Travelling", "Rest",
                    "HydroBar never reads water logged by other apps, and nothing from Health goes to iCloud."] {
            #expect(strings[old] == nil, "\(old)")
        }
    }
}

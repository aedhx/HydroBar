//
//  StreakSyncTests.swift
//  HydroBarTests
//
//  La série calme synchronisée en entier (spec Accueil « Et aussi » § 7 b) :
//  les pauses (le plus récent gagne) et les jalons fêtés (union).
//

import Testing
import Foundation
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)
private let celebrated = MilestoneTracker.celebratedKey

private func freshDefaults() -> UserDefaults {
    let name = "HydroBarTests.streakSync.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

/// Un lot d'une seule fiche de réglage, contre une valeur locale.
private func merge(_ key: String, local: String, at localDate: Date,
                   remote: String, at remoteDate: Date) -> SyncMerge.Outcome {
    SyncMerge.apply([SyncMapper.settingRecord(key: key, json: remote, modifiedAt: remoteDate)],
                    to: IntakeLog(), settingKeys: SyncedSettings.keys,
                    localSetting: { $0 == key ? (local, localDate) : nil })
}

/// Le JSON que l'appareil enverrait pour ces pauses.
private func pausesJSON(_ pauses: [StreakPause]) -> String {
    let defaults = freshDefaults()
    StreakPauseStore(defaults: defaults).save(pauses)
    return SyncedSettings.json(forKey: StreakPauseStore.key, in: defaults) ?? ""
}

@Suite struct StreakSyncTests {
    @Test func pausesAndCelebratedMilestonesJoinTheRegistry() {
        #expect(SyncedSettings.registry[StreakPauseStore.key] == .data)
        #expect(SyncedSettings.registry[celebrated] == .stringArray)
        #expect(SyncedSettings.registry[MilestoneTracker.seededKey] == nil)
        #expect(SyncedSettings.directKeys.isSuperset(of: [StreakPauseStore.key, celebrated]))
        #expect(SyncedSettings.unionKeys == [celebrated])
    }

    @Test func storedValuesRoundTripThroughJSON() throws {
        let source = freshDefaults()
        let pause = StreakPause(id: UUID(), startDay: "2026-12-01", endDay: "2026-12-03", reason: .travel)
        StreakPauseStore(defaults: source).save([pause])
        source.set(["days7", "firstRing"], forKey: celebrated)
        let target = freshDefaults()
        for key in [StreakPauseStore.key, celebrated] {
            let json = try #require(SyncedSettings.json(forKey: key, in: source))
            #expect(SyncedSettings.isValid(json: json, forKey: key))
            #expect(SyncedSettings.write(json: json, forKey: key, to: target))
        }
        #expect(StreakPauseStore(defaults: target).load() == [pause])
        #expect(target.stringArray(forKey: celebrated) == ["days7", "firstRing"])
        #expect(!SyncedSettings.isValid(json: "\"days7\"", forKey: celebrated))
    }

    @Test func disjointCelebrationsAreUnitedAndSentBack() {
        let outcome = merge(celebrated, local: "[\"firstRing\"]", at: t0, remote: "[\"days7\"]", at: t0.addingTimeInterval(5))
        #expect(outcome.settings == [SyncMerge.SettingUpdate(key: celebrated, json: "[\"days7\",\"firstRing\"]",
                                                              modifiedAt: t0.addingTimeInterval(5))])
        #expect(outcome.staleRemote == [.setting(celebrated)])
    }

    @Test func anOlderRemoteStillAddsItsCelebrations() {
        let outcome = merge(celebrated, local: "[\"days7\"]", at: t0,
                            remote: "[\"days7\",\"firstRing\"]", at: t0.addingTimeInterval(-60))
        #expect(outcome.settings == [SyncMerge.SettingUpdate(key: celebrated, json: "[\"days7\",\"firstRing\"]",
                                                              modifiedAt: t0)])
        #expect(outcome.staleRemote.isEmpty)
    }

    @Test func aNewerRemoteNeverRemovesACelebration() {
        let outcome = merge(celebrated, local: "[\"days7\",\"firstRing\"]", at: t0,
                            remote: "[\"days7\"]", at: t0.addingTimeInterval(60))
        #expect(outcome.settings.isEmpty)
        #expect(outcome.staleRemote == [.setting(celebrated)])
    }

    @Test func twoDevicesEndWithTheSameCelebrations() {
        let mac = "[\"days30\"]"
        let phone = "[\"days7\",\"firstRing\"]"
        let onMac = merge(celebrated, local: mac, at: t0, remote: phone, at: t0.addingTimeInterval(1)).settings.first?.json
        let onPhone = merge(celebrated, local: phone, at: t0.addingTimeInterval(1), remote: mac, at: t0).settings.first?.json
        #expect(onMac == "[\"days30\",\"days7\",\"firstRing\"]")
        #expect(onMac == onPhone)
    }

    /// « Reprendre » raccourcit une pause : la version la plus récente gagne,
    /// une union rallongerait la pause.
    @Test func pausesFollowTheLatestWriter() {
        let id = UUID()
        let declared = pausesJSON([StreakPause(id: id, startDay: "2026-12-01", endDay: "2026-12-10", reason: .travel)])
        let resumed = pausesJSON([StreakPause(id: id, startDay: "2026-12-01", endDay: "2026-12-04", reason: .travel)])
        #expect(!SyncedSettings.unionKeys.contains(StreakPauseStore.key))
        let newer = merge(StreakPauseStore.key, local: declared, at: t0, remote: resumed, at: t0.addingTimeInterval(60))
        #expect(newer.settings.map(\.json) == [resumed])
        #expect(newer.staleRemote.isEmpty)
        let older = merge(StreakPauseStore.key, local: resumed, at: t0, remote: declared, at: t0.addingTimeInterval(-60))
        #expect(older.settings.isEmpty)
        #expect(older.staleRemote == [.setting(StreakPauseStore.key)])
    }

    /// Un jalon fêté sur l'autre appareil ne se rejoue pas ici.
    @Test func aReceivedCelebrationClearsThePendingMilestone() {
        let defaults = freshDefaults()
        let tracker = MilestoneTracker(defaults: defaults)
        tracker.update(reached: [], hasData: true)
        tracker.update(reached: [.firstRing, .days7], hasData: true)
        #expect(tracker.pending == .firstRing)
        #expect(SyncedSettings.write(json: "[\"days7\",\"firstRing\"]", forKey: celebrated, to: defaults))
        tracker.update(reached: [.firstRing, .days7], hasData: true)
        #expect(tracker.pending == nil)
    }
}

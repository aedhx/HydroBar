//
//  LegacyAggregateTests.swift
//  HydroBarTests
//
//  L'historique v1 (un total par jour) ne se compte jamais deux fois.
//

import Combine
import Foundation
import Testing
@testable import HydroBar

@Suite struct LegacyAggregateTests {
    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func at(_ day: Int, _ hour: Int = 0) -> Date {
        utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
    }

    private func total(_ day: Int, _ ml: Double, hour: Int = 12, id: UUID = UUID()) -> IntakeEvent {
        IntakeEvent(id: id, date: at(day, hour), amountMl: ml, isAggregate: true)
    }

    private func migrated(_ entries: [(Int, Double)]) -> IntakeLog {
        IntakeLog.migrating(history: entries.map { HistoryEntry(date: at($0.0), amountMl: $0.1, targetMl: 2000) },
                            pendingDay: nil, pendingMl: 0, defaultGoal: 2000, calendar: utc)
    }

    @Test func theSameHistoryMigratedTwiceGivesTheSameLog() {
        let first = migrated([(13, 1800), (14, 2200)])
        var second = migrated([(13, 1800), (14, 2200)])
        #expect(first.events.map(\.id) == second.events.map(\.id))
        #expect(second.merge(first) == 0)
        #expect(second == first)
    }

    @Test func twoEntriesForOneDayKeepTheLarger() {
        let log = migrated([(13, 900), (13, 1800)])
        #expect(log.events.map(\.amountMl) == [1800])
    }

    /// Les journaux déjà migrés portent des UUID aléatoires.
    @Test func twoOldMigrationsCollapseToTheLargerTotal() {
        var log = IntakeLog(events: [total(13, 1800)])
        #expect(log.merge(IntakeLog(events: [total(13, 1750), total(14, 2000)])) == 1)
        #expect(log.events.map(\.amountMl) == [1800, 2000])
    }

    @Test func realIntakesOfThatDayStay() {
        let glass = IntakeEvent(date: at(13, 9), amountMl: 250)
        var log = IntakeLog(events: [glass, total(13, 1800)])
        log.merge(IntakeLog(events: [total(13, 1800)]))
        #expect(log.events.count == 2)
        #expect(log.events.contains(glass))
    }

    /// Midi à Paris et midi à New York : six heures d'écart, le même jour v1.
    @Test func twoTimeZonesAreTheSameDayButTwoDaysAreNot() {
        var log = IntakeLog(events: [total(13, 1800, hour: 10), total(13, 1700, hour: 16), total(14, 2000, hour: 10)])
        #expect(log.collapseLegacyAggregates().map(\.amountMl) == [1700])
        #expect(log.collapseLegacyAggregates().isEmpty)
    }

    @Test func bothSidesConvergeWhateverTheOrder() {
        let mine = total(13, 1800)
        let theirs = total(13, 1800)
        var a = IntakeLog(events: [mine])
        var b = IntakeLog(events: [theirs])
        let (a0, b0) = (a, b)
        a.merge(b0)
        b.merge(a0)
        #expect(a == b)
        #expect(a.events.count == 1)
        #expect(a.merge(b) == 0)
        #expect(a == b)
    }

    /// Restauré puis perdant : la pierre tombale ne doit pas être plus ancienne.
    @Test func aRestoredLoserStaysDeletedAfterAMerge() {
        let loser = IntakeEvent(date: at(13, 12), amountMl: 100, isAggregate: true, restoredAt: at(20))
        var log = IntakeLog(events: [loser, total(13, 1800)])
        log.collapseLegacyAggregates()
        log.mergeIntake(id: loser.id, incoming: loser, deletedAt: nil)
        #expect(log.events.map(\.amountMl) == [1800])
    }

    @Test func aReceivedDuplicateIsSentBackAsDeleted() throws {
        let mine = total(13, 1800)
        let theirs = total(13, 1500)
        let record = try #require(SyncMapper.record(for: .intake(theirs.id), in: IntakeLog(events: [theirs]), setting: { _ in nil }))
        let outcome = SyncMerge.apply([record], to: IntakeLog(events: [mine]), settingKeys: [], localSetting: { _ in nil })
        #expect(outcome.log.events == [mine])
        #expect(outcome.addedEvents.isEmpty)
        #expect(outcome.staleRemote == [.intake(theirs.id)])
    }

    @Test func anAlreadyDoubledJournalIsRepairedOnceAndAnnounced() {
        let store = HydrationStore(log: IntakeLog(events: [total(13, 1800), total(13, 1500)]), calendar: utc, now: { self.at(20) })
        var changes: [HydrationStore.Change] = []
        let watching = store.changes.sink { changes.append($0) }
        #expect(store.collapseLegacyDuplicates(keepingCopy: { false }) == 0)
        #expect(store.log.events.count == 2)
        #expect(store.collapseLegacyDuplicates(keepingCopy: { true }) == 1)
        #expect(store.collapseLegacyDuplicates(keepingCopy: { true }) == 0)
        #expect(changes.count == 1)
        #expect(!store.canUndo)
        watching.cancel()
    }

    // MARK: - Même historique, deux migrations

    /// Journal perdu deux fois avant la première synchro : l'historique v1 est
    /// repris à chaque fois. Le total en cours, plus à jour que l'archive,
    /// n'est là que la première.
    @Test func theSameHistoryMigratedAfterTwoLossesCountsOnce() {
        let history = [(13, 1800.0), (14, 2200.0), (15, 500.0)].map { HistoryEntry(date: at($0.0), amountMl: $0.1, targetMl: 2000) }
        let first = IntakeLog.migrating(history: history, pendingDay: at(15, 8), pendingMl: 750, defaultGoal: 2000, calendar: utc)
        let second = IntakeLog.migrating(history: history, pendingDay: at(20, 8), pendingMl: 0, defaultGoal: 2000, calendar: utc)
        let third = IntakeLog.migrating(history: history, pendingDay: at(20, 8), pendingMl: 0, defaultGoal: 2000, calendar: utc)
        for order in [[first, second, third], [third, second, first], [second, first, third]] {
            var log = order[0]
            log.merge(order[1])
            log.merge(order[2])
            #expect(log.events.map(\.amountMl) == [1800, 2200, 750])
            #expect(log.events.map { IntakeLog.dayKey(for: $0.date, calendar: utc) } == ["2026-09-13", "2026-09-14", "2026-09-15"])
        }
    }

    /// La v1 datait chaque journée de minuit là où elle a été notée. Relue plus
    /// à l'ouest, elle reculait d'un jour : la fusion aurait alors comparé
    /// chaque journée à sa voisine et perdu la plus petite.
    @Test(arguments: ["Europe/Paris", "Europe/London", "America/New_York", "Asia/Tokyo", "Pacific/Auckland", "Pacific/Honolulu"])
    func anHistoryReadInAnotherTimeZoneKeepsItsDays(zone: String) {
        var paris = utc
        paris.timeZone = TimeZone(identifier: "Europe/Paris")!
        var elsewhere = utc
        elsewhere.timeZone = TimeZone(identifier: zone)!
        let amounts = [13: 1800.0, 14: 600, 15: 2200, 16: 900]
        let history = amounts.keys.sorted().map { day in
            HistoryEntry(date: paris.date(from: DateComponents(year: 2026, month: 9, day: day))!, amountMl: amounts[day]!, targetMl: 2000)
        }
        var home = IntakeLog.migrating(history: history, pendingDay: nil, pendingMl: 0, defaultGoal: 2000, calendar: paris)
        let away = IntakeLog.migrating(history: history, pendingDay: nil, pendingMl: 0, defaultGoal: 2000, calendar: elsewhere)
        #expect(away.events.map(\.id) == home.events.map(\.id))
        #expect(away.events.map { IntakeLog.dayKey(for: $0.date, calendar: elsewhere) }
            == ["2026-09-13", "2026-09-14", "2026-09-15", "2026-09-16"])
        #expect(Set(away.dailyGoals.keys) == Set(home.dailyGoals.keys))
        #expect(home.merge(away) == 0)
        #expect(home.events.map(\.amountMl) == [1800, 600, 2200, 900])
    }

    /// Minuit au lieu d'origine, relu à Paris, été comme hiver.
    @Test(arguments: ["Pacific/Honolulu", "America/Los_Angeles", "Asia/Kolkata", "Asia/Tokyo", "Pacific/Auckland"], [1, 7])
    func anHistoryFromAfarKeepsItsDays(zone: String, month: Int) {
        var origin = utc
        origin.timeZone = TimeZone(identifier: zone)!
        var paris = utc
        paris.timeZone = TimeZone(identifier: "Europe/Paris")!
        let midnight = origin.date(from: DateComponents(year: 2026, month: month, day: 13))!
        let log = IntakeLog.migrating(history: [HistoryEntry(date: midnight, amountMl: 1800, targetMl: 2000)],
                                      pendingDay: nil, pendingMl: 0, defaultGoal: 2000, calendar: paris)
        #expect(log.dailyGoals.keys.map { $0 } == ["2026-0\(month)-13"])
        #expect(log.events.map { IntakeLog.dayKey(for: $0.date, calendar: paris) } == ["2026-0\(month)-13"])
    }

    /// Le 13 à Los Angeles et le 14 à Tokyo sont à huit heures l'un de l'autre :
    /// l'identifiant dit le jour, les deux restent. Le même jour à seize
    /// heures d'écart n'en garde qu'un.
    @Test func theIdentifierTellsTheDayWhenTheHoursCannot() {
        func total(_ key: String, _ ml: Double, _ date: Date) -> IntakeEvent {
            IntakeEvent(id: IntakeLog.legacyAggregateID(dayKey: key, amountMl: ml), date: date, amountMl: ml, isAggregate: true)
        }
        let losAngeles = total("2026-09-13", 1000, at(13, 19))
        let tokyo = total("2026-09-14", 1500, at(14, 3))
        var log = IntakeLog(events: [losAngeles, tokyo])
        #expect(log.collapseLegacyAggregates().isEmpty)
        #expect(log.events == [losAngeles, tokyo])

        var sameDay = IntakeLog(events: [total("2026-09-13", 900, at(13, 3)), losAngeles, tokyo])
        #expect(sameDay.collapseLegacyAggregates().map(\.amountMl) == [900])
    }

    @Test func aTotalDeletedByHandDoesNotComeBackWithTheOldHistory() {
        var log = migrated([(13, 1800), (14, 2200)])
        log.remove(id: log.events[0].id, at: at(20))
        #expect(log.merge(migrated([(13, 1800), (14, 2200)])) == 0)
        #expect(log.events.map(\.amountMl) == [2200])
    }

    // MARK: - Synchro et Santé

    /// Trois appareils, dont un qui avait restauré un total perdant : fiche par
    /// fiche et dans tous les ordres, le même journal, puis plus rien à dire.
    @Test func threeMigrationsConvergeRecordByRecord() {
        let glass = IntakeEvent(date: at(13, 9), amountMl: 250)
        let restored = IntakeEvent(date: at(13, 10), amountMl: 1500, isAggregate: true, restoredAt: at(20))
        let records = [glass, total(13, 1800), total(13, 1800, hour: 16), restored].map { SyncMapper.record(for: $0) }
        func merge(_ records: [SyncRecord], into log: IntakeLog) -> SyncMerge.Outcome {
            SyncMerge.apply(records, to: log, settingKeys: [], localSetting: { _ in nil })
        }
        func all(of log: IntakeLog) -> [SyncRecord] {
            SyncMapper.allRefs(in: log, settingKeys: []).compactMap { SyncMapper.record(for: $0, in: log, setting: { _ in nil }) }
        }
        let expected = merge(records, into: IntakeLog()).log
        #expect(expected.events.map(\.amountMl) == [250, 1800])
        #expect(expected.deletedIDs.count == 2)
        for shift in records.indices {
            let order = Array(records[shift...] + records[..<shift])
            for log in [order, order.reversed()].map({ $0.reduce(IntakeLog()) { merge([$1], into: $0).log } }) {
                #expect(log == expected)
                let again = merge(records + all(of: log), into: log)
                #expect(!again.logChanged)
                #expect(again.addedEvents.isEmpty)
                #expect(merge(all(of: expected), into: log).staleRemote.isEmpty)
            }
        }
    }

    /// Un total v1 n'est jamais écrit dans Santé : le retirer n'y efface rien,
    /// et les vraies prises du jour y restent.
    @Test func removingADoubledTotalLeavesHealthAlone() {
        let glass = IntakeEvent(date: at(13, 9), amountMl: 250)
        var log = IntakeLog(events: [glass, total(13, 1800), total(13, 1500)])
        let before = HealthReconciler.wanted(from: log, since: at(1))
        #expect(before.map(\.id) == [glass.id])
        #expect(log.collapseLegacyAggregates().count == 1)
        let diff = HealthReconciler.diff(wanted: HealthReconciler.wanted(from: log, since: at(1)),
                                         written: [glass.id.uuidString: 1], deleted: Set(log.deletedIDs.keys))
        #expect(diff == HealthReconciler.Diff(toWrite: [], toDelete: [], unchanged: 1))
    }

    // MARK: - Journal qui ne s'écrit pas, copie

    @Test(arguments: [true, false])
    func aJournalThatCannotBeWrittenIsNotRepaired(unavailable: Bool) throws {
        let store = HydrationStore(log: IntakeLog(events: [total(13, 1800), total(13, 1500)]), calendar: utc, now: { self.at(20) })
        if unavailable {
            store.markUnavailable()
        } else {
            let json = try #require(String(data: IntakeLogStore.encoder.encode(store.log), encoding: .utf8))
            let newer = Data(json.replacingOccurrences(of: "\"version\":3", with: "\"version\":4").utf8)
            store.replaceLog(try IntakeLogStore.decoder.decode(IntakeLog.self, from: newer), persist: false)
            #expect(store.isReadOnly)
        }
        let before = store.log
        #expect(store.collapseLegacyDuplicates(keepingCopy: {
            Issue.record("Rien à copier : le journal ne s'écrit pas")
            return true
        }) == 0)
        #expect(store.log == before)
    }

    /// Un import ou une réception peut retirer un total d'ici : le journal
    /// d'avant est gardé, comme pour une réparation.
    @Test(arguments: [true, false])
    func aMergeThatReplacesATotalKeepsACopyFirst(byImport: Bool) throws {
        let file = IntakeLogStore(directory: FileManager.default.temporaryDirectory
            .appendingPathComponent("HydroBarTests.legacy.\(UUID().uuidString)", isDirectory: true))
        let copy = file.directory.appendingPathComponent("intakeLog.before-dedup.json")
        let mine = IntakeLog(events: [total(13, 1500)])
        try file.save(mine)
        let store = HydrationStore(log: mine, persistence: file, calendar: utc, now: { self.at(20) })

        // Rien de retiré : pas de copie.
        store.importBackup(IntakeLog(events: [total(12, 900)]))
        #expect(!FileManager.default.fileExists(atPath: copy.path))
        let before = try Data(contentsOf: file.fileURL)

        let other = IntakeLog(events: [total(13, 1800)])
        if byImport {
            store.importBackup(other)
        } else {
            var merged = store.log
            merged.merge(other)
            store.applyRemote(merged)
        }
        #expect(store.log.events.map(\.amountMl) == [900, 1800])
        #expect(try Data(contentsOf: copy) == before)
    }
}

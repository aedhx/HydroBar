//
//  LegacyAggregateTests.swift
//  HydroBarTests
//
//  Historique v1 (un total par jour) : une copie du même total ne se compte
//  pas deux fois, et deux journées différentes ne se remplacent jamais.
//

import Combine
import Foundation
import Testing
@testable import HydroBar

private func gregorian(_ zone: String) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: zone)!
    return calendar
}

private let utc = gregorian("UTC")
private let paris = gregorian("Europe/Paris")
private let london = gregorian("Europe/London")
private let newYork = gregorian("America/New_York")

private func at(_ day: Int, _ hour: Int = 0, in calendar: Calendar = utc) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
}

/// Un total migré avant les identifiants déterministes : UUID aléatoire.
private func total(_ day: Int, _ ml: Double, hour: Int = 12, id: UUID = UUID()) -> IntakeEvent {
    IntakeEvent(id: id, date: at(day, hour), amountMl: ml, isAggregate: true)
}

/// Un total migré par cette version.
private func stamped(_ day: Int, _ ml: Double, hour: Int = 12) -> IntakeEvent {
    total(day, ml, hour: hour, id: IntakeLog.legacyAggregateID(dayKey: String(format: "2026-09-%02d", day), amountMl: ml))
}

private func history(_ entries: [(Int, Double)], in calendar: Calendar = utc) -> [HistoryEntry] {
    entries.map { HistoryEntry(date: at($0.0, in: calendar), amountMl: $0.1, targetMl: 2000) }
}

private func migrated(_ entries: [(Int, Double)]) -> IntakeLog {
    migrated(history(entries), calendar: utc)
}

private func migrated(_ entries: [HistoryEntry], calendar: Calendar) -> IntakeLog {
    IntakeLog.migrating(history: entries, pendingDay: nil, pendingMl: 0, defaultGoal: 2000, calendar: calendar)
}

/// La migration de la v2.0.2 : le jour lu dans le fuseau courant, midi, un
/// UUID aléatoire.
private func migratedByV2(_ entries: [HistoryEntry], calendar: Calendar) -> IntakeLog {
    IntakeLog(events: entries.map {
        IntakeEvent(date: calendar.startOfDay(for: $0.date).addingTimeInterval(12 * 3600), amountMl: $0.amountMl, isAggregate: true)
    })
}

private func amounts(_ log: IntakeLog) -> [Double] { log.events.map(\.amountMl).sorted() }

/// Le même contenu : deux prises de même date n'ont pas d'ordre entre elles.
private func sameContent(_ lhs: IntakeLog, _ rhs: IntakeLog) -> Bool {
    Set(lhs.events) == Set(rhs.events) && lhs.deletedIDs == rhs.deletedIDs && lhs.dailyGoals == rhs.dailyGoals
}

private func receive(_ records: [SyncRecord], in log: IntakeLog, copy: Bool = true) -> SyncMerge.Outcome {
    SyncMerge.apply(records, to: log, settingKeys: [], localSetting: { _ in nil }, keepingCopy: { copy })
}

private func records(of log: IntakeLog) -> [SyncRecord] {
    SyncMapper.allRefs(in: log, settingKeys: []).compactMap { SyncMapper.record(for: $0, in: log, setting: { _ in nil }) }
}

private func permutations<T>(_ items: [T]) -> [[T]] {
    guard items.count > 1 else { return [items] }
    return items.indices.flatMap { index -> [[T]] in
        var rest = items
        let head = rest.remove(at: index)
        return permutations(rest).map { [head] + $0 }
    }
}

// MARK: - La règle

@Suite struct LegacyAggregateTests {
    /// Les journaux déjà migrés portent des UUID aléatoires.
    @Test func twoOldMigrationsOfTheSameHistoryCountOnce() {
        var log = IntakeLog(events: [total(13, 1800), total(14, 1500)])
        #expect(log.merge(IntakeLog(events: [total(13, 1800), total(14, 1500), total(15, 900)]), keepingCopy: { true }) == 1)
        #expect(amounts(log) == [900, 1500, 1800])
    }

    @Test func twoDifferentTotalsBothStay() {
        var log = IntakeLog(events: [total(13, 1800), total(13, 1750), stamped(13, 1700)])
        #expect(log.collapseLegacyAggregates().isEmpty)
        #expect(amounts(log) == [1700, 1750, 1800])
    }

    /// Le jumeau n'est pas forcément le voisin.
    @Test func everyKeptTotalIsCompared() {
        let twins = [total(13, 1800, hour: 10), total(13, 1800, hour: 14)]
        var log = IntakeLog(events: [twins[0], total(13, 1500), twins[1]])
        #expect(log.collapseLegacyAggregates().map(\.amountMl) == [1800])
        #expect(log.collapseLegacyAggregates().isEmpty)
        #expect(amounts(log) == [1500, 1800])
    }

    @Test func realIntakesOfThatDayStay() {
        let glasses = [250, 1800].map { IntakeEvent(date: at(13, 12), amountMl: $0) }
        var log = IntakeLog(events: glasses + [total(13, 1800)])
        log.merge(IntakeLog(events: [total(13, 1800)]), keepingCopy: { true })
        #expect(log.events.count == 3)
        #expect(Set(log.events).isSuperset(of: glasses))
    }

    /// Midi à Paris et midi à New York : six heures d'écart, le même jour v1.
    @Test func twoTimeZonesAreTheSameDayButTwoDaysAreNot() {
        var log = IntakeLog(events: [total(13, 1800, hour: 10), total(13, 1800, hour: 16), total(14, 1800, hour: 10)])
        #expect(log.collapseLegacyAggregates().count == 1)
        #expect(log.collapseLegacyAggregates().isEmpty)
        #expect(log.events.count == 2)
        #expect(log.events.last?.date == at(14, 10))
        // Douze heures pile : non.
        var apart = IntakeLog(events: [total(13, 1800, hour: 0), total(13, 1800, hour: 12)])
        #expect(apart.collapseLegacyAggregates().isEmpty)
    }

    /// Deux identifiants déterministes disent déjà s'il s'agit du même total.
    /// Le 13 à Los Angeles et le 14 à Tokyo, égaux et à huit heures l'un de
    /// l'autre, restent ; une copie aléatoire entre les deux s'efface.
    @Test func twoDeterministicTotalsNeverCollapse() {
        let losAngeles = stamped(13, 1500, hour: 19)
        let tokyo = stamped(14, 1500, hour: 3)
        // Le plus petit UUID possible : il battrait les deux s'il comptait.
        let copy = total(13, 1500, hour: 22, id: UUID(uuidString: "00000000-0000-4000-8000-000000000001")!)
        var log = IntakeLog(events: [losAngeles, copy, tokyo])
        #expect(log.collapseLegacyAggregates() == [copy])
        #expect(log.events == [losAngeles, tokyo])
    }

    // MARK: - Deux journées sous un même midi

    /// New York, Paris, New York sur un seul Mac : la v1 datait chaque jour de
    /// minuit sur place, la v2.0.2 a rangé le 13 et le 14 sous le même midi.
    @Test func anEastwardRoundTripKeepsBothDays() throws {
        let trip = history([(12, 2100), (13, 1800)], in: newYork) + history([(14, 1500)], in: paris) + history([(15, 1900)], in: newYork)
        let log = migratedByV2(trip, calendar: newYork)
        try #require(log.events[1].date == log.events[2].date)

        let store = HydrationStore(log: log, calendar: newYork, now: { at(20) })
        #expect(store.collapseLegacyDuplicates(keepingCopy: { true }) == 0)
        #expect(store.log == log)
        #expect(store.log.deletedIDs.isEmpty)
        // Relu par cette version, le même fichier retrouve ses quatre jours.
        #expect(migrated(trip, calendar: newYork).events.map { IntakeLog.dayKey(for: $0.date, calendar: newYork) }
            == ["2026-09-12", "2026-09-13", "2026-09-14", "2026-09-15"])
    }

    /// Une copie migrée à Londres recule chaque jour d'un cran : chaque total
    /// tombe sur son voisin, et les petits ne doivent pas y rester.
    @Test(arguments: [true, false])
    func aShiftedCopyRemovesNoDay(readByThisVersion: Bool) {
        let entries = history([(13, 1800), (14, 600), (15, 2200), (16, 900), (17, 1500)], in: paris)
        var log = readByThisVersion ? migrated(entries, calendar: paris) : migratedByV2(entries, calendar: paris)
        let shifted = migratedByV2(entries, calendar: london)
        #expect(IntakeLog.dayKey(for: shifted.events[1].date, calendar: london) == "2026-09-13")
        log.merge(shifted, keepingCopy: { true })
        #expect(log.deletedIDs.isEmpty)
        for ml in [1800.0, 600, 2200, 900, 1500] {
            #expect(log.events.contains { $0.amountMl == ml && IntakeLog.dayKey(for: $0.date, calendar: paris)
                == IntakeLog.dayKey(for: entries.first { $0.amountMl == ml }!.date, calendar: paris) })
        }
    }

    @Test func twoMacsWithSeparateHistoriesKeepBothTotals() {
        for (mine, theirs) in [(total(13, 800), total(13, 1200)), (stamped(13, 800), stamped(13, 1200))] {
            var log = IntakeLog(events: [mine])
            #expect(log.merge(IntakeLog(events: [theirs]), keepingCopy: { true }) == 1)
            #expect(log.total(on: at(13), calendar: utc) == 2000)
        }
    }

    // MARK: - Convergence

    @Test func bothSidesConvergeWhateverTheOrder() {
        let mine = total(13, 1800)
        let theirs = total(13, 1800)
        var a = IntakeLog(events: [mine])
        var b = IntakeLog(events: [theirs])
        let (a0, b0) = (a, b)
        a.merge(b0, keepingCopy: { true })
        b.merge(a0, keepingCopy: { true })
        #expect(a == b)
        #expect(a.events.count == 1)
        #expect(a.merge(b, keepingCopy: { true }) == 0)
        #expect(a == b)
    }

    /// Moins d'un millilitre d'écart : le même total. Le choix ne regarde pas
    /// la quantité, sinon deux appareils effaceraient chacun la copie de
    /// l'autre. `stamped` donne ici un seul identifiant pour deux contenus.
    @Test func aFractionOfAMillilitreNeverErasesBothCopies() {
        let copy = total(13, 1800)
        for (left, right) in [(stamped(13, 1800.4), stamped(13, 1799.6)), (total(13, 1800.4), total(13, 1799.6))] {
            var a = receive([SyncMapper.record(for: copy)], in: IntakeLog(events: [left])).log
            var b = receive([SyncMapper.record(for: copy)], in: IntakeLog(events: [right])).log
            let (fromA, fromB) = (records(of: a), records(of: b))
            a = receive(fromB, in: a).log
            b = receive(fromA, in: b).log
            #expect(a.events.count == 1)
            #expect(a.events.map(\.id) == b.events.map(\.id))
            #expect(a.deletedIDs == b.deletedIDs)
        }
    }

    /// Fiche par fiche et dans les 720 ordres, dont un perdant restauré : le
    /// même contenu, puis plus rien à dire.
    @Test func everyArrivalOrderGivesTheSameLog() {
        let restored = IntakeEvent(date: at(13, 10), amountMl: 1800, isAggregate: true, restoredAt: at(20))
        let events = [IntakeEvent(date: at(13, 9), amountMl: 1800), stamped(13, 1800), total(13, 1800, hour: 16), restored,
                      total(13, 1500), total(13, 1500, hour: 14)]
        let incoming = events.map { SyncMapper.record(for: $0) }
        let expected = receive(incoming, in: IntakeLog()).log
        #expect(amounts(expected) == [1500, 1800, 1800])
        #expect(Set(expected.events).isSuperset(of: events.prefix(2)))
        #expect(expected.deletedIDs.count == 3)
        var different = 0
        var unsettled = 0
        for order in permutations(incoming) {
            let log = order.reduce(IntakeLog()) { receive([$1], in: $0).log }
            if !sameContent(log, expected) { different += 1 }
            let again = receive(incoming + records(of: expected), in: log)
            if again.logChanged || !again.addedEvents.isEmpty { unsettled += 1 }
            if !receive(records(of: expected), in: log).staleRemote.isEmpty { unsettled += 1 }
        }
        #expect(different == 0)
        #expect(unsettled == 0)
    }

    /// Restauré puis perdant : la pierre tombale ne doit pas être plus ancienne.
    @Test func aRestoredLoserStaysDeletedAfterAMerge() {
        let loser = IntakeEvent(date: at(13, 12), amountMl: 1800, isAggregate: true, restoredAt: at(20))
        let winner = stamped(13, 1800)
        var log = IntakeLog(events: [loser, winner])
        #expect(log.collapseLegacyAggregates() == [loser])
        log.mergeIntake(id: loser.id, incoming: loser, deletedAt: nil)
        #expect(log.events == [winner])
    }

    @Test func aReceivedDuplicateIsSentBackAsDeleted() {
        let mine = stamped(13, 1800)
        let theirs = total(13, 1800)
        let outcome = receive([SyncMapper.record(for: theirs)], in: IntakeLog(events: [mine]))
        #expect(outcome.log.events == [mine])
        #expect(outcome.addedEvents.isEmpty)
        #expect(outcome.staleRemote == [.intake(theirs.id)])
    }

    /// Un total v1 n'est jamais écrit dans Santé : le retirer n'y efface rien,
    /// et les vraies prises du jour y restent.
    @Test func removingADoubledTotalLeavesHealthAlone() {
        let glass = IntakeEvent(date: at(13, 9), amountMl: 250)
        var log = IntakeLog(events: [glass, total(13, 1800), total(13, 1800)])
        #expect(HealthReconciler.wanted(from: log, since: at(1)).map(\.id) == [glass.id])
        #expect(log.collapseLegacyAggregates().count == 1)
        let diff = HealthReconciler.diff(wanted: HealthReconciler.wanted(from: log, since: at(1)),
                                         written: [glass.id.uuidString: 1], deleted: Set(log.deletedIDs.keys))
        #expect(diff == HealthReconciler.Diff(toWrite: [], toDelete: [], unchanged: 1))
    }
}

// MARK: - Migration

@Suite struct LegacyMigrationTests {
    @Test func theSameHistoryMigratedTwiceGivesTheSameLog() {
        let first = migrated([(13, 1800), (14, 2200)])
        var second = migrated([(13, 1800), (14, 2200)])
        #expect(first.events.map(\.id) == second.events.map(\.id))
        #expect(second.merge(first) == 0)
        #expect(second == first)
    }

    /// Après un voyage vers l'ouest, la v1 pouvait classer deux vraies
    /// journées sous une même date : différentes, elles restent ; égales au
    /// millilitre près, c'est le même identifiant, donc un seul total.
    @Test func twoEntriesForOneDayStayUnlessEqual() {
        #expect(amounts(migrated([(13, 900), (13, 1800)])) == [900, 1800])
        #expect(amounts(migrated([(13, 1800.4), (13, 1799.6)])) == [1800.4])
        let twice = migrated([(13, 900), (13, 1800), (13, 900)])
        #expect(amounts(twice) == [900, 1800])
        #expect(migrated([(13, 1800), (13, 900)]) == twice)
    }

    /// Journal perdu deux fois avant la première synchro : l'historique v1 est
    /// repris à chaque fois, et chaque jour ne compte qu'une fois.
    @Test func theSameHistoryMigratedAfterTwoLossesCountsOnce() {
        let old = migratedByV2(history([(13, 1800), (14, 2200)]), calendar: utc)
        let new = migrated([(13, 1800), (14, 2200)])
        for order in [[old, new, new], [new, old, new], [new, new, old]] {
            var log = order[0]
            log.merge(order[1], keepingCopy: { true })
            log.merge(order[2], keepingCopy: { true })
            #expect(log.events == new.events)
        }
    }

    /// La v1 datait chaque journée de minuit là où elle a été notée. Relue plus
    /// à l'ouest, elle reculait d'un jour.
    @Test(arguments: ["Europe/Paris", "Europe/London", "America/New_York", "Asia/Tokyo", "Pacific/Auckland", "Pacific/Honolulu"])
    func anHistoryReadInAnotherTimeZoneKeepsItsDays(zone: String) {
        let elsewhere = gregorian(zone)
        let entries = history([(13, 1800), (14, 600), (15, 2200), (16, 900)], in: paris)
        var home = migrated(entries, calendar: paris)
        let away = migrated(entries, calendar: elsewhere)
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
        let midnight = gregorian(zone).date(from: DateComponents(year: 2026, month: month, day: 13))!
        let log = migrated([HistoryEntry(date: midnight, amountMl: 1800, targetMl: 2000)], calendar: paris)
        #expect(log.dailyGoals.keys.map { $0 } == ["2026-0\(month)-13"])
        #expect(log.events.map { IntakeLog.dayKey(for: $0.date, calendar: paris) } == ["2026-0\(month)-13"])
    }

    @Test func aTotalDeletedByHandDoesNotComeBackWithTheOldHistory() {
        var log = migrated([(13, 1800), (14, 2200)])
        log.remove(id: log.events[0].id, at: at(20))
        #expect(log.merge(migrated([(13, 1800), (14, 2200)])) == 0)
        #expect(log.events.map(\.amountMl) == [2200])
    }
}

// MARK: - Sans copie, rien n'est retiré

/// Seule la copie échoue : le journal, lui, s'écrit toujours.
private final class NoCopyFileManager: FileManager {
    override func copyItem(at srcURL: URL, to dstURL: URL) throws { throw CocoaError(.fileWriteOutOfSpace) }
}

@Suite struct LegacyCopyTests {
    private func makeFile(copies: Bool = true) -> IntakeLogStore {
        IntakeLogStore(directory: FileManager.default.temporaryDirectory
            .appendingPathComponent("HydroBarTests.legacy.\(UUID().uuidString)", isDirectory: true),
                       fileManager: copies ? .default : NoCopyFileManager())
    }

    private func copyURL(_ file: IntakeLogStore) -> URL {
        file.directory.appendingPathComponent("intakeLog.before-dedup.json")
    }

    @Test func anAlreadyDoubledJournalIsRepairedOnceAndAnnounced() {
        let store = HydrationStore(log: IntakeLog(events: [total(13, 1800), total(13, 1800)]), calendar: utc, now: { at(20) })
        var changes: [HydrationStore.Change] = []
        let watching = store.changes.sink { changes.append($0) }
        #expect(store.collapseLegacyDuplicates(keepingCopy: { false }) == 0)
        #expect(store.log.events.count == 2)
        #expect(changes.isEmpty)
        #expect(store.collapseLegacyDuplicates(keepingCopy: { true }) == 1)
        #expect(store.collapseLegacyDuplicates(keepingCopy: { true }) == 0)
        #expect(changes.count == 1)
        #expect(!store.canUndo)
        watching.cancel()
    }

    @Test(arguments: [true, false])
    func aJournalThatCannotBeWrittenIsNotRepaired(unavailable: Bool) throws {
        let store = HydrationStore(log: IntakeLog(events: [total(13, 1800), total(13, 1800)]), calendar: utc, now: { at(20) })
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

    @Test func anImportCopiesTheJournalBeforeRemovingATotal() throws {
        let file = makeFile()
        let mine = IntakeLog(events: [total(13, 1800)])
        try file.save(mine)
        let store = HydrationStore(log: mine, persistence: file, calendar: utc, now: { at(20) })

        // Rien à retirer : pas de copie.
        #expect(store.importBackup(IntakeLog(events: [total(13, 900)])) == 1)
        #expect(!FileManager.default.fileExists(atPath: copyURL(file).path))
        let before = try Data(contentsOf: file.fileURL)

        #expect(store.importBackup(migrated([(13, 1800), (14, 700)])) == 1)
        #expect(amounts(store.log) == [700, 900, 1800])
        #expect(try Data(contentsOf: copyURL(file)) == before)
    }

    /// Copie impossible : tout ce qui arrive est gardé, le double se voit, et
    /// un lancement ultérieur le retire.
    @Test func anImportThatCannotCopyStillMergesButRemovesNothing() throws {
        let file = makeFile(copies: false)
        let mine = IntakeLog(events: [total(13, 1800)])
        try file.save(mine)
        let store = HydrationStore(log: mine, persistence: file, calendar: utc, now: { at(20) })
        #expect(store.importBackup(migrated([(13, 1800), (14, 700)])) == 2)
        #expect(amounts(store.log) == [700, 1800, 1800])
        #expect(store.log.deletedIDs.isEmpty)
        #expect(file.load() == .loaded(store.log))

        let later = HydrationStore(log: store.log, persistence: IntakeLogStore(directory: file.directory), calendar: utc, now: { at(20) })
        #expect(later.collapseLegacyDuplicates(keepingCopy: later.keepCopyBeforeDedup) == 1)
        #expect(amounts(later.log) == [700, 1800])
        #expect(FileManager.default.fileExists(atPath: copyURL(file).path))
    }

    /// Par défaut, une fusion ne retire rien : il faut lui dire que la copie existe.
    @Test func aMergeWithoutACopyRemovesNothing() {
        var log = IntakeLog(events: [total(13, 1800)])
        #expect(log.merge(IntakeLog(events: [total(13, 1800)])) == 1)
        #expect(log.events.count == 2)
        #expect(log.deletedIDs.isEmpty)
    }

    @MainActor @Test(arguments: [true, false])
    func aReceptionRemovesATotalOnlyOnceTheJournalIsCopied(copies: Bool) async {
        let h = SyncHarness()
        let mine = stamped(13, 1800)
        let theirs = total(13, 1800)
        h.host.syncLog = IntakeLog(events: [mine])
        h.host.dedupCopySucceeds = copies
        await h.coordinator.start()
        // Une prise ordinaire ne demande aucune copie.
        h.deliver([SyncMapper.record(for: IntakeEvent(date: at(13, 9), amountMl: 250))])
        #expect(h.host.dedupCopies == 0)

        h.deliver([SyncMapper.record(for: theirs)])
        #expect(h.host.dedupCopies == 1)
        #expect(h.host.syncLog.events.contains(mine))
        #expect(h.host.syncLog.events.contains(theirs) == !copies)
        #expect(h.host.syncLog.deletedIDs.isEmpty == !copies)
        #expect(h.driver.pending.contains { $0.recordName == theirs.id.uuidString } == copies)
        // La copie redevient possible : le lot suivant retire le double.
        h.host.dedupCopySucceeds = true
        h.deliver([SyncMapper.record(for: IntakeEvent(date: at(14, 9), amountMl: 250))])
        #expect(!h.host.syncLog.events.contains(theirs))
        #expect(h.driver.pending.contains { $0.recordName == theirs.id.uuidString })
    }
}

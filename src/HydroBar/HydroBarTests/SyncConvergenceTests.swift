//
//  SyncConvergenceTests.swift
//  HydroBarTests
//
//  Convergence (spec § 5.2, § 9) : le résultat ne dépend ni de l'ordre
//  d'arrivée des fiches, ni de l'appareil qui reçoit le premier.
//

import Testing
import Foundation
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)
private let noLocalSetting: (String) -> (json: String, modifiedAt: Date)? = { _ in nil }

private func permutations<T>(_ items: [T]) -> [[T]] {
    guard items.count > 1 else { return [items] }
    return items.indices.flatMap { index -> [[T]] in
        var rest = items
        let head = rest.remove(at: index)
        return permutations(rest).map { [head] + $0 }
    }
}

private func merge(_ records: [SyncRecord], into log: IntakeLog) -> SyncMerge.Outcome {
    SyncMerge.apply(records, to: log, settingKeys: SyncedSettings.keys, localSetting: noLocalSetting)
}

/// Une fiche par appel, comme une suite de lots.
private func applyOneByOne(_ records: [SyncRecord], to log: IntakeLog = IntakeLog()) -> IntakeLog {
    records.reduce(log) { merge([$1], into: $0).log }
}

/// Les fiches qu'un appareil enverrait pour ce journal.
private func records(of log: IntakeLog) -> [SyncRecord] {
    SyncMapper.allRefs(in: log, settingKeys: []).compactMap { SyncMapper.record(for: $0, in: log, setting: noLocalSetting) }
}

/// Une fois convergé : renvoyer les mêmes fiches ne change rien, et ses
/// propres fiches ne sont jamais en retard sur lui.
private func expectSettled(_ log: IntakeLog, history: [SyncRecord]) {
    let again = merge(history, into: log)
    #expect(!again.logChanged)
    #expect(again.addedEvents.isEmpty)
    #expect(again.log == log)
    let own = merge(records(of: log), into: log)
    #expect(!own.logChanged)
    #expect(own.staleRemote.isEmpty)
}

@Test func anIntakeHistoryConvergesInAnyOrder() {
    let event = IntakeEvent(date: t0, amountMl: 250)
    let d1 = t0.addingTimeInterval(10), restore = t0.addingTimeInterval(20), d2 = t0.addingTimeInterval(30)
    let live = SyncMapper.record(for: event)
    let firstDeletion = SyncMapper.tombstone(id: event.id, deletedAt: d1)
    let restored = SyncMapper.record(for: event.withRestoredAt(restore))
    let secondDeletion = SyncMapper.tombstone(id: event.id, deletedAt: d2)

    // Supprimée, restaurée, supprimée de nouveau : la dernière suppression gagne.
    let full = [live, firstDeletion, restored, secondDeletion]
    let deleted = permutations(full).map { applyOneByOne($0) }
    #expect(deleted.count == 24)
    for log in deleted {
        #expect(log == IntakeLog(deletedIDs: [event.id.uuidString: d2]))
        expectSettled(log, history: full)
    }

    // Sans la seconde suppression, la restauration gagne, dans tous les ordres.
    let partial = [live, firstDeletion, restored]
    let alive = permutations(partial).map { applyOneByOne($0) }
    #expect(alive.count == 6)
    for log in alive {
        #expect(log == IntakeLog(events: [event.withRestoredAt(restore)]))
        expectSettled(log, history: partial)
    }
}

@Test func tiedGoalsAndDrinksConvergeInAnyOrder() {
    let key = "2026-09-15"
    let goals = [SyncMapper.record(for: DayGoal(ml: 1500, setAt: t0), dayKey: key),
                 SyncMapper.record(for: DayGoal(ml: 2500, setAt: t0), dayKey: key),
                 SyncMapper.record(for: DayGoal(ml: 2000, setAt: t0), dayKey: key)]
    for order in permutations(goals) {
        let log = applyOneByOne(order)
        #expect(log.dayGoal(forKey: key) == DayGoal(ml: 2500, setAt: t0))
        expectSettled(log, history: goals)
    }

    var renamed = DrinkDemo.kombucha
    renamed.name = "Kéfir"
    var archived = DrinkDemo.kombucha
    archived.archived = true
    let drinks = [DrinkDemo.kombucha, renamed, archived].map { SyncMapper.record(for: $0) }
    let results = permutations(drinks).map { applyOneByOne($0) }
    for log in results {
        #expect(log == results[0])
        #expect(log.customDrinks.count == 1)
        expectSettled(log, history: drinks)
    }
}

@Test func tiedSettingsConvergeInAnyOrder() {
    let values = ["\"ml\"", "\"oz\"", "\"cl\""]
    let records = values.map { SyncMapper.settingRecord(key: "selectedUnit", json: $0, modifiedAt: t0) }
    for order in permutations(records) {
        // L'appareil : ses réglages écrits, et ce que chaque lot y écrit.
        var stored: [String: SyncMerge.SettingUpdate] = [:]
        let local: (String) -> (json: String, modifiedAt: Date)? = { key in
            stored[key].map { ($0.json, $0.modifiedAt) }
        }
        for record in order {
            let outcome = SyncMerge.apply([record], to: IntakeLog(), settingKeys: SyncedSettings.keys, localSetting: local)
            for update in outcome.settings { stored[update.key] = update }
        }
        #expect(stored["selectedUnit"]?.json == "\"oz\"")
        let mine = SyncMapper.settingRecord(key: "selectedUnit", json: "\"oz\"", modifiedAt: t0)
        let own = SyncMerge.apply([mine], to: IntakeLog(), settingKeys: SyncedSettings.keys, localSetting: local)
        #expect(own.settings.isEmpty)
        #expect(own.staleRemote.isEmpty)
    }
}

/// Deux appareils qui ont chacun une partie de l'histoire finissent pareil,
/// quel que soit celui qui reçoit le premier.
@Test func twoDevicesWithDisjointRecordsConvergeWhoeverSyncsFirst() {
    let key = "2026-09-15"
    let kept = IntakeEvent(date: t0, amountMl: 250)
    let deletedElsewhere = IntakeEvent(date: t0.addingTimeInterval(60), amountMl: 330, drinkID: "coffee", factor: 0.8)
    let restoredElsewhere = IntakeEvent(date: t0.addingTimeInterval(120), amountMl: 500)
    let onlyOnB = IntakeEvent(date: t0.addingTimeInterval(180), amountMl: 200)
    var renamed = DrinkDemo.kombucha
    renamed.name = "Kéfir"

    let deviceA = applyOneByOne([
        SyncMapper.record(for: kept),
        SyncMapper.tombstone(id: deletedElsewhere.id, deletedAt: t0.addingTimeInterval(90)),
        SyncMapper.tombstone(id: restoredElsewhere.id, deletedAt: t0.addingTimeInterval(130)),
        SyncMapper.record(for: DayGoal(ml: 1500, setAt: t0), dayKey: key),
        SyncMapper.record(for: DrinkDemo.kombucha),
    ])
    let deviceB = applyOneByOne([
        SyncMapper.record(for: deletedElsewhere),
        SyncMapper.record(for: restoredElsewhere.withRestoredAt(t0.addingTimeInterval(140))),
        SyncMapper.record(for: onlyOnB),
        SyncMapper.record(for: DayGoal(ml: 2500, setAt: t0), dayKey: key),
        SyncMapper.record(for: renamed),
    ])

    // A reçoit B d'abord, puis B reçoit le nouvel A ; ou l'inverse.
    let aFirst = merge(records(of: deviceB), into: deviceA).log
    let bAfterA = merge(records(of: aFirst), into: deviceB).log
    let bFirst = merge(records(of: deviceA), into: deviceB).log
    let aAfterB = merge(records(of: bFirst), into: deviceA).log
    #expect(aFirst == bFirst)
    #expect(bAfterA == aFirst)
    #expect(aAfterB == aFirst)

    #expect(aFirst.events == [kept, restoredElsewhere.withRestoredAt(t0.addingTimeInterval(140)), onlyOnB])
    #expect(aFirst.deletedIDs == [deletedElsewhere.id.uuidString: t0.addingTimeInterval(90)])
    #expect(aFirst.dayGoal(forKey: key)?.ml == 2500)
    #expect(aFirst.customDrinks.count == 1)
    expectSettled(aFirst, history: records(of: deviceA) + records(of: deviceB))
}

/// Trois boissons perso créées sur trois appareils : quel que soit l'ordre
/// d'arrivée, la liste est la même, élément par élément (les sélecteurs
/// aussi, donc).
@Test func customDrinksEndInTheSameOrderWhateverTheArrivalOrder() {
    func drink(_ id: String, _ name: String) -> DrinkKind {
        DrinkKind(id: id, name: name, symbol: "leaf.fill", tint: DrinkPalette.violet, factor: 0.9,
                  archived: false, modifiedAt: t0)
    }
    let kefir = drink("6D1F0C2E-0000-4000-8000-00000000000C", "Kéfir")
    let kombucha = drink("6D1F0C2E-0000-4000-8000-00000000000A", "kombucha")
    let juice = drink("6D1F0C2E-0000-4000-8000-00000000000B", "Apple juice")
    let drinks = [kombucha, kefir, juice].map { SyncMapper.record(for: $0) }
    let results = permutations(drinks).map { applyOneByOne($0).customDrinks }
    #expect(results.count == 6)
    for order in results {
        // Ni casse ni accent ne comptent : Apple juice, Kéfir, kombucha.
        #expect(order == [juice, kefir, kombucha])
    }
}

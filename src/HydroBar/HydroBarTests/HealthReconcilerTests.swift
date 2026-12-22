//
//  HealthReconcilerTests.swift
//  HydroBarTests
//
//  Voulu contre écrit (spec Santé § 3.3) : à écrire, à supprimer, version
//  changée, date d'activation, lots.
//

import Testing
import Foundation
@testable import HydroBar

private let activation = Date(timeIntervalSince1970: 1_790_000_000)

private func drink(_ offset: TimeInterval, _ ml: Double = 250, id: UUID = UUID(), factor: Double? = nil,
                   restoredAt: Date? = nil, aggregate: Bool = false) -> IntakeEvent {
    IntakeEvent(id: id, date: activation.addingTimeInterval(offset), amountMl: ml, isAggregate: aggregate,
                factor: factor, restoredAt: restoredAt)
}

@Test func healthReconcilerWritesWhatIsMissing() {
    let first = drink(60)
    let second = drink(120)
    let wanted = HealthReconciler.wanted(from: IntakeLog(events: [first, second]), since: activation)
    let diff = HealthReconciler.diff(wanted: wanted, written: [first.id.uuidString: 1], deleted: [])
    #expect(diff.toWrite.map(\.id) == [second.id])
    #expect(diff.toDelete.isEmpty)
    #expect(diff.unchanged == 1)
}

@Test func healthReconcilerDeletesWhatIsNoLongerWanted() {
    let kept = drink(60)
    let removed = UUID()
    let wanted = HealthReconciler.wanted(from: IntakeLog(events: [kept]), since: activation)
    let diff = HealthReconciler.diff(wanted: wanted, written: [kept.id.uuidString: 1, removed.uuidString: 1, "pas-un-uuid": 1],
                                     deleted: [removed.uuidString, "pas-un-uuid"])
    #expect(diff.toDelete == [removed])
    #expect(diff.toWrite.isEmpty)
}

@Test func healthReconcilerRewritesARestoredDrink() {
    let id = UUID()
    let restored = drink(60, id: id, restoredAt: activation.addingTimeInterval(3_600))
    #expect(HealthReconciler.version(of: drink(60, id: id)) == 1)
    #expect(HealthReconciler.version(of: restored) > 1)
    let wanted = HealthReconciler.wanted(from: IntakeLog(events: [restored]), since: activation)
    #expect(HealthReconciler.diff(wanted: wanted, written: [id.uuidString: 1], deleted: []).toWrite.map(\.id) == [id])
    let current = HealthReconciler.version(of: restored)
    #expect(HealthReconciler.diff(wanted: wanted, written: [id.uuidString: current], deleted: []).toWrite.isEmpty)
}

@Test func healthReconcilerStartsAtActivationAndSkipsEmptyParts() {
    let before = drink(-60)
    let zero = drink(60, 250, factor: 0)
    let aggregate = drink(90, 1_500, aggregate: true)
    let coffee = drink(120, 250, factor: 0.8)
    let wanted = HealthReconciler.wanted(from: IntakeLog(events: [before, zero, aggregate, coffee]), since: activation)
    #expect(wanted.map(\.id) == [coffee.id])
    #expect(wanted.first?.ml == 200)
}

@Test func healthReconcilerSplitsIntoBatchesOfAHundred() {
    #expect(HealthReconciler.batches(Array(0..<250)).map(\.count) == [100, 100, 50])
    #expect(HealthReconciler.batches([Int]()).isEmpty)
    let registry = ["A": 1, "B": 2]
    #expect(HealthReconciler.decodeRegistry(HealthReconciler.encodeRegistry(registry)) == registry)
    #expect(HealthReconciler.decodeRegistry(nil).isEmpty)
}

//
//  HealthWriteEngineTests.swift
//  HydroBarTests
//
//  La course entre un passage vers Santé et « Désactiver » / « Retirer »
//  (spec Santé § 3.3), avec un magasin factice.
//

import Testing
import Foundation
@testable import HydroBar

@MainActor
private final class FakeHealthStore: HealthSampleStore {
    var events: [String] = []
    var present = Set<UUID>()
    var failSaves = false
    /// Quand renseigné, le prochain `save` attend `release()`.
    var holdsNextSave = false
    private var gate: CheckedContinuation<Void, Never>?
    private(set) var isHolding = false

    func save(_ samples: [HealthReconciler.Sample]) async throws {
        if failSaves { throw CocoaError(.fileWriteUnknown) }
        if holdsNextSave {
            holdsNextSave = false
            isHolding = true
            await withCheckedContinuation { gate = $0 }
            isHolding = false
        }
        events.append("save \(samples.count)")
        present.formUnion(samples.map(\.id))
    }

    func delete(ids: [UUID]) async throws {
        events.append("delete \(ids.count)")
        present.subtract(ids)
    }

    func deleteAllWritten() async throws {
        events.append("deleteAll")
        present.removeAll()
    }

    func release() {
        gate?.resume()
        gate = nil
    }

    func waitUntilHolding() async {
        while !isHolding { await Task.yield() }
    }
}

private let since = Date(timeIntervalSince1970: 1_790_000_000)

private func samples(_ count: Int) -> [HealthReconciler.Sample] {
    (0..<count).map { HealthReconciler.Sample(id: UUID(), version: 1, date: since.addingTimeInterval(Double($0)),
                                              ml: 250, drinkID: nil) }
}

@MainActor
private func makeEngine(_ store: FakeHealthStore) -> (HealthWriteEngine, UserDefaults) {
    let name = "healthEngineTests-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return (HealthWriteEngine(store: store, defaults: defaults), defaults)
}

@MainActor @Test func healthEngineRemoveWaitsForRunningPassAndClearsRegistry() async {
    let store = FakeHealthStore()
    let (engine, defaults) = makeEngine(store)
    engine.activate(now: since)
    store.holdsNextSave = true
    let wanted = samples(3)
    let pass = Task { await engine.reconcile { _ in wanted } }
    await store.waitUntilHolding()
    let removal = Task { await engine.removeAll() }
    await Task.yield()
    #expect(store.events.isEmpty)
    store.release()
    await pass.value
    #expect(await removal.value)
    #expect(store.events == ["save 3", "deleteAll"])
    #expect(store.present.isEmpty)
    #expect(defaults.object(forKey: DeviceOnlyKeys.healthWritten) == nil)
    #expect(defaults.object(forKey: DeviceOnlyKeys.healthActivatedAt) == nil)
    #expect(!engine.isEnabled)
}

@MainActor @Test func healthEngineDeactivateStopsBeforeNextBatch() async {
    let store = FakeHealthStore()
    let (engine, defaults) = makeEngine(store)
    engine.activate(now: since)
    store.holdsNextSave = true
    let wanted = samples(HealthReconciler.batchSize + 20)
    let pass = Task { await engine.reconcile { _ in wanted } }
    await store.waitUntilHolding()
    engine.deactivate()
    store.release()
    await pass.value
    #expect(store.events == ["save \(HealthReconciler.batchSize)"])
    let registry = HealthReconciler.decodeRegistry(defaults.string(forKey: DeviceOnlyKeys.healthWritten))
    #expect(registry.count == HealthReconciler.batchSize)
}

@MainActor @Test func healthEngineActivateStartsFromNowWithEmptyRegistry() async {
    let store = FakeHealthStore()
    let (engine, defaults) = makeEngine(store)
    engine.activate(now: since)
    await engine.reconcile { _ in samples(2) }
    engine.deactivate()
    let later = since.addingTimeInterval(3_600)
    engine.activate(now: later)
    #expect(defaults.object(forKey: DeviceOnlyKeys.healthActivatedAt) as? Date == later)
    #expect(defaults.object(forKey: DeviceOnlyKeys.healthWritten) == nil)
    #expect(engine.isEnabled)
}

@MainActor @Test func healthEngineFailedSaveDoesNotBlockDeletes() async {
    let store = FakeHealthStore()
    let (engine, defaults) = makeEngine(store)
    engine.activate(now: since)
    let kept = samples(1)
    let gone = UUID()
    defaults.set(HealthReconciler.encodeRegistry([gone.uuidString: 1]), forKey: DeviceOnlyKeys.healthWritten)
    store.failSaves = true
    await engine.reconcile { _ in kept }
    #expect(store.events == ["delete 1"])
    let registry = HealthReconciler.decodeRegistry(defaults.string(forKey: DeviceOnlyKeys.healthWritten))
    #expect(registry.isEmpty)
}

//
//  HealthWriteEngine.swift
//  HydroBar
//
//  Le passage de réconciliation vers Santé (spec § 3.3), sans HealthKit : le
//  magasin est injecté (`HealthSampleStore`), ce qui rend testable la course
//  entre un passage en cours et « Désactiver » ou « Retirer ». Un passage ne
//  commence aucun lot après une désactivation (génération), et « Retirer »
//  attend la fin du passage en cours avant de supprimer et d'effacer le
//  registre : un ancien registre ne peut donc pas revenir.
//

import Foundation

@MainActor
protocol HealthSampleStore {
    func save(_ samples: [HealthReconciler.Sample]) async throws
    func delete(ids: [UUID]) async throws
    /// Tout ce qu'HydroBar a écrit.
    func deleteAllWritten() async throws
}

@MainActor
final class HealthWriteEngine {
    private let store: HealthSampleStore
    private let defaults: UserDefaults
    private var generation = 0
    private var running: Task<Void, Never>?
    private var needsAnotherPass = false

    init(store: HealthSampleStore, defaults: UserDefaults = .standard) {
        self.store = store
        self.defaults = defaults
    }

    var isEnabled: Bool { defaults.bool(forKey: DeviceOnlyKeys.healthWriteEnabled) }
    var isRunning: Bool { running != nil }
    private var activationDate: Date? { defaults.object(forKey: DeviceOnlyKeys.healthActivatedAt) as? Date }

    /// Active l'écriture à partir de `now` : seules les prises notées à partir
    /// de maintenant sont écrites. Le registre repart de zéro (les anciens
    /// échantillons restent dans Santé, jusqu'à « Retirer »).
    func activate(now: Date = Date()) {
        generation += 1
        defaults.set(now, forKey: DeviceOnlyKeys.healthActivatedAt)
        defaults.removeObject(forKey: DeviceOnlyKeys.healthWritten)
        defaults.set(true, forKey: DeviceOnlyKeys.healthWriteEnabled)
    }

    /// N'efface rien dans Santé. Un passage en cours s'arrête avant son
    /// prochain lot.
    func deactivate() {
        generation += 1
        defaults.set(false, forKey: DeviceOnlyKeys.healthWriteEnabled)
    }

    /// `wanted` est relu à chaque passage : le journal a pu changer.
    func reconcile(wanted: @escaping @MainActor (Date) -> [HealthReconciler.Sample]) async {
        guard isEnabled, activationDate != nil else { return }
        if let running {
            needsAnotherPass = true
            await running.value
            return
        }
        let task = Task { @MainActor [self] in
            repeat {
                needsAnotherPass = false
                guard isEnabled, let activation = activationDate else { break }
                await pass(generation: generation, wanted: wanted(activation))
            } while needsAnotherPass && isEnabled
        }
        running = task
        await task.value
        running = nil
    }

    /// Coupe l'écriture, attend la fin du passage en cours, supprime tout,
    /// puis efface registre et date d'activation.
    func removeAll() async -> Bool {
        deactivate()
        await running?.value
        do {
            try await store.deleteAllWritten()
        } catch {
            return false
        }
        defaults.removeObject(forKey: DeviceOnlyKeys.healthWritten)
        defaults.removeObject(forKey: DeviceOnlyKeys.healthActivatedAt)
        return true
    }

    private func pass(generation startedAt: Int, wanted: [HealthReconciler.Sample]) async {
        var written = HealthReconciler.decodeRegistry(defaults.string(forKey: DeviceOnlyKeys.healthWritten))
        let diff = HealthReconciler.diff(wanted: wanted, written: written)
        // Un échec d'écriture n'empêche pas les suppressions (et inversement).
        for batch in HealthReconciler.batches(diff.toWrite) {
            guard generation == startedAt else { return }
            do {
                try await store.save(batch)
                for item in batch { written[item.id.uuidString] = item.version }
                saveRegistry(written)
            } catch {
                break
            }
        }
        for batch in HealthReconciler.batches(diff.toDelete) {
            guard generation == startedAt else { return }
            do {
                try await store.delete(ids: batch)
                for id in batch { written[id.uuidString] = nil }
                saveRegistry(written)
            } catch {
                return
            }
        }
    }

    private func saveRegistry(_ registry: [String: Int]) {
        defaults.set(HealthReconciler.encodeRegistry(registry), forKey: DeviceOnlyKeys.healthWritten)
    }
}

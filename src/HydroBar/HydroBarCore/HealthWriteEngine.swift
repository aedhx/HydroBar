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
import os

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
    private static let logger = Logger(subsystem: "com.adxcool.HydroBar", category: "health")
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
    /// de maintenant sont ajoutées. Le registre est gardé : ce qui a déjà été
    /// écrit reste suivi (modifié ou supprimé avec sa prise).
    func activate(now: Date = Date()) {
        generation += 1
        defaults.set(now, forKey: DeviceOnlyKeys.healthActivatedAt)
        defaults.set(true, forKey: DeviceOnlyKeys.healthWriteEnabled)
    }

    /// N'efface rien dans Santé. Un passage en cours s'arrête avant son
    /// prochain lot.
    func deactivate() {
        generation += 1
        defaults.set(false, forKey: DeviceOnlyKeys.healthWriteEnabled)
    }

    /// `deleted` (les UUID portant une pierre tombale) et `wanted` sont relus
    /// à chaque passage : le journal a pu changer.
    func reconcile(deleted: @escaping @MainActor () -> Set<String>,
                   wanted: @escaping @MainActor (_ activation: Date, _ registered: Set<String>) -> [HealthReconciler.Sample]) async {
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
                let registry = HealthReconciler.decodeRegistry(defaults.string(forKey: DeviceOnlyKeys.healthWritten))
                await pass(generation: generation, deleted: deleted(), wanted: wanted(activation, Set(registry.keys)))
            } while needsAnotherPass && isEnabled
            // Sans suspension entre le dernier test et ici : aucune demande ne se perd.
            running = nil
        }
        running = task
        await task.value
    }

    /// Coupe l'écriture, attend la fin du passage en cours, supprime tout,
    /// puis efface registre et date d'activation.
    func removeAll() async -> Bool {
        deactivate()
        await running?.value
        do {
            try await store.deleteAllWritten()
        } catch {
            Self.logger.error("Retrait de Santé : \(error.localizedDescription, privacy: .public)")
            return false
        }
        defaults.removeObject(forKey: DeviceOnlyKeys.healthWritten)
        defaults.removeObject(forKey: DeviceOnlyKeys.healthActivatedAt)
        return true
    }

    private func pass(generation startedAt: Int, deleted: Set<String>, wanted: [HealthReconciler.Sample]) async {
        let diff = HealthReconciler.diff(wanted: wanted,
                                         written: HealthReconciler.decodeRegistry(defaults.string(forKey: DeviceOnlyKeys.healthWritten)),
                                         deleted: deleted)
        // Un échec d'écriture n'empêche pas les suppressions (et inversement).
        for batch in HealthReconciler.batches(diff.toWrite) {
            guard generation == startedAt else { return }
            do {
                try await store.save(batch)
                updateRegistry { registry in for item in batch { registry[item.id.uuidString] = item.version } }
            } catch {
                Self.logger.error("Écriture dans Santé : \(error.localizedDescription, privacy: .public)")
                break
            }
        }
        for batch in HealthReconciler.batches(diff.toDelete) {
            guard generation == startedAt else { return }
            do {
                try await store.delete(ids: batch)
                updateRegistry { registry in for id in batch { registry[id.uuidString] = nil } }
            } catch {
                Self.logger.error("Suppression dans Santé : \(error.localizedDescription, privacy: .public)")
                return
            }
        }
    }

    /// Relit le registre avant d'y écrire : jamais une copie périmée. Un lot
    /// déjà parti est inscrit même si l'écriture vient d'être coupée, pour que
    /// Santé et le registre restent d'accord.
    private func updateRegistry(_ change: (inout [String: Int]) -> Void) {
        var registry = HealthReconciler.decodeRegistry(defaults.string(forKey: DeviceOnlyKeys.healthWritten))
        change(&registry)
        defaults.set(HealthReconciler.encodeRegistry(registry), forKey: DeviceOnlyKeys.healthWritten)
    }
}

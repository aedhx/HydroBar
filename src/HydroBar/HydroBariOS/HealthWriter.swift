//
//  HealthWriter.swift
//  HydroBariOS
//
//  Écrit l'eau dans Santé (spec Santé § 3.2, 3.3) : compare le voulu au
//  registre local `healthWritten` (HealthReconciler), écrit et supprime par
//  lots de 100, et ne met le registre à jour qu'après chaque succès. Un
//  échec est retenté au passage suivant. Désactiver ne supprime rien.
//

import Combine
import HealthKit
import os

@MainActor
final class HealthWriter {
    static let shared = HealthWriter()
    private static let logger = Logger(subsystem: "com.adxcool.HydroBar", category: "health")

    private let defaults = UserDefaults.standard
    private var observation: AnyCancellable?
    private var pending: Task<Void, Never>?
    private var isRunning = false
    private var needsAnotherPass = false

    var isEnabled: Bool { defaults.bool(forKey: DeviceOnlyKeys.healthWriteEnabled) }

    private var activationDate: Date? { defaults.object(forKey: DeviceOnlyKeys.healthActivatedAt) as? Date }

    /// Active l'écriture après autorisation. La date d'activation est gardée
    /// d'une activation à l'autre : le registre reste juste, et une prise
    /// notée pendant la coupure est écrite au retour.
    func enable() async -> Bool {
        guard await HealthAccess.requestWaterAccess() else { return false }
        if activationDate == nil { defaults.set(Date(), forKey: DeviceOnlyKeys.healthActivatedAt) }
        defaults.set(true, forKey: DeviceOnlyKeys.healthWriteEnabled)
        startObserving()
        await reconcile()
        return true
    }

    /// N'efface rien dans Santé ; le registre est gardé pour une réactivation.
    func disable() {
        pending?.cancel()
        defaults.set(false, forKey: DeviceOnlyKeys.healthWriteEnabled)
    }

    /// Chaque changement du journal (ajout, suppression, annulation,
    /// réception de la synchro) relance un passage.
    func startObserving() {
        guard observation == nil else { return }
        observation = HydrationManager.shared.$log.dropFirst().sink { [weak self] _ in
            self?.scheduleReconcile()
        }
    }

    /// Regroupe les changements : un passage 2 s après le dernier.
    func scheduleReconcile() {
        guard isEnabled else { return }
        pending?.cancel()
        pending = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            await self?.reconcile()
        }
    }

    func reconcile() async {
        guard isEnabled, HealthAccess.isAvailable, let activation = activationDate else { return }
        guard !isRunning else {
            needsAnotherPass = true
            return
        }
        isRunning = true
        repeat {
            needsAnotherPass = false
            await reconcileOnce(since: activation)
        } while needsAnotherPass && isEnabled
        isRunning = false
    }

    private func reconcileOnce(since activation: Date) async {
        let manager = HydrationManager.shared
        var written = HealthReconciler.decodeRegistry(defaults.string(forKey: DeviceOnlyKeys.healthWritten))
        let diff = HealthReconciler.diff(wanted: HealthReconciler.wanted(from: manager.log, since: activation),
                                         written: written)
        for batch in HealthReconciler.batches(diff.toWrite) {
            do {
                try await HealthAccess.store.save(batch.map { sample(for: $0, manager: manager) })
                for item in batch { written[item.id.uuidString] = item.version }
                saveRegistry(written)
            } catch {
                Self.logger.error("Écriture dans Santé : \(error.localizedDescription, privacy: .public)")
                return
            }
        }
        for batch in HealthReconciler.batches(diff.toDelete) {
            let predicate = HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncIdentifier,
                                                        allowedValues: batch.map(\.uuidString))
            do {
                _ = try await HealthAccess.store.deleteObjects(of: HealthAccess.water, predicate: predicate)
                for id in batch { written[id.uuidString] = nil }
                saveRegistry(written)
            } catch {
                Self.logger.error("Suppression dans Santé : \(error.localizedDescription, privacy: .public)")
                return
            }
        }
    }

    /// Un échantillon « Eau » : la part comptée, à la date de la prise, avec
    /// l'identifiant et la version de synchro (Santé remplace l'ancien) et le
    /// nom de la boisson.
    private func sample(for item: HealthReconciler.Sample, manager: HydrationManager) -> HKQuantitySample {
        HKQuantitySample(type: HealthAccess.water,
                         quantity: HKQuantity(unit: .literUnit(with: .milli), doubleValue: item.ml),
                         start: item.date, end: item.date,
                         metadata: [HKMetadataKeySyncIdentifier: item.id.uuidString,
                                    HKMetadataKeySyncVersion: item.version,
                                    HKMetadataKeyFoodType: manager.drinkName(manager.drink(withID: item.drinkID))])
    }

    private func saveRegistry(_ registry: [String: Int]) {
        defaults.set(HealthReconciler.encodeRegistry(registry), forKey: DeviceOnlyKeys.healthWritten)
    }

    /// « Retirer les données HydroBar de Santé » : toute l'eau écrite par
    /// HydroBar, puis registre et date d'activation effacés, écriture coupée.
    func removeAllFromHealth() async -> Bool {
        guard HealthAccess.isAvailable else { return false }
        pending?.cancel()
        do {
            _ = try await HealthAccess.store.deleteObjects(of: HealthAccess.water,
                                                           predicate: HKQuery.predicateForObjects(from: HKSource.default()))
        } catch {
            Self.logger.error("Retrait de Santé : \(error.localizedDescription, privacy: .public)")
            return false
        }
        defaults.removeObject(forKey: DeviceOnlyKeys.healthWritten)
        defaults.removeObject(forKey: DeviceOnlyKeys.healthActivatedAt)
        defaults.set(false, forKey: DeviceOnlyKeys.healthWriteEnabled)
        return true
    }
}

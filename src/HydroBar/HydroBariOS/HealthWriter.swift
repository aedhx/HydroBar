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

@MainActor
final class HealthWriter {
    static let shared = HealthWriter()

    private let engine = HealthWriteEngine(store: HealthKitSampleStore())
    private var observation: AnyCancellable?
    private var pending: Task<Void, Never>?

    var isEnabled: Bool { engine.isEnabled }

    /// Active l'écriture après autorisation. La date d'activation est celle
    /// de ce moment : les prises notées pendant une coupure ne sont pas
    /// ajoutées au retour.
    func enable() async -> Bool {
        guard await HealthAccess.requestWaterAccess() else { return false }
        engine.activate()
        startObserving()
        await reconcile()
        return true
    }

    /// N'efface rien dans Santé.
    func disable() {
        pending?.cancel()
        engine.deactivate()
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
        guard HealthAccess.isAvailable, HydrationManager.shared.isJournalAvailable else { return }
        await engine.reconcile(deleted: { Set(HydrationManager.shared.log.deletedIDs.keys) }, wanted: { activation, registered in
            HealthReconciler.wanted(from: HydrationManager.shared.log, since: activation, registered: registered)
        })
    }

    /// « Retirer les données HydroBar de Santé » : coupe l'écriture, attend le
    /// passage en cours, supprime toute l'eau écrite par HydroBar, puis
    /// efface registre et date d'activation.
    func removeAllFromHealth() async -> Bool {
        guard HealthAccess.isAvailable else { return false }
        pending?.cancel()
        return await engine.removeAll()
    }
}

/// Le magasin HealthKit : échantillons « Eau » identifiés par leur
/// identifiant et leur version de synchro (Santé remplace l'ancien).
@MainActor
private struct HealthKitSampleStore: HealthSampleStore {
    func save(_ samples: [HealthReconciler.Sample]) async throws {
        let manager = HydrationManager.shared
        try await HealthAccess.store.save(samples.map { item in
            HKQuantitySample(type: HealthAccess.water,
                             quantity: HKQuantity(unit: .literUnit(with: .milli), doubleValue: item.ml),
                             start: item.date, end: item.date,
                             metadata: [HKMetadataKeySyncIdentifier: item.id.uuidString,
                                        HKMetadataKeySyncVersion: item.version,
                                        HKMetadataKeyFoodType: manager.drinkName(manager.drink(withID: item.drinkID))])
        })
    }

    func delete(ids: [UUID]) async throws {
        let predicate = HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncIdentifier,
                                                    allowedValues: ids.map(\.uuidString))
        _ = try await HealthAccess.store.deleteObjects(of: HealthAccess.water, predicate: predicate)
    }

    func deleteAllWritten() async throws {
        _ = try await HealthAccess.store.deleteObjects(of: HealthAccess.water,
                                                       predicate: HKQuery.predicateForObjects(from: HKSource.default()))
    }
}

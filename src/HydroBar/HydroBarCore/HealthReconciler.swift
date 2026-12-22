//
//  HealthReconciler.swift
//  HydroBar
//
//  Santé (spec § 3.3) : on compare ce qui devrait être dans Santé (les
//  prises non supprimées depuis l'activation) à ce que HydroBar y a écrit
//  (registre local UUID → version), au lieu de suivre chaque événement.
//  Pur : l'écriture (HealthKit) est dans HydroBariOS/HealthWriter.
//

import Foundation

enum HealthReconciler {
    struct Sample: Equatable {
        let id: UUID
        let version: Int
        let date: Date
        /// Part comptée, en ml.
        let ml: Double
        let drinkID: String?
    }

    struct Diff: Equatable {
        var toWrite: [Sample]
        var toDelete: [UUID]
        var unchanged: Int
    }

    static let batchSize = 100

    /// Version d'une prise. Une prise ne change ni de quantité ni de date ni
    /// de boisson : seule une restauration la fait renaître, avec un
    /// `restoredAt` plus récent. Santé ne remplace un échantillon de même
    /// identifiant de synchro que par une version **plus grande** : la
    /// version suit donc `restoredAt`, toujours croissante.
    static func version(of event: IntakeEvent) -> Int {
        1 + (event.restoredAt.map { Int($0.timeIntervalSince1970.rounded(.down)) } ?? 0)
    }

    /// Les prises à refléter dans Santé : réelles, avec une part comptée,
    /// datées de l'activation ou après, ou déjà écrites (`registered`, pour
    /// les suivre après une pause : modifiées ou supprimées avec leur prise).
    static func wanted(from log: IntakeLog, since activation: Date, registered: Set<String> = []) -> [Sample] {
        log.events.compactMap { event in
            guard !event.isAggregate, event.hydratedMl > 0,
                  event.date >= activation || registered.contains(event.id.uuidString) else { return nil }
            return Sample(id: event.id, version: version(of: event), date: event.date,
                          ml: event.hydratedMl, drinkID: event.drinkID)
        }
    }

    /// `deleted` : UUID portant une pierre tombale. Une prise simplement
    /// absente (journal perdu, pas encore rendu par iCloud) reste dans Santé.
    static func diff(wanted: [Sample], written: [String: Int], deleted: Set<String>) -> Diff {
        var toWrite: [Sample] = []
        var unchanged = 0
        for sample in wanted {
            if let version = written[sample.id.uuidString], version >= sample.version {
                unchanged += 1
            } else {
                toWrite.append(sample)
            }
        }
        let wantedIDs = Set(wanted.map(\.id.uuidString))
        let toDelete = written.keys.filter { !wantedIDs.contains($0) && deleted.contains($0) }
            .sorted().compactMap(UUID.init(uuidString:))
        return Diff(toWrite: toWrite, toDelete: toDelete, unchanged: unchanged)
    }

    static func batches<Element>(_ items: [Element]) -> [[Element]] {
        stride(from: 0, to: items.count, by: batchSize).map { Array(items[$0..<min($0 + batchSize, items.count)]) }
    }

    static func decodeRegistry(_ raw: String?) -> [String: Int] {
        guard let data = raw?.data(using: .utf8) else { return [:] }
        return (try? JSONDecoder().decode([String: Int].self, from: data)) ?? [:]
    }

    static func encodeRegistry(_ registry: [String: Int]) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(registry)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
    }
}

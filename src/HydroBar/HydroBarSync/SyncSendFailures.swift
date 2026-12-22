//
//  SyncSendFailures.swift
//  HydroBar
//
//  Que faire d'une fiche qu'iCloud n'a pas prise. CKSyncEngine ne réessaie
//  seul que les codes listés dans CKSyncEngine.h ; tout le reste est à la
//  charge de l'app, et ne doit pas se perdre en silence.
//

import CloudKit
import Foundation
import os

enum SyncSendFailure: Equatable {
    /// Passager : la fiche repartira, par le moteur ou par l'app (`engineMayDrop`).
    case engineRetries
    /// Lot trop gros : on le réduit et on renvoie.
    case smallerBatch
    /// iCloud n'en veut pas : gardée ici, dite à l'utilisateur, retentée plus tard.
    case refused

    static func of(_ code: CKError.Code) -> SyncSendFailure {
        switch code {
        case .notAuthenticated, .accountTemporarilyUnavailable, .networkFailure, .networkUnavailable,
             .requestRateLimited, .serviceUnavailable, .zoneBusy, .operationCancelled, .serverResponseLost:
            return .engineRetries
        case .limitExceeded:
            return .smallerBatch
        default:
            return .refused
        }
    }

    /// Passager, mais absent de la liste de CKSyncEngine.h : rien ne dit que
    /// le moteur garde ce qui a échoué. Renvoyer est sans effet s'il l'a
    /// encore, ou si iCloud l'avait enregistré sans pouvoir répondre.
    static func engineMayDrop(_ code: CKError.Code) -> Bool {
        code == .operationCancelled || code == .serverResponseLost
    }
}

/// Fiches par envoi. CKSyncEngine.h : au-delà de 250, `limitExceeded`.
enum BatchSize {
    static let initial = 200
    static let minimum = 25

    /// `nil` : on ne réduit plus.
    static func halved(_ size: Int) -> Int? {
        size > minimum ? max(size / 2, minimum) : nil
    }
}

// MARK: - Dans le coordinateur

extension SyncCoordinator {
    private static let logger = Logger(subsystem: "com.adxcool.HydroBar", category: "sync")

    func sent(saved: [CKRecord], failed: [FailedRecordSave]) {
        for record in saved {
            store.setSystemFields(RecordCodec.systemFields(of: record), forRecordName: record.recordID.recordName)
        }
        store.removeRefused(saved.map(\.recordID.recordName))
        resentOnce.subtract(saved.map(\.recordID.recordName))
        resending.subtract(saved.map(\.recordID.recordName) + failed.map(\.recordID.recordName))
        if !saved.isEmpty { zoneIsThere() }
        var retry: [CKRecord.ID] = []
        var refetch: [CKRecord.ID] = []
        var serverRecords: [CKRecord] = []
        var overQuota: [CKRecord.ID] = []
        var withoutZone: [CKRecord.ID] = []
        var others: [FailedRecordSave] = []
        for failure in failed {
            let name = failure.recordID.recordName
            switch failure.code {
            case .serverRecordChanged:
                // Jamais écrasée : la fiche du serveur passe par `SyncMerge`
                // comme une fiche reçue, et la nôtre ne repart que si elle
                // gagne, sur l'étiquette du serveur.
                guard let server = failure.serverRecord else {
                    // Sans la fiche du serveur, renvoyer tout de suite
                    // échouerait encore (même étiquette) : on récupère d'abord.
                    refetch.append(failure.recordID)
                    continue
                }
                store.setSystemFields(RecordCodec.systemFields(of: server), forRecordName: name)
                serverRecords.append(server)
            case .zoneNotFound:
                store.setSystemFields(nil, forRecordName: name)
                withoutZone.append(failure.recordID)
            case .unknownItem:
                store.setSystemFields(nil, forRecordName: name)
                retry.append(failure.recordID)
            case .quotaExceeded:
                overQuota.append(failure.recordID)
            default:
                others.append(failure)
            }
        }
        store.saveSystemFields()
        retry += toResend(among: others) + toResend(withoutZone: withoutZone)
        if !overQuota.isEmpty {
            // Moteur arrêté : le reste du lot attend avec ces fiches-là.
            hitQuota()
            store.addPendingRecordNames(overQuota.map(\.recordName))
        }
        merge(serverRecords.compactMap(RecordCodec.decode))
        requeue(retry)
        if !refetch.isEmpty { fetchThenResend(refetch) }
    }

    /// Range les échecs sans traitement propre : laissés au moteur, refusés
    /// (gardés dans la liste durable) ou à renvoyer tout de suite.
    private func toResend(among failures: [FailedRecordSave]) -> [CKRecord.ID] {
        var again: [CKRecord.ID] = []
        var tooLarge: [CKRecord.ID] = []
        var refused: [CKRecord.ID] = []
        var dropped: [CKRecord.ID] = []
        for failure in failures {
            switch SyncSendFailure.of(failure.code) {
            case .engineRetries:
                sendFailure = failure.code
                guard SyncSendFailure.engineMayDrop(failure.code) else { continue }
                dropped.append(failure.recordID)
            case .smallerBatch:
                tooLarge.append(failure.recordID)
            case .refused:
                // Le code seulement : un nom de fiche est une donnée de l'utilisateur.
                Self.logger.error("Fiche refusée par iCloud, code \(failure.code.rawValue, privacy: .public)")
                refused.append(failure.recordID)
            }
        }
        // Une réduction par lot refusé, pas une par fiche.
        if !tooLarge.isEmpty {
            if driver.reduceBatchSize() { again += tooLarge } else { refused += tooLarge }
        }
        store.addRefused(refused.map(\.recordName))
        return again + firstTime(dropped)
    }

    /// Tout de suite une fois, puis avec la prochaine récupération : une panne
    /// qui dure ne doit pas tourner en boucle.
    /// - Returns: les fiches à renvoyer tout de suite ; les autres attendent.
    private func firstTime(_ ids: [CKRecord.ID]) -> [CKRecord.ID] {
        let now = ids.filter { resentOnce.insert($0.recordName).inserted }
        store.addPendingRecordNames(Set(ids).subtracting(now).map(\.recordName))
        return now
    }

    // MARK: Zone absente

    /// La zone manque : la créer et renvoyer, sauf si l'on sait déjà qu'iCloud
    /// ne la crée pas. Renvoyer alors échouerait de même, sans fin.
    private func toResend(withoutZone ids: [CKRecord.ID]) -> [CKRecord.ID] {
        guard !ids.isEmpty else { return [] }
        if store.zoneRefused {
            store.addRefused(ids.map(\.recordName))
            return []
        }
        guard let failure = zoneSaveFailure else {
            driver.ensureZone()
            return firstTime(ids)
        }
        // Le moteur réessaie la zone : les fiches partiront avec elle.
        store.addPendingRecordNames(ids.map(\.recordName))
        sendFailure = failure
        if SyncSendFailure.engineMayDrop(failure) { driver.ensureZone() }
        return []
    }

    func zoneSaveDidFail(_ code: CKError.Code) {
        if code == .quotaExceeded { return hitQuota() }
        guard SyncSendFailure.of(code) != .engineRetries else {
            zoneSaveFailure = code
            sendFailure = code
            return
        }
        Self.logger.error("Zone refusée par iCloud, code \(code.rawValue, privacy: .public)")
        zoneSaveFailure = nil
        store.zoneRefused = true
    }

    /// La zone existe, créée, récupérée ou prouvée par une fiche enregistrée :
    /// ce qui l'attendait repart, une fois.
    func zoneIsThere() {
        guard store.zoneRefused || zoneSaveFailure != nil else { return }
        store.zoneRefused = false
        zoneSaveFailure = nil
        enqueueRefused()
        flushWaiting()
    }

    /// Récupère avant de renvoyer : la récupération met à jour les champs
    /// système (et fusionne la version du serveur). Les fiches attendent dans
    /// UserDefaults, elles survivent donc à un arrêt.
    private func fetchThenResend(_ ids: [CKRecord.ID]) {
        store.addPendingRecordNames(ids.map(\.recordName))
        Task { [weak self] in await self?.fetchThenFlushPending() }
    }

    /// Les fiches refusées repartent une fois par demande (démarrage,
    /// « Synchroniser maintenant ») et restent dans la liste jusqu'à ce
    /// qu'iCloud les prenne. La zone est redemandée avec elles : sans elle,
    /// rien ne passerait.
    func resendRefused() {
        let zoneIsMissing = store.zoneRefused || zoneSaveFailure != nil
        if enqueueRefused() || zoneIsMissing { driver.ensureZone() }
    }

    /// Celles dont la donnée n'existe plus sortent de la liste.
    /// - Returns: `false` s'il n'y avait rien à renvoyer.
    @discardableResult
    private func enqueueRefused() -> Bool {
        let overflowed = store.takePendingOverflow()
        if overflowed {
            // Une liste a débordé : tout repart, connu d'iCloud ou non.
            let all = SyncMapper.allRefs(in: host.syncLog, settingKeys: host.settingsSync.storedKeys)
            requeue(all.map(RecordCodec.recordID(for:)))
        }
        let ids = store.refusedRecordNames.map { CKRecord.ID(recordName: $0, zoneID: RecordCodec.zoneID) }
        let gone = Set(ids.filter { makeRecord(for: $0) == nil })
        store.removeRefused(gone.map(\.recordName))
        requeue(ids.filter { !gone.contains($0) })
        return overflowed || gone.count < ids.count
    }

    /// Une fiche refusée ici puis connue du serveur : la fusion a tranché, et
    /// la nôtre repart (`staleRemote`) si elle gagne. Illisible par cette
    /// version, elle n'a rien tranché : le refus reste.
    func forgetRefused(decidedBy records: [SyncRecord]) {
        let refused = Set(store.refusedRecordNames)
        guard !refused.isEmpty else { return }
        let decided = records.filter { record in
            guard refused.contains(record.name) else { return false }
            switch SyncMapper.decode(record) {
            case .newerSchema, .malformed: return false
            default: return true
            }
        }
        store.removeRefused(decided.map(\.name))
    }
}

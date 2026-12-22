//
//  SyncCoordinator+LocalChanges.swift
//  HydroBar
//
//  Ce qui change sur cet appareil et part vers iCloud : prises, objectifs,
//  boissons, réglages. Et la fiche construite au moment de l'envoi.
//

import CloudKit
import Combine
import Foundation

extension SyncCoordinator {
    /// Pour toute la vie du coordinateur : `enqueue(refs:)` écarte ce qui
    /// arrive barrière fermée ou synchro coupée.
    func subscribeToLocalChanges() {
        host.journalChanges
            .sink { [weak self] change in
                Self.onMain { self?.enqueue(change) }
            }
            .store(in: &cancellables)
        host.journalBecameAvailable
            .sink { [weak self] in Self.onMain { self?.journalDidReturn() } }
            .store(in: &cancellables)
        host.settingsSync.onLocalChange = { [weak self] key in
            Self.onMain { self?.enqueue(refs: [.setting(key)]) }
        }
    }

    /// Presque tout arrive du fil principal ; une intention Raccourcis peut
    /// écrire un réglage d'ailleurs.
    nonisolated static func onMain(_ work: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated(work)
        } else {
            Task { @MainActor in work() }
        }
    }

    func enqueue(_ change: HydrationStore.Change) {
        let refs = SyncMapper.refs(for: change, calendar: calendar())
            ?? SyncMapper.allRefs(in: host.syncLog, settingKeys: host.settingsSync.storedKeys)
        enqueue(refs: refs)
    }

    func enqueue(refs: [SyncRecordRef]) {
        guard gate.allowsSync, isEnabled, !refs.isEmpty else { return }
        if driver.isRunning {
            driver.enqueueSaves(refs.map(RecordCodec.recordID(for:)))
        } else if store.firstSyncDone || !store.knownRecordNames.isEmpty {
            store.addPendingRecordNames(refs.map(\.recordName))
        }
        // Rien encore envoyé ni reçu (pas de compte iCloud, par exemple) :
        // rien à noter, la première synchro enverra tout ce qu'iCloud ne
        // connaît pas. Une fiche déjà envoyée, elle, attend dans la file
        // même si la première récupération n'a pas abouti : le filet des
        // fiches inconnues ne la rattraperait pas.
    }

    /// Les fiches dont iCloud n'a pas de champs système : jamais reçues ni
    /// envoyées. Rien d'autre ne part : un démarrage sans changement n'envoie rien.
    func uploadUnknownRecords() {
        let known = store.knownRecordNames
        let refs = SyncMapper.allRefs(in: host.syncLog, settingKeys: host.settingsSync.storedKeys)
            .filter { !known.contains($0.recordName) }
        driver.enqueueSaves(refs.map(RecordCodec.recordID(for:)))
    }

    /// Remet des fiches dans la file du moteur ; moteur arrêté (quota), dans
    /// celle de UserDefaults, envoyée au prochain démarrage.
    func requeue(_ ids: [CKRecord.ID]) {
        guard !ids.isEmpty else { return }
        if driver.isRunning {
            driver.enqueueSaves(ids)
            resending.formUnion(ids.map(\.recordName))
        } else {
            store.addPendingRecordNames(ids.map(\.recordName))
        }
    }

    func makeRecord(for id: CKRecord.ID) -> CKRecord? {
        let log = host.syncLog
        let settings = host.settingsSync
        guard let ref = SyncMapper.ref(forRecordName: id.recordName, in: log, settingKeys: SyncedSettings.keys),
              let record = SyncMapper.record(for: ref, in: log, setting: { settings.syncedValue(forKey: $0) })
        else { return nil }
        let base = store.systemFields(forRecordName: id.recordName).flatMap(RecordCodec.record(fromSystemFields:))
        return RecordCodec.encode(record, onto: base)
    }
}

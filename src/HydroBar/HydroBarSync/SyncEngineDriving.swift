//
//  SyncEngineDriving.swift
//  HydroBar
//
//  Ce que le coordinateur attend du moteur, et son implémentation autour de
//  CKSyncEngine. Les tests remplacent le moteur par un faux (spec § 9).
//

import CloudKit

struct FailedRecordSave {
    let recordID: CKRecord.ID
    let code: CKError.Code
    /// La version du serveur, pour `serverRecordChanged`.
    let serverRecord: CKRecord?
}

/// Pourquoi la zone a disparu du serveur.
enum ZoneDeletionReason: Sendable {
    /// Supprimée par l'app (ou depuis la console) : on la recrée et on renvoie.
    case deleted
    /// L'utilisateur a effacé les données iCloud de l'app dans Réglages.
    case purged
    /// L'utilisateur a réinitialisé ses données chiffrées.
    case encryptedDataReset
}

/// Les événements du moteur, réduits à ce que le coordinateur traite.
enum SyncEngineEvent: @unchecked Sendable {
    case stateUpdate(Data)
    case accountSignedIn(userRecordName: String)
    case accountSignedOut
    case accountSwitched(userRecordName: String)
    case fetchedRecords(modified: [CKRecord], deletedIDs: [CKRecord.ID])
    case zoneDeleted(ZoneDeletionReason)
    case sentRecords(saved: [CKRecord], failed: [FailedRecordSave])
    case willFetch, didFetch, willSend, didSend
    /// Notre zone a été récupérée. Sans cet événement, `didFetch` ne dit pas
    /// si la récupération a réussi : une panne avant d'atteindre la zone ne
    /// s'annonce pas.
    case zoneFetched
    /// La récupération de notre zone a échoué ; `didFetch` suit quand même.
    case zoneFetchFailed(CKError.Code)
    /// Notre zone est créée (ou l'était déjà), ou iCloud ne l'a pas créée.
    case zoneSaved
    case zoneSaveFailed(CKError.Code)
}

/// La base privée peut porter d'autres zones, créées par une version plus
/// récente, et le moteur les récupère toutes : une de leurs fiches passerait
/// ici pour une prise ou un réglage. `nil` : rien de tout cela n'est à nous.
extension SyncEngineEvent {
    static func fetched(modified: [CKRecord], deletedIDs: [CKRecord.ID]) -> SyncEngineEvent? {
        let modified = modified.filter { RecordCodec.isInOurZone($0.recordID) }
        let deletedIDs = deletedIDs.filter(RecordCodec.isInOurZone)
        return modified.isEmpty && deletedIDs.isEmpty ? nil : .fetchedRecords(modified: modified, deletedIDs: deletedIDs)
    }

    static func sent(saved: [CKRecord], failed: [FailedRecordSave]) -> SyncEngineEvent? {
        let saved = saved.filter { RecordCodec.isInOurZone($0.recordID) }
        let failed = failed.filter { RecordCodec.isInOurZone($0.recordID) }
        return saved.isEmpty && failed.isEmpty ? nil : .sentRecords(saved: saved, failed: failed)
    }
}

@MainActor
protocol SyncEngineDriving: AnyObject {
    var onEvent: (@MainActor (SyncEngineEvent) -> Void)? { get set }
    /// Construit la fiche d'un identifiant en attente ; `nil` : elle n'existe
    /// plus ici, elle quitte la file.
    var recordProvider: (@MainActor (CKRecord.ID) -> CKRecord?)? { get set }
    var isRunning: Bool { get }
    func accountStatus() async -> CKAccountStatus
    func start(stateData: Data?)
    func stop()
    func ensureZone()
    func enqueueSaves(_ ids: [CKRecord.ID])
    /// Les fiches de notre zone encore dans la file du moteur.
    var pendingSaves: [CKRecord.ID] { get }
    /// Réduit les prochains lots ; `false` au plancher.
    func reduceBatchSize() -> Bool
    func fetchChanges() async throws
    func sendChanges() async throws
}

@MainActor
final class CloudSyncEngine: SyncEngineDriving {
    var onEvent: (@MainActor (SyncEngineEvent) -> Void)?
    var recordProvider: (@MainActor (CKRecord.ID) -> CKRecord?)?

    /// Fiches par envoi, réduites si iCloud juge un lot trop gros. Chaque
    /// démarrage du moteur repart de la taille normale.
    fileprivate private(set) var batchSize = BatchSize.initial

    private let containerIdentifier: String
    private var engine: CKSyncEngine?
    private var bridge: EngineBridge?
    /// Créé au premier usage seulement : un build sans entitlements iCloud ne
    /// doit jamais y toucher.
    private lazy var container = CKContainer(identifier: containerIdentifier)

    init(containerIdentifier: String) {
        self.containerIdentifier = containerIdentifier
    }

    var isRunning: Bool { engine != nil }

    /// `false` pour un moteur arrêté (ou remplacé) : ses derniers événements
    /// sont ignorés, ils ne doivent rien écrire après un effacement de l'état.
    fileprivate func isCurrent(_ syncEngine: CKSyncEngine) -> Bool {
        engine === syncEngine
    }

    func accountStatus() async -> CKAccountStatus {
        do {
            return try await container.accountStatus()
        } catch {
            return .couldNotDetermine
        }
    }

    func start(stateData: Data?) {
        guard engine == nil else { return }
        batchSize = BatchSize.initial
        let serialization = stateData.flatMap {
            try? JSONDecoder().decode(CKSyncEngine.State.Serialization.self, from: $0)
        }
        let bridge = EngineBridge(owner: self)
        let configuration = CKSyncEngine.Configuration(database: container.privateCloudDatabase,
                                                       stateSerialization: serialization,
                                                       delegate: bridge)
        self.bridge = bridge
        engine = CKSyncEngine(configuration)
    }

    func stop() {
        guard let engine else { return }
        self.engine = nil
        bridge = nil
        Task { await engine.cancelOperations() }
    }

    func ensureZone() {
        engine?.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: RecordCodec.zoneID))])
    }

    func enqueueSaves(_ ids: [CKRecord.ID]) {
        guard !ids.isEmpty else { return }
        engine?.state.add(pendingRecordZoneChanges: ids.map { .saveRecord($0) })
    }

    var pendingSaves: [CKRecord.ID] {
        engine.map { Self.savesToSend($0.state.pendingRecordZoneChanges, scope: .all) } ?? []
    }

    /// Les fiches à construire pour cet envoi. Celles d'une autre zone,
    /// notées par une version plus récente, restent dans l'état du moteur :
    /// les retirer les perdrait, et une fiche à nous peut porter le même nom.
    nonisolated static func savesToSend(_ pending: [CKSyncEngine.PendingRecordZoneChange],
                                        scope: CKSyncEngine.SendChangesOptions.Scope) -> [CKRecord.ID] {
        pending.compactMap { change in
            guard scope.contains(change), case .saveRecord(let id) = change, RecordCodec.isInOurZone(id) else { return nil }
            return id
        }
    }

    func reduceBatchSize() -> Bool {
        guard let smaller = BatchSize.halved(batchSize) else { return false }
        batchSize = smaller
        return true
    }

    func fetchChanges() async throws {
        try await engine?.fetchChanges()
    }

    func sendChanges() async throws {
        try await engine?.sendChanges()
    }
}

/// Le délégué de CKSyncEngine. Le moteur l'appelle hors du fil principal ;
/// il passe tout au propriétaire, sur le fil principal.
private final class EngineBridge: CKSyncEngineDelegate, @unchecked Sendable {
    private weak var owner: CloudSyncEngine?

    init(owner: CloudSyncEngine) {
        self.owner = owner
    }

    func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
        guard let translated = Self.translate(event) else { return }
        let owner = self.owner
        await MainActor.run {
            guard let owner, owner.isCurrent(syncEngine) else { return }
            owner.onEvent?(translated)
        }
    }

    func nextRecordZoneChangeBatch(_ context: CKSyncEngine.SendChangesContext,
                                   syncEngine: CKSyncEngine) async -> CKSyncEngine.RecordZoneChangeBatch? {
        let ids = CloudSyncEngine.savesToSend(syncEngine.state.pendingRecordZoneChanges, scope: context.options.scope)
        guard !ids.isEmpty else { return nil }
        let owner = self.owner
        // Les fiches se construisent sur le fil principal, d'un coup.
        let built: Built? = await MainActor.run {
            guard let owner, owner.isCurrent(syncEngine), let provider = owner.recordProvider else { return nil }
            var result = Built()
            for id in ids where result.records.count < owner.batchSize {
                if let record = provider(id) {
                    result.records.append(record)
                } else {
                    result.missing.append(id)
                }
            }
            return result
        }
        guard let built else { return nil }
        if !built.missing.isEmpty {
            syncEngine.state.remove(pendingRecordZoneChanges: built.missing.map { .saveRecord($0) })
        }
        guard !built.records.isEmpty else { return nil }
        return CKSyncEngine.RecordZoneChangeBatch(recordsToSave: built.records, recordIDsToDelete: [], atomicByZone: false)
    }

    private struct Built: @unchecked Sendable {
        var records: [CKRecord] = []
        var missing: [CKRecord.ID] = []
    }

    private static func zoneSave(in sent: CKSyncEngine.Event.SentDatabaseChanges) -> SyncEngineEvent? {
        if let failure = sent.failedZoneSaves.first(where: { RecordCodec.isOurZone($0.zone.zoneID) }) {
            return .zoneSaveFailed(failure.error.code)
        }
        return sent.savedZones.contains { RecordCodec.isOurZone($0.zoneID) } ? .zoneSaved : nil
    }

    private static func translate(_ event: CKSyncEngine.Event) -> SyncEngineEvent? {
        switch event {
        case .stateUpdate(let update):
            guard let data = try? JSONEncoder().encode(update.stateSerialization) else { return nil }
            return .stateUpdate(data)
        case .accountChange(let change):
            switch change.changeType {
            case .signIn(let currentUser): return .accountSignedIn(userRecordName: currentUser.recordName)
            case .signOut: return .accountSignedOut
            case .switchAccounts(_, let currentUser): return .accountSwitched(userRecordName: currentUser.recordName)
            @unknown default: return nil
            }
        case .fetchedDatabaseChanges(let changes):
            guard let deletion = changes.deletions.first(where: { RecordCodec.isOurZone($0.zoneID) }) else { return nil }
            switch deletion.reason {
            case .deleted: return .zoneDeleted(.deleted)
            case .purged: return .zoneDeleted(.purged)
            case .encryptedDataReset: return .zoneDeleted(.encryptedDataReset)
            // Raison inconnue : on ne renvoie rien, par prudence.
            @unknown default: return .zoneDeleted(.purged)
            }
        case .fetchedRecordZoneChanges(let changes):
            return .fetched(modified: changes.modifications.map(\.record), deletedIDs: changes.deletions.map(\.recordID))
        case .sentRecordZoneChanges(let sent):
            let failed = sent.failedRecordSaves.map {
                FailedRecordSave(recordID: $0.record.recordID, code: $0.error.code, serverRecord: $0.error.serverRecord)
            }
            return .sent(saved: sent.savedRecords, failed: failed)
        case .willFetchChanges: return .willFetch
        case .didFetchChanges: return .didFetch
        case .willSendChanges: return .willSend
        case .didSendChanges: return .didSend
        case .didFetchRecordZoneChanges(let result):
            guard RecordCodec.isOurZone(result.zoneID) else { return nil }
            return result.error.map { .zoneFetchFailed($0.code) } ?? .zoneFetched
        case .sentDatabaseChanges(let sent):
            return zoneSave(in: sent)
        case .willFetchRecordZoneChanges: return nil
        @unknown default: return nil
        }
    }
}

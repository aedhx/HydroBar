//
//  DuoCloud.swift
//  HydroBar
//
//  Les appels CloudKit d'« À deux », un par un et sans décision, comme
//  `SyncEngineDriving` pour le journal. Les tests les remplacent par un
//  serveur en mémoire : les participants d'un `CKShare` et les métadonnées
//  d'une invitation ne se fabriquent pas.
//

import CloudKit

/// Une zone « Duo » : la nôtre (base privée) ou celle où l'on est invité
/// (base partagée).
struct DuoPlace: Equatable, Sendable {
    let role: DuoRole
    let zoneID: CKRecordZone.ID
}

/// La seule place de l'invitation.
enum DuoSeat: Equatable, Sendable {
    /// La zone n'a pas de partage : invitation interrompue avant la fin.
    case missing
    /// Le partage n'a personne d'autre que son propriétaire.
    case vacant
    case waiting(URL?)
    case taken
}

/// Une invitation lue, pas encore acceptée.
struct DuoCard: @unchecked Sendable {
    let zoneID: CKRecordZone.ID
    let isOwn: Bool
    /// `nil` dans les tests.
    var metadata: CKShare.Metadata?
}

protocol DuoCloud: Sendable {
    func places() async throws -> [DuoPlace]
    func records(in place: DuoPlace) async throws -> [CKRecord]
    /// La place de notre invitation.
    func seat() async throws -> DuoSeat
    /// Crée notre zone et son partage d'une seule place.
    func openInvitation() async throws -> URL
    func deleteOwnZone() async throws
    /// Écrit seulement les champs portés par les fiches. Supprimer une fiche
    /// absente n'est pas une erreur.
    func modify(in role: DuoRole, saving: [CKRecord], deleting: [CKRecord.ID]) async throws
    func card(for invitation: DuoInvitation) async throws -> DuoCard
    func accept(_ card: DuoCard) async throws
    func save(_ subscription: CKSubscription, in role: DuoRole) async throws
}

// MARK: - iCloud

struct ContainerDuoCloud: DuoCloud {
    let container: CKContainer

    @MainActor init?(gate: SyncCoordinator.Gate) {
        guard gate.allowsSync else { return nil }
        container = CKContainer(identifier: AppSync.containerIdentifier)
    }

    private func database(of role: DuoRole) -> CKDatabase {
        role == .owner ? container.privateCloudDatabase : container.sharedCloudDatabase
    }

    func places() async throws -> [DuoPlace] {
        let own = try await container.privateCloudDatabase.allRecordZones()
        let joined = try await container.sharedCloudDatabase.allRecordZones()
        return own.filter { $0.zoneID.zoneName == DuoRecordCodec.zoneName }.map { _ in DuoPlace(role: .owner, zoneID: DuoRecordCodec.ownZoneID) }
            + joined.map(\.zoneID).filter { $0.zoneName == DuoRecordCodec.zoneName }.map { DuoPlace(role: .guest, zoneID: $0) }
    }

    /// Tout, à chaque fois : moins de 80 petites fiches, et aucun repère à
    /// garder entre deux lectures.
    func records(in place: DuoPlace) async throws -> [CKRecord] {
        var records: [CKRecord] = []
        var token: CKServerChangeToken?
        var isComplete = false
        while !isComplete {
            let page = try await database(of: place.role).recordZoneChanges(inZoneWith: place.zoneID, since: token)
            records += page.modificationResultsByID.values.compactMap { try? $0.get().record }
            token = page.changeToken
            isComplete = !page.moreComing
        }
        return records
    }

    func seat() async throws -> DuoSeat {
        let record: CKRecord
        do {
            record = try await container.privateCloudDatabase.record(for: DuoRecordCodec.shareID(in: DuoRecordCodec.ownZoneID))
        } catch let error as CKError where error.code == .unknownItem {
            return .missing
        }
        guard let share = record as? CKShare else { throw DuoTransportError.shareUnreadable }
        let guests = share.participants.filter { $0.role != .owner }
        if try DuoRecordCodec.isTaken(guests.map(\.acceptanceStatus)) { return .taken }
        guard let guest = guests.first(where: { $0.acceptanceStatus == .pending }) else { return .vacant }
        return .waiting(Self.oneTimeURL(of: share, for: guest))
    }

    func openInvitation() async throws -> URL {
        let database = container.privateCloudDatabase
        _ = try await database.save(CKRecordZone(zoneID: DuoRecordCodec.ownZoneID))
        let share = CKShare(recordZoneID: DuoRecordCodec.ownZoneID)
        // Le lien seul n'ouvre rien : il faut la place, qui ne sert qu'une fois.
        share.publicPermission = .none
        let seat = CKShare.Participant.oneTimeURLParticipant()
        seat.permission = .readWrite
        share.addParticipant(seat)
        // Le lien n'existe que sur le partage rendu par le serveur.
        guard let saved = try await database.save(share) as? CKShare,
              let guest = saved.participants.first(where: { $0.role != .owner }),
              let url = Self.oneTimeURL(of: saved, for: guest) else { throw DuoTransportError.linkUnavailable }
        return url
    }

    /// `oneTimeURL(for:)` demande iOS 26 et macOS 26 en Swift ; la méthode
    /// Objective-C existe depuis iOS 18 et macOS 15 (CKShare.h).
    private static func oneTimeURL(of share: CKShare, for guest: CKShare.Participant) -> URL? {
        if #available(iOS 26, macOS 26, *) { return share.oneTimeURL(for: guest.participantID) }
        return share.__oneTimeURL(forParticipantID: guest.__participantID)
    }

    func deleteOwnZone() async throws {
        try await container.privateCloudDatabase.deleteRecordZone(withID: DuoRecordCodec.ownZoneID)
    }

    /// Fiche par fiche, et non d'un bloc : une suppression sans objet ne doit
    /// pas faire refuser le reste.
    func modify(in role: DuoRole, saving: [CKRecord], deleting: [CKRecord.ID]) async throws {
        let results = try await database(of: role).modifyRecords(saving: saving, deleting: deleting, savePolicy: .changedKeys, atomically: false)
        for result in results.saveResults.values { _ = try result.get() }
        for result in results.deleteResults.values {
            do {
                try result.get()
            } catch let error as CKError where error.code == .unknownItem {}
        }
    }

    func card(for invitation: DuoInvitation) async throws -> DuoCard {
        let metadata = switch invitation {
        case .link(let url): try await container.shareMetadata(for: url)
        case .opened(let metadata): metadata
        }
        let shareID = metadata.share.recordID
        guard metadata.containerIdentifier == container.containerIdentifier, shareID == DuoRecordCodec.shareID(in: shareID.zoneID),
              shareID.zoneID.zoneName == DuoRecordCodec.zoneName else { throw DuoTransportError.notAnInvitation }
        return DuoCard(zoneID: shareID.zoneID, isOwn: metadata.participantRole == .owner, metadata: metadata)
    }

    func accept(_ card: DuoCard) async throws {
        guard let metadata = card.metadata else { throw DuoTransportError.notAnInvitation }
        _ = try await container.accept(metadata)
    }

    func save(_ subscription: CKSubscription, in role: DuoRole) async throws {
        _ = try await database(of: role).save(subscription)
    }
}

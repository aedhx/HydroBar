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
    /// Où en est le compte de cet appareil avec cette place.
    let status: CKShare.ParticipantAcceptanceStatus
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
    /// Retire la place libre de notre invitation, avant de supprimer la zone :
    /// échoue si quelqu'un vient de la prendre.
    func closeSeat() async throws
    func deleteOwnZone() async throws
    /// Écrit seulement les champs portés par les fiches. Supprimer une fiche
    /// absente n'est pas une erreur.
    func modify(in role: DuoRole, saving: [CKRecord], deleting: [CKRecord.ID]) async throws
    func card(for invitation: DuoInvitation) async throws -> DuoCard
    /// Relit une invitation touchée, que le système a pu garder.
    func reread(_ card: DuoCard) async throws -> DuoCard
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

    /// `nil` : iCloud a répondu, la zone n'a pas de partage.
    private func ownShare() async throws -> CKShare? {
        do {
            let record = try await container.privateCloudDatabase.record(for: DuoRecordCodec.shareID(in: DuoRecordCodec.ownZoneID))
            guard let share = record as? CKShare else { throw DuoTransportError.shareUnreadable }
            return share
        } catch let error as CKError where error.code == .unknownItem {
            return nil
        }
    }

    private static func guests(of share: CKShare) -> [CKShare.Participant] {
        share.participants.filter { $0.role != .owner }
    }

    func seat() async throws -> DuoSeat {
        guard let share = try await ownShare() else { return .missing }
        let guests = Self.guests(of: share)
        if try DuoRecordCodec.isTaken(guests.map(\.acceptanceStatus)) { return .taken }
        guard let guest = guests.first(where: { $0.acceptanceStatus == .pending }) else { return .vacant }
        return .waiting(Self.oneTimeURL(of: share, for: guest))
    }

    func openInvitation() async throws -> URL {
        let database = container.privateCloudDatabase
        // Le partage avant la zone : s'il ne peut pas se faire, rien n'est créé.
        let share = DuoRecordCodec.invitationShare()
        _ = try await database.save(CKRecordZone(zoneID: DuoRecordCodec.ownZoneID))
        // Le lien n'existe que sur le partage rendu par le serveur.
        guard let saved = try await database.save(share) as? CKShare, let guest = Self.guests(of: saved).first,
              let url = Self.oneTimeURL(of: saved, for: guest) else { throw DuoTransportError.linkUnavailable }
        return url
    }

    /// Un partage s'enregistre toujours en `ifServerRecordUnchanged`
    /// (CKModifyRecordsOperation.h) : une entrée depuis la lecture le fait
    /// refuser, et la zone reste.
    func closeSeat() async throws {
        guard let share = try await ownShare() else { return }
        let guests = Self.guests(of: share)
        if try DuoRecordCodec.isTaken(guests.map(\.acceptanceStatus)) { throw DuoTransportError.alreadyTogether }
        guests.forEach(share.removeParticipant)
        _ = try await container.privateCloudDatabase.save(share)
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
        switch invitation {
        case .link(let url): try card(of: await container.shareMetadata(for: url))
        case .opened(let metadata): try card(of: metadata)
        }
    }

    private func card(of metadata: CKShare.Metadata) throws -> DuoCard {
        let shareID = metadata.share.recordID
        guard metadata.containerIdentifier == container.containerIdentifier, shareID == DuoRecordCodec.shareID(in: shareID.zoneID),
              shareID.zoneID.zoneName == DuoRecordCodec.zoneName else { throw DuoTransportError.notAnInvitation }
        return DuoCard(zoneID: shareID.zoneID, isOwn: metadata.participantRole == .owner, status: metadata.participantStatus, metadata: metadata)
    }

    func reread(_ card: DuoCard) async throws -> DuoCard {
        guard let url = card.metadata?.share.url else { throw DuoTransportError.linkNeeded }
        return try self.card(of: await container.shareMetadata(for: url))
    }

    func accept(_ card: DuoCard) async throws {
        guard let metadata = card.metadata else { throw DuoTransportError.notAnInvitation }
        _ = try await container.accept(metadata)
    }

    func save(_ subscription: CKSubscription, in role: DuoRole) async throws {
        _ = try await database(of: role).save(subscription)
    }
}

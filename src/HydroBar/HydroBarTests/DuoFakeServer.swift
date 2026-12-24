//
//  DuoFakeServer.swift
//  HydroBarTests
//
//  « À deux » sans réseau : un iCloud en mémoire, que plusieurs comptes
//  partagent. Chaque compte y passe par le vrai `CloudDuoTransport`.
//

import CloudKit
import Foundation
@testable import HydroBar

final class DuoFakeServer: @unchecked Sendable {
    struct Stored {
        let record: CKRecord
        let created: Date
        var modified: Date
    }

    struct Zone {
        /// `nil` : zone sans partage. Un lien par zone, jamais le même deux fois.
        var link: URL?
        var guest: String?
        var records: [String: Stored] = [:]
    }

    /// Une zone « Duo » par propriétaire.
    var zones: [String: Zone] = [:]
    private var links = 0
    /// L'heure du serveur, une minute de plus à chaque écriture.
    private(set) var now = Date(timeIntervalSince1970: 1_798_000_000)

    func account(_ id: String) -> DuoFakeCloud { DuoFakeCloud(server: self, account: id) }

    fileprivate func tick() -> Date {
        now += 60
        return now
    }

    fileprivate func newLink() -> URL {
        links += 1
        return URL(string: "https://example.com/duo/\(links)")!
    }
}

final class DuoFakeCloud: DuoCloud, @unchecked Sendable {
    /// Les appels qui changent quelque chose, dans l'ordre.
    private(set) var changes: [String] = []
    private(set) var subscriptions: [CKSubscription] = []
    /// Erreur levée à chaque appel de ce nom, tant qu'elle est là.
    var failures: [String: any Error] = [:]
    /// Lancé une fois, juste avant l'appel de ce nom.
    var before: [String: () async throws -> Void] = [:]

    private let server: DuoFakeServer
    private let account: String

    init(server: DuoFakeServer, account: String) {
        self.server = server
        self.account = account
    }

    var transport: CloudDuoTransport { CloudDuoTransport(cloud: self) }

    private func step(_ name: String, isChange: Bool = false) async throws {
        try await before.removeValue(forKey: name)?()
        if let error = failures[name] { throw error }
        if isChange { changes.append(name) }
    }

    private func owner(of zoneID: CKRecordZone.ID) -> String {
        zoneID.ownerName == CKCurrentUserDefaultName ? account : zoneID.ownerName
    }

    /// Dans la base partagée, l'invité seul voit la zone.
    private func zone(_ zoneID: CKRecordZone.ID) throws -> (owner: String, zone: DuoFakeServer.Zone) {
        let owner = owner(of: zoneID)
        guard let zone = server.zones[owner], owner == account || zone.guest == account else { throw CKError(.zoneNotFound) }
        return (owner, zone)
    }

    func places() async throws -> [DuoPlace] {
        try await step("places")
        let own = server.zones[account].map { _ in DuoPlace(role: .owner, zoneID: DuoRecordCodec.ownZoneID) }
        let joined = server.zones.filter { $0.value.guest == account }.keys.sorted()
            .map { DuoPlace(role: .guest, zoneID: CKRecordZone.ID(zoneName: "Duo", ownerName: $0)) }
        return [own].compactMap { $0 } + joined
    }

    func records(in place: DuoPlace) async throws -> [CKRecord] {
        try await step("records")
        return try zone(place.zoneID).zone.records.values.map { DatedRecord($0.record, created: $0.created, modified: $0.modified) }
    }

    func seat() async throws -> DuoSeat {
        try await step("seat")
        let zone = try zone(DuoRecordCodec.ownZoneID).zone
        guard let link = zone.link else { return .missing }
        return zone.guest == nil ? .waiting(link) : .taken
    }

    func openInvitation() async throws -> URL {
        try await step("openInvitation", isChange: true)
        let link = server.newLink()
        server.zones[account] = DuoFakeServer.Zone(link: link)
        return link
    }

    func deleteOwnZone() async throws {
        try await step("deleteOwnZone", isChange: true)
        guard server.zones.removeValue(forKey: account) != nil else { throw CKError(.zoneNotFound) }
    }

    func modify(in role: DuoRole, saving: [CKRecord], deleting: [CKRecord.ID]) async throws {
        try await step("modify", isChange: true)
        for id in deleting {
            let owner = try zone(id.zoneID).owner
            // Supprimer le partage n'en fait sortir que l'invité.
            if role == .guest, id.recordName == CKRecordNameZoneWideShare {
                changes.append("exit")
                server.zones[owner]?.guest = nil
            } else {
                server.zones[owner]?.records[id.recordName] = nil
            }
        }
        // Espace plein : iCloud supprime encore, il n'écrit plus.
        if !saving.isEmpty, let error = failures["save"] { throw error }
        for record in saving {
            let owner = try zone(record.recordID.zoneID).owner
            let now = server.tick()
            var stored = server.zones[owner]?.records[record.recordID.recordName]
                ?? DuoFakeServer.Stored(record: record, created: now, modified: now)
            for key in record.allKeys() where record[key] != nil { stored.record[key] = record[key] }
            if let name = record.encryptedValues["name"] { stored.record.encryptedValues["name"] = name }
            stored.modified = now
            server.zones[owner]?.records[record.recordID.recordName] = stored
        }
    }

    /// Un lien déjà pris, ou dont la zone n'existe plus, n'a plus rien à lire.
    func card(for invitation: DuoInvitation) async throws -> DuoCard {
        try await step("card")
        guard case .link(let url) = invitation, let found = server.zones.first(where: { $0.value.link == url }),
              found.key == account || found.value.guest == nil || found.value.guest == account
        else { throw CKError(.unknownItem) }
        return DuoCard(zoneID: CKRecordZone.ID(zoneName: "Duo", ownerName: found.key), isOwn: found.key == account)
    }

    func accept(_ card: DuoCard) async throws {
        try await step("accept", isChange: true)
        guard let zone = server.zones[card.zoneID.ownerName], zone.guest == nil else { throw CKError(.unknownItem) }
        server.zones[card.zoneID.ownerName]?.guest = account
    }

    func save(_ subscription: CKSubscription, in role: DuoRole) async throws {
        try await step("save", isChange: true)
        subscriptions.append(subscription)
    }
}

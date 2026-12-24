//
//  CloudDuoTransport.swift
//  HydroBar
//
//  « À deux » : l'ordre des appels à iCloud, et ce que veut dire chaque
//  réponse. Une seule place par zone : on ne la remet jamais en jeu, on
//  supprime la zone et l'on en crée une autre. Rien ici ne touche à la zone
//  `HydroBar` ni au moteur du journal.
//

import CloudKit

struct CloudDuoTransport: DuoTransport {
    let cloud: any DuoCloud

    /// `nil` derrière une barrière fermée : `CKContainer` planterait dans une
    /// app non signée.
    @MainActor static func live(gate: SyncCoordinator.Gate = AppSync.gate) -> CloudDuoTransport? {
        ContainerDuoCloud(gate: gate).map(CloudDuoTransport.init)
    }

    // MARK: - Inviter, accepter

    func createInvitation() async throws -> URL {
        if let place = try await place() {
            let (snapshot, seat) = try await readForReplacing(place)
            if snapshot?.isTogether == true { throw DuoTransportError.alreadyTogether }
            // La fiche d'un invité : la place a déjà servi.
            if case .waiting(let link) = seat, snapshot?.linkedAt == nil {
                guard let link else { throw DuoTransportError.linkUnavailable }
                return link
            }
            try await clear(place)
        }
        return try await cloud.openInvitation()
    }

    func accept(_ invitation: DuoInvitation) async throws {
        // Lue avant de toucher à la nôtre : un lien mort ne doit rien coûter.
        let card = try await cloud.card(for: invitation)
        let place = try await place()
        let current = if let place { try await readForReplacing(place).snapshot } else { DuoSnapshot?.none }
        switch DuoReducer.acceptance(isOwnInvitation: card.isOwn, snapshot: current) {
        case .refusedOwnInvitation: throw DuoTransportError.ownInvitation
        case .refusedAlreadyTogether: throw DuoTransportError.alreadyTogether
        case .accept, .acceptAfterDroppingOwn: break
        }
        if let place { try await clear(place) }
        do {
            try await cloud.accept(card)
        } catch let error as CKError where place?.role == .owner && (Self.isGone(error) || error.code == .unknownItem) {
            throw DuoTransportError.bothInvitationsGone
        }
        // L'ancien lien peut rouvrir une zone quittée : sans l'ancien profil,
        // son départ et sa date de début, c'est un nouveau lien.
        try await cloud.modify(in: .guest, saving: [], deleting: [DuoRecordCodec.profileID(of: .guest, in: card.zoneID)])
    }

    // MARK: - Lire

    func snapshot() async throws -> DuoSnapshot? {
        guard let place = try await place() else { return nil }
        do {
            return try await read(place).snapshot
        } catch let error as CKError where Self.isGone(error) {
            // Disparue pendant la lecture ? Seule la liste des zones le dit.
            guard try await self.place() == nil else { throw error }
            return nil
        }
    }

    /// Invité quelque part passe avant sa propre invitation, que l'on supprime
    /// en acceptant.
    private func place() async throws -> DuoPlace? {
        let places = try await cloud.places()
        return places.first { $0.role == .guest } ?? places.first
    }

    /// La place se lit après les fiches : une personne entrée entre les deux
    /// est là sans date de début, ce que `DuoReducer` sait lire.
    private func read(_ place: DuoPlace) async throws -> (snapshot: DuoSnapshot, seat: DuoSeat) {
        let records = try await cloud.records(in: place)
        let seat = place.role == .owner ? try await cloud.seat() : .taken
        // La zone existe encore : ce n'est ni « personne », ni une fin.
        if seat == .missing { throw DuoTransportError.shareUnreadable }
        return (DuoRecordCodec.snapshot(role: place.role, records: records, guestIn: seat == .taken), seat)
    }

    /// Avant de supprimer ou de quitter une zone. Sans partage, personne n'a
    /// pu y entrer : une invitation interrompue ne bloque pas la suite.
    private func readForReplacing(_ place: DuoPlace) async throws -> (snapshot: DuoSnapshot?, seat: DuoSeat) {
        if place.role == .owner, try await cloud.seat() == .missing { return (nil, .missing) }
        return try await read(place)
    }

    // MARK: - Écrire

    func publish(goodDays: Set<String>, removing: Set<String>, name: String) async throws {
        let place = try await linkedPlace()
        let days = goodDays.sorted().map { DuoRecordCodec.day($0, of: place.role, in: place.zoneID) }
        try await cloud.modify(in: place.role,
                               saving: [DuoRecordCodec.profile(name: name, of: place.role, in: place.zoneID)] + days,
                               deleting: removing.sorted().map { DuoRecordCodec.dayID($0, of: place.role, in: place.zoneID) })
    }

    func sendCheers() async throws {
        let place = try await linkedPlace()
        try await cloud.modify(in: place.role, saving: [DuoRecordCodec.cheers(from: place.role, in: place.zoneID)], deleting: [])
    }

    func subscribeToCheers(title: String, body: String) async throws {
        let place = try await linkedPlace()
        try await cloud.save(DuoRecordCodec.cheersSubscription(for: place.role, title: title, body: body), in: place.role)
    }

    private func linkedPlace() async throws -> DuoPlace {
        guard let place = try await place() else { throw DuoTransportError.notLinked }
        return place
    }

    // MARK: - Partir

    func leave() async throws {
        guard let place = try await place() else { return }
        do {
            if place.role == .guest { try await sayGoodbye(in: place) }
        } catch let error as CKError where Self.isGone(error) {
            return
        }
        try await clear(place)
    }

    /// Le « Santé ! » de l'invité reste : le supprimer ferait sonner l'autre.
    private func sayGoodbye(in place: DuoPlace) async throws {
        let days = try await read(place).snapshot.guest.goodDays.sorted()
        do {
            try await cloud.modify(in: .guest, saving: [DuoRecordCodec.departure(of: .guest, in: place.zoneID)],
                                   deleting: days.map { DuoRecordCodec.dayID($0, of: .guest, in: place.zoneID) })
        } catch let error as CKError where error.code == .quotaExceeded {
            // L'espace de l'autre est plein : `left` ne s'écrit pas, on sort
            // quand même. Il verra la place vide.
        }
    }

    /// Supprime notre zone, ou sort de celle de l'autre. Déjà faite : rien.
    private func clear(_ place: DuoPlace) async throws {
        do {
            switch place.role {
            case .owner: try await cloud.deleteOwnZone()
            // « If a participant attempts to delete the share, CloudKit
            // removes the participant » (CKShare.h).
            case .guest: try await cloud.modify(in: .guest, saving: [], deleting: [DuoRecordCodec.shareID(in: place.zoneID)])
            }
        } catch let error as CKError where Self.isGone(error) {}
    }

    private static func isGone(_ error: CKError) -> Bool {
        error.code == .zoneNotFound || error.code == .userDeletedZone
    }
}

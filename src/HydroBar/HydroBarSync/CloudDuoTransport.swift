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
    /// Pour le banc : ce qu'iCloud répond sur une invitation reçue.
    var onStatus: (@MainActor @Sendable (CKShare.ParticipantAcceptanceStatus) -> Void)?

    /// `nil` derrière une barrière fermée : `CKContainer` planterait dans une
    /// app non signée.
    @MainActor static func live(gate: SyncCoordinator.Gate = AppSync.gate) -> CloudDuoTransport? {
        ContainerDuoCloud(gate: gate).map { CloudDuoTransport(cloud: $0) }
    }

    // MARK: - Inviter, accepter

    func createInvitation(name: String) async throws -> URL {
        let link = try await invitationLink()
        // Avant de rendre le lien : qui entre doit pouvoir lire le prénom.
        try await writeProfile(name, in: DuoPlace(role: .owner, zoneID: DuoRecordCodec.ownZoneID))
        return link
    }

    private func invitationLink() async throws -> URL {
        if let place = try await place() {
            let (snapshot, seat) = try await readForReplacing(place)
            if snapshot?.isTogether == true { throw DuoTransportError.alreadyTogether }
            // La fiche d'un invité : la place a déjà servi.
            if case .waiting(let link) = seat, snapshot?.linkedAt == nil {
                guard let link else { throw DuoTransportError.linkUnavailable }
                return link
            }
            try await clear(place, seat: seat)
        }
        return try await cloud.openInvitation()
    }

    func accept(_ invitation: DuoInvitation, name: String) async throws {
        // Lue avant de toucher à la nôtre : un lien mort ne doit rien coûter.
        let card = try await cloud.card(for: invitation)
        await onStatus?(card.status)
        let place = try await place()
        if let place, try await isAlreadyIn(place, card: card, name: name) { return }

        let current: (snapshot: DuoSnapshot?, seat: DuoSeat)? = if let place { try await readForReplacing(place) } else { nil }
        switch DuoReducer.acceptance(isOwnInvitation: card.isOwn, snapshot: current?.snapshot) {
        case .refusedOwnInvitation: throw DuoTransportError.ownInvitation
        case .refusedAlreadyTogether: throw DuoTransportError.alreadyTogether
        case .accept, .acceptAfterDroppingOwn: break
        }
        // `unknown` ne dit pas que la place est prise : iCloud tranchera, si
        // notre invitation n'est pas en jeu.
        let open: Set<CKShare.ParticipantAcceptanceStatus> = Self.isWaiting(current) ? [.pending] : [.pending, .unknown]
        guard open.contains(card.status) else { throw DuoTransportError.invitationUsed }
        if let place, let current {
            if place.role == .owner, case .opened = invitation { try await checkAgain(card, open: open) }
            try await clear(place, seat: current.seat)
        }
        do {
            try await cloud.accept(card)
        } catch let error as CKError where place?.role == .owner && (Self.isGone(error) || error.code == .unknownItem) {
            throw DuoTransportError.bothInvitationsGone
        }
        try await start(in: DuoPlace(role: .guest, zoneID: card.zoneID), name: name)
    }

    /// L'ancien lien peut rouvrir une zone quittée : sans l'ancien profil, son
    /// départ et sa date de début, c'est un nouveau lien.
    private func start(in place: DuoPlace, name: String) async throws {
        try await cloud.modify(in: .guest, saving: [], deleting: [DuoRecordCodec.profileID(of: .guest, in: place.zoneID)])
        try await writeProfile(name, in: place)
    }

    /// Notre invitation, que quelqu'un peut encore accepter.
    private static func isWaiting(_ current: (snapshot: DuoSnapshot?, seat: DuoSeat)?) -> Bool {
        guard let current, case .waiting = current.seat else { return false }
        return current.snapshot?.linkedAt == nil
    }

    /// Acceptée une première fois, réponse perdue, ou lien touché deux fois.
    /// Le profil, écrit ensuite, a pu manquer. Parti sans avoir pu sortir : on
    /// revient, et c'est un nouveau lien.
    private func isAlreadyIn(_ place: DuoPlace, card: DuoCard, name: String) async throws -> Bool {
        guard place.role == .guest, place.zoneID == card.zoneID else { return false }
        let snapshot = try await read(place).snapshot
        if snapshot.guest.left || snapshot.linkedAt == nil { try await start(in: place, name: name) }
        return true
    }

    /// Une invitation touchée a été lue par le système, parfois longtemps
    /// avant. À relire quand l'accepter supprime la nôtre. iCloud peut refuser
    /// cette lecture à qui n'est pas encore entré : on demande alors le lien,
    /// qui se lit toujours.
    private func checkAgain(_ card: DuoCard, open: Set<CKShare.ParticipantAcceptanceStatus>) async throws {
        let refusals: [CKError.Code] = [.unknownItem, .permissionFailure, .participantMayNeedVerification]
        do {
            let status = try await cloud.reread(card).status
            await onStatus?(status)
            guard open.contains(status) else { throw DuoTransportError.invitationUsed }
        } catch let error as CKError where Self.isGone(error) || refusals.contains(error.code) {
            throw DuoTransportError.linkNeeded
        }
    }

    // MARK: - Lire

    func snapshot() async throws -> DuoSnapshot? {
        guard let place = try await place() else { return nil }
        do {
            let (snapshot, seat) = try await read(place)
            // Plus de place, et personne n'est jamais entré : ni attente, ni fin.
            if seat == .vacant, snapshot.linkedAt == nil { throw DuoTransportError.invitationClosed }
            return snapshot
        } catch let error as CKError where Self.isGone(error) {
            // Disparue pendant la lecture ? Seule la liste des zones le dit.
            guard try await self.place() == nil else { throw error }
            return nil
        }
    }

    /// Une seule zone, ou aucune. Deux, c'est une invitation créée d'un
    /// appareil pendant que l'autre acceptait : choisir pourrait publier chez
    /// la mauvaise personne.
    private func place() async throws -> DuoPlace? {
        let places = try await cloud.places()
        guard places.count <= 1 else { throw DuoTransportError.severalLinks }
        return places.first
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

    func publish(goodDays: Set<String>, removing: Set<String>, name: String, linkedAt: Date?) async throws {
        let place = try await linkedPlace()
        // Relu juste avant d'écrire : la zone a pu être refaite, et la place
        // reprise, depuis que ces jours ont été calculés.
        let snapshot = try await read(place).snapshot
        guard snapshot.isTogether, snapshot.linkedAt == linkedAt,
              linkedAt != nil || (goodDays.isEmpty && removing.isEmpty) else { throw DuoTransportError.linkChanged }
        if linkedAt == nil || DuoName.cleaned(snapshot.mine.name) != DuoName.cleaned(name) { try await writeProfile(name, in: place) }
        guard !goodDays.isEmpty || !removing.isEmpty else { return }
        try await cloud.modify(in: place.role,
                               saving: goodDays.sorted().map { DuoRecordCodec.day($0, of: place.role, in: place.zoneID) },
                               deleting: removing.sorted().map { DuoRecordCodec.dayID($0, of: place.role, in: place.zoneID) })
    }

    private func writeProfile(_ name: String, in place: DuoPlace) async throws {
        try await cloud.modify(in: place.role, saving: [DuoRecordCodec.profile(name: name, of: place.role, in: place.zoneID)], deleting: [])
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

    /// Quitte tout ce qui porte notre nom : c'est aussi la sortie quand deux
    /// zones existent à la fois.
    func leave() async throws {
        for place in try await cloud.places() {
            do {
                if place.role == .guest { try await sayGoodbye(in: place) }
            } catch let error as CKError where Self.isGone(error) {
                continue
            }
            try await clear(place)
        }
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
    /// - Parameter seat: notre place, si la zone disparaît au profit d'une
    ///   autre. Libre, elle est d'abord fermée : qui vient d'entrer reste.
    private func clear(_ place: DuoPlace, seat: DuoSeat? = nil) async throws {
        do {
            switch place.role {
            case .owner:
                if case .waiting = seat { try await cloud.closeSeat() }
                try await cloud.deleteOwnZone()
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

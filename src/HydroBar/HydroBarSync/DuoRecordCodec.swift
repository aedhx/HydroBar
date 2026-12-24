//
//  DuoRecordCodec.swift
//  HydroBar
//
//  « À deux » : fiches CloudKit ↔ `DuoSnapshot`. Pur, sans réseau.
//
//  Une fiche par bonne journée, un profil et un « Santé ! » par personne. Le
//  nom d'une fiche dit son auteur. Les dates lues sont celles du serveur.
//

import CloudKit

enum DuoRecordCodec {
    static let zoneName = "Duo"
    /// Notre zone, quand c'est nous qui invitons.
    static let ownZoneID = CKRecordZone.ID(zoneName: zoneName, ownerName: CKCurrentUserDefaultName)

    private static let dayType = "DuoDay"
    private static let profileType = "DuoProfile"
    /// Un type par auteur : un abonnement ne filtre que par type, et chacun ne
    /// veut entendre que l'autre.
    private static func cheersType(of role: DuoRole) -> String {
        role == .owner ? "DuoCheersOwner" : "DuoCheersGuest"
    }

    private static let dayKey = "day"
    private static let nameKey = "name"
    private static let leftKey = "left"

    // MARK: - Identifiants

    static func dayID(_ day: String, of role: DuoRole, in zoneID: CKRecordZone.ID) -> CKRecord.ID {
        CKRecord.ID(recordName: "day-\(role.rawValue)-\(day)", zoneID: zoneID)
    }

    static func profileID(of role: DuoRole, in zoneID: CKRecordZone.ID) -> CKRecord.ID {
        CKRecord.ID(recordName: "profile-\(role.rawValue)", zoneID: zoneID)
    }

    private static func cheersID(of role: DuoRole, in zoneID: CKRecordZone.ID) -> CKRecord.ID {
        CKRecord.ID(recordName: "cheers-\(role.rawValue)", zoneID: zoneID)
    }

    /// Le partage de toute la zone porte un nom fixé par CloudKit.
    static func shareID(in zoneID: CKRecordZone.ID) -> CKRecord.ID {
        CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zoneID)
    }

    // MARK: - Écrire

    static func day(_ day: String, of role: DuoRole, in zoneID: CKRecordZone.ID) -> CKRecord {
        let record = CKRecord(recordType: dayType, recordID: dayID(day, of: role, in: zoneID))
        record[dayKey] = day
        return record
    }

    /// Sans toucher à `left` : republier n'annule pas un départ en cours.
    static func profile(name: String, of role: DuoRole, in zoneID: CKRecordZone.ID) -> CKRecord {
        let record = CKRecord(recordType: profileType, recordID: profileID(of: role, in: zoneID))
        record.encryptedValues[nameKey] = DuoName.cleaned(name) ?? ""
        return record
    }

    static func departure(of role: DuoRole, in zoneID: CKRecordZone.ID) -> CKRecord {
        let record = CKRecord(recordType: profileType, recordID: profileID(of: role, in: zoneID))
        record[leftKey] = 1
        return record
    }

    /// `sentAt` change la fiche, ce qui déclenche la notification ; il n'est
    /// jamais relu, l'horloge de l'appareil peut être fausse.
    static func cheers(from role: DuoRole, in zoneID: CKRecordZone.ID, now: Date = Date()) -> CKRecord {
        let record = CKRecord(recordType: cheersType(of: role), recordID: cheersID(of: role, in: zoneID))
        record["sentAt"] = now
        return record
    }

    // MARK: - Lire

    /// Une fiche inconnue, mal nommée ou incomplète ne compte pas.
    static func snapshot(role: DuoRole, records: [CKRecord], guestIn: Bool) -> DuoSnapshot {
        var snapshot = DuoSnapshot(role: role, guestIn: guestIn)
        snapshot.owner = person(.owner, in: records)
        snapshot.guest = person(.guest, in: records)
        snapshot.linkedAt = records.first { isProfile($0, of: .guest) }?.creationDate
        return snapshot
    }

    private static func person(_ role: DuoRole, in records: [CKRecord]) -> DuoSnapshot.Person {
        var person = DuoSnapshot.Person()
        for record in records {
            let name = record.recordID.recordName
            let zoneID = record.recordID.zoneID
            if record.recordType == dayType, let day = record[dayKey] as? String, name == dayID(day, of: role, in: zoneID).recordName,
               DayKey.date(from: day, calendar: .current) != nil {
                person.goodDays.insert(day)
            } else if isProfile(record, of: role) {
                person.name = record.encryptedValues[nameKey] as? String
                person.left = (record[leftKey] as? NSNumber)?.boolValue ?? false
            } else if record.recordType == cheersType(of: role), name == cheersID(of: role, in: zoneID).recordName {
                person.cheersAt = record.modificationDate
            }
        }
        return person
    }

    private static func isProfile(_ record: CKRecord, of role: DuoRole) -> Bool {
        record.recordType == profileType && record.recordID.recordName == profileID(of: role, in: record.recordID.zoneID).recordName
    }

    // MARK: - Partage

    /// Prêt à enregistrer, avec sa seule place.
    static func invitationShare() -> CKShare {
        let share = emptyShare()
        // Arrête l'app s'il lui manque le droit
        // `icloud-extended-share-access` › `InProcessOneTimeLinks`.
        share.addParticipant(seat())
        return share
    }

    /// Le lien seul n'ouvre rien : il faut la place, qui ne sert qu'une fois.
    static func emptyShare() -> CKShare {
        let share = CKShare(recordZoneID: ownZoneID)
        share.publicPermission = .none
        return share
    }

    static func seat() -> CKShare.Participant {
        let seat = CKShare.Participant.oneTimeURLParticipant()
        seat.permission = .readWrite
        return seat
    }

    /// - Parameter statuses: les participants, sauf le propriétaire.
    static func isTaken(_ statuses: [CKShare.ParticipantAcceptanceStatus]) throws -> Bool {
        if statuses.contains(.accepted) { return true }
        guard statuses.allSatisfy({ $0 == .pending || $0 == .removed }) else { throw DuoTransportError.shareUnreadable }
        return false
    }

    // MARK: - Abonnement

    /// Au « Santé ! » de l'autre. La base partagée n'accepte qu'un abonnement
    /// de base ; chez soi, celui de la zone évite celui du journal, que
    /// `CKSyncEngine` gère seul.
    static func cheersSubscription(for role: DuoRole, title: String, body: String) -> CKSubscription {
        let info = CKSubscription.NotificationInfo()
        info.title = title
        info.alertBody = body
        info.soundName = "default"
        // Avec `content-available`, rien n'arriverait à une app fermée de force.
        info.shouldSendContentAvailable = false

        let subscription: CKSubscription
        switch role {
        case .owner:
            let zone = CKRecordZoneSubscription(zoneID: ownZoneID, subscriptionID: "duo-cheers-private")
            zone.recordType = cheersType(of: .guest)
            subscription = zone
        case .guest:
            let database = CKDatabaseSubscription(subscriptionID: "duo-cheers-shared")
            database.recordType = cheersType(of: .owner)
            subscription = database
        }
        subscription.notificationInfo = info
        return subscription
    }
}

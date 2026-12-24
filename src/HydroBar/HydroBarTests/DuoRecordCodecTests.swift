//
//  DuoRecordCodecTests.swift
//  HydroBarTests
//
//  « À deux » : fiches CloudKit vers `DuoSnapshot` et retour, sans réseau.
//

import CloudKit
import Foundation
import Testing
@testable import HydroBar

/// Une fiche comme le serveur la rend : ses dates viennent de lui.
final class DatedRecord: CKRecord, @unchecked Sendable {
    private var created: Date?
    private var modified: Date?
    override var creationDate: Date? { created }
    override var modificationDate: Date? { modified }

    convenience init(_ record: CKRecord, created: Date?, modified: Date?) {
        self.init(recordType: record.recordType, recordID: record.recordID)
        for key in record.allKeys() where record[key] != nil { self[key] = record[key] }
        for key in record.encryptedValues.allKeys() where record[key] == nil { encryptedValues[key] = record.encryptedValues[key] }
        self.created = created
        self.modified = modified
    }
}

@Suite struct DuoRecordCodecTests {
    private static let zone = CKRecordZone.ID(zoneName: "Duo", ownerName: "_someone")
    private static let linked = Date(timeIntervalSince1970: 1_798_000_000)
    private static let toasted = linked.addingTimeInterval(3_600)

    private func dated(_ record: CKRecord, created: Date? = linked, modified: Date? = toasted) -> CKRecord {
        DatedRecord(record, created: created, modified: modified)
    }

    private func raw(_ type: String, _ name: String, _ fields: [String: CKRecordValue] = [:]) -> CKRecord {
        let record = CKRecord(recordType: type, recordID: CKRecord.ID(recordName: name, zoneID: Self.zone))
        for (key, value) in fields { record[key] = value }
        return dated(record)
    }

    // MARK: - Aller et retour

    @Test func bothPeopleComeBack() {
        let zone = Self.zone
        let records = [DuoRecordCodec.day("2026-12-23", of: .owner, in: zone), DuoRecordCodec.day("2026-12-24", of: .owner, in: zone),
                       DuoRecordCodec.day("2026-12-24", of: .guest, in: zone), DuoRecordCodec.profile(name: "Zoé", of: .owner, in: zone),
                       DuoRecordCodec.profile(name: "Max", of: .guest, in: zone), DuoRecordCodec.cheers(from: .guest, in: zone)].map { dated($0) }
        let snapshot = DuoRecordCodec.snapshot(role: .owner, records: records, guestIn: true)
        #expect(snapshot == DuoSnapshot(role: .owner,
                                        owner: .init(goodDays: ["2026-12-23", "2026-12-24"], name: "Zoé"),
                                        guest: .init(goodDays: ["2026-12-24"], name: "Max", cheersAt: Self.toasted),
                                        guestIn: true, linkedAt: Self.linked))
    }

    @Test func aDepartureIsRead() {
        let snapshot = DuoRecordCodec.snapshot(role: .owner, records: [dated(DuoRecordCodec.departure(of: .guest, in: Self.zone))], guestIn: true)
        #expect(snapshot.guest.left)
        #expect(!snapshot.owner.left)
    }

    // MARK: - Ce qui part

    /// Rien d'autre que le jour, le prénom, le départ et l'heure du « Santé ! ».
    @Test func nothingElseIsWritten() {
        let zone = Self.zone
        #expect(DuoRecordCodec.day("2026-12-24", of: .guest, in: zone).allKeys() == ["day"])
        #expect(DuoRecordCodec.cheers(from: .guest, in: zone).allKeys() == ["sentAt"])
        #expect(DuoRecordCodec.departure(of: .guest, in: zone).allKeys() == ["left"])
        // Le profil ne touche pas à `left` : republier n'annule pas un départ.
        #expect(DuoRecordCodec.profile(name: "Max", of: .guest, in: zone).changedKeys() == ["name"])
    }

    @Test func theNameIsEncryptedAndCleaned() {
        let record = DuoRecordCodec.profile(name: "  Max\n" + String(repeating: "x", count: 40), of: .guest, in: Self.zone)
        #expect(record["name"] == nil)
        #expect((record.encryptedValues["name"] as? String)?.count == 30)
    }

    @Test func recordsAreNamedByAuthor() {
        let zone = Self.zone
        #expect(DuoRecordCodec.day("2026-12-24", of: .guest, in: zone).recordID.recordName == "day-guest-2026-12-24")
        #expect(DuoRecordCodec.profileID(of: .owner, in: zone).recordName == "profile-owner")
        let cheers = DuoRole.allCases.map { DuoRecordCodec.cheers(from: $0, in: zone) }
        #expect(cheers.map(\.recordType) == ["DuoCheersOwner", "DuoCheersGuest"])
        #expect(cheers.map(\.recordID.recordName) == ["cheers-owner", "cheers-guest"])
    }

    // MARK: - Fiches inconnues ou abîmées

    @Test func unknownAndDamagedRecordsAreIgnored() {
        let records = [
            raw("DuoSomethingNew", "day-owner-2026-12-24", ["day": "2026-12-24" as NSString]),
            raw("DuoDay", "day-owner-2026-12-24"),
            raw("DuoDay", "day-owner-2026-12-24", ["day": 20 as NSNumber]),
            // Le nom et le champ se contredisent.
            raw("DuoDay", "day-owner-2026-12-24", ["day": "2026-12-25" as NSString]),
            raw("DuoDay", "day-owner-hier", ["day": "hier" as NSString]),
            raw("DuoDay", "day-someone-2026-12-24", ["day": "2026-12-24" as NSString]),
            raw("DuoProfile", "profile-someone", ["left": 1 as NSNumber]),
            raw("DuoProfile", "profile-owner", ["left": "1" as NSString]),
            // Le « Santé ! » d'une personne dans le type de l'autre.
            raw("DuoCheersOwner", "cheers-guest", ["sentAt": Self.toasted as NSDate]),
            raw("cloudkit.share", "cloudkit.zoneshare"),
        ]
        #expect(DuoRecordCodec.snapshot(role: .guest, records: records, guestIn: true) == DuoSnapshot(role: .guest, guestIn: true))
    }

    @Test func aGoodRecordSurvivesABadNeighbour() {
        let records = [raw("DuoDay", "day-owner-2026-12-24"), dated(DuoRecordCodec.day("2026-12-23", of: .owner, in: Self.zone))]
        #expect(DuoRecordCodec.snapshot(role: .owner, records: records, guestIn: false).owner.goodDays == ["2026-12-23"])
    }

    // MARK: - Dates

    /// L'horloge de l'appareil se trompe d'un an : seule compte la date du serveur.
    @Test func datesComeFromTheServer() {
        let wrongClock = Self.toasted.addingTimeInterval(365 * 86_400)
        let records = [DuoRecordCodec.cheers(from: .owner, in: Self.zone, now: wrongClock), DuoRecordCodec.profile(name: "Max", of: .guest, in: Self.zone)]
        let snapshot = DuoRecordCodec.snapshot(role: .guest, records: records.map { dated($0) }, guestIn: true)
        #expect(snapshot.owner.cheersAt == Self.toasted)
        #expect(snapshot.linkedAt == Self.linked)
        // Pas encore datée par le serveur : aucune date, surtout pas la nôtre.
        #expect(DuoRecordCodec.snapshot(role: .guest, records: records, guestIn: true) == {
            var expected = DuoSnapshot(role: .guest, guestIn: true)
            expected.guest.name = "Max"
            return expected
        }())
    }

    /// Le profil de la personne qui invite existe avant que l'autre n'entre.
    @Test func theOwnerProfileIsNotTheStart() {
        let records = [dated(DuoRecordCodec.profile(name: "Zoé", of: .owner, in: Self.zone))]
        #expect(DuoRecordCodec.snapshot(role: .owner, records: records, guestIn: false).linkedAt == nil)
    }

    // MARK: - Place

    @Test func theSeatIsTakenOnceAccepted() throws {
        #expect(try DuoRecordCodec.isTaken([.accepted]))
        #expect(try DuoRecordCodec.isTaken([.removed, .accepted]))
        #expect(try !DuoRecordCodec.isTaken([.pending]))
        #expect(try !DuoRecordCodec.isTaken([.removed]))
        #expect(try !DuoRecordCodec.isTaken([]))
    }

    /// On ne sait pas : ce n'est pas « personne ».
    @Test func anUnknownStatusIsAnError() {
        #expect(throws: DuoTransportError.shareUnreadable) { try DuoRecordCodec.isTaken([.unknown]) }
    }

    // MARK: - Abonnements

    /// Chacun s'abonne au type de l'autre, donc jamais au sien ni aux jours.
    @Test func eachSideWatchesTheOther() throws {
        let owner = try #require(DuoRecordCodec.cheersSubscription(for: .owner, title: "T", body: "B") as? CKRecordZoneSubscription)
        #expect(owner.recordType == "DuoCheersGuest")
        #expect(owner.zoneID == DuoRecordCodec.ownZoneID)
        // La base partagée n'accepte que ce type d'abonnement.
        let guest = try #require(DuoRecordCodec.cheersSubscription(for: .guest, title: "T", body: "B") as? CKDatabaseSubscription)
        #expect(guest.recordType == "DuoCheersOwner")
        #expect(owner.subscriptionID != guest.subscriptionID)
    }

    /// Une notification visible, qui ne demande pas à réveiller l'app : sinon
    /// elle n'arriverait pas à une app fermée de force.
    @Test(arguments: DuoRole.allCases) func theAlertIsVisible(role: DuoRole) throws {
        let info = try #require(DuoRecordCodec.cheersSubscription(for: role, title: "T", body: "B").notificationInfo)
        #expect(info.title == "T")
        #expect(info.alertBody == "B")
        #expect(info.soundName == "default")
        #expect(!info.shouldSendContentAvailable)
        #expect(!info.shouldBadge)
    }
}

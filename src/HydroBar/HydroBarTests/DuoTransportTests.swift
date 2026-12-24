//
//  DuoTransportTests.swift
//  HydroBarTests
//
//  « À deux » : inviter, accepter, lire, partir. Deux comptes sur un iCloud
//  en mémoire (`DuoFakeServer`).
//

import CloudKit
import Foundation
import Testing
@testable import HydroBar

private let day = "2026-12-24"

@Suite struct DuoTransportTests {
    // MARK: - Inviter et accepter

    @Test func twoPeopleSeeTheSameZone() async throws {
        let pair = DuoPair()
        try await pair.link()
        try await pair.publish([day], by: pair.zoe, name: "Zoé")
        try await pair.max.transport.sendCheers()

        let zoe = try #require(try await pair.zoe.transport.snapshot())
        let max = try #require(try await pair.max.transport.snapshot())
        #expect(zoe.role == .owner && max.role == .guest)
        #expect(zoe.isTogether && max.isTogether)
        #expect(zoe.owner == max.owner && zoe.guest == max.guest)
        #expect(zoe.mine.goodDays == [day])
        #expect(zoe.theirs.name == "Max" && max.theirs.name == "Zoé")
        #expect(zoe.theirs.cheersAt == pair.server.now)
        #expect(zoe.linkedAt != nil && zoe.linkedAt == max.linkedAt)
    }

    @Test func anInvitationWaitsWithTheSameLink() async throws {
        let pair = DuoPair()
        let first = try await pair.zoe.transport.createInvitation(name: "Zoé")
        #expect(try await pair.zoe.transport.createInvitation(name: "Zoé") == first)
        #expect(try await pair.zoe.transport.snapshot() == DuoSnapshot(role: .owner, owner: .init(name: "Zoé")))
        #expect(pair.zoe.changes == ["openInvitation", "modify", "modify"])
    }

    @Test func noSecondInvitationWhileTogether() async throws {
        let pair = DuoPair()
        try await pair.link()
        await #expect(throws: DuoTransportError.alreadyTogether) { try await pair.zoe.transport.createInvitation(name: "Zoé") }
        await #expect(throws: DuoTransportError.alreadyTogether) { try await pair.max.transport.createInvitation(name: "Max") }
        #expect(try await pair.zoe.transport.snapshot()?.isTogether == true)
    }

    @Test func aThirdPersonIsRefused() async throws {
        let pair = DuoPair()
        let url = try await pair.link()
        await #expect(throws: CKError.self) { try await pair.server.account("lea").transport.accept(.link(url), name: "Léa") }
        #expect(pair.server.zones["zoe"]?.guest == "max")
    }

    @Test func myOwnInvitationIsRefusedAndKept() async throws {
        let pair = DuoPair()
        let url = try await pair.zoe.transport.createInvitation(name: "Zoé")
        await #expect(throws: DuoTransportError.ownInvitation) { try await pair.zoe.transport.accept(.link(url), name: "Zoé") }
        #expect(pair.server.zones["zoe"]?.link == url)
    }

    @Test func anotherInvitationIsRefusedWhileTogether() async throws {
        let pair = DuoPair()
        try await pair.link()
        let other = try await pair.server.account("lea").transport.createInvitation(name: "Léa")
        await #expect(throws: DuoTransportError.alreadyTogether) { try await pair.zoe.transport.accept(.link(other), name: "Zoé") }
        await #expect(throws: DuoTransportError.alreadyTogether) { try await pair.max.transport.accept(.link(other), name: "Max") }
        #expect(try await pair.zoe.transport.snapshot()?.isTogether == true)
    }

    // MARK: - Invitations croisées

    @Test func acceptingDropsMyOwnPendingInvitation() async throws {
        let pair = DuoPair()
        _ = try await pair.max.transport.createInvitation(name: "Max")
        try await pair.link()
        #expect(pair.server.zones["max"] == nil)
        #expect(try await pair.max.transport.snapshot()?.role == .guest)
    }

    /// Un lien mort ne coûte pas l'invitation déjà envoyée.
    @Test func aDeadLinkKeepsMyInvitation() async throws {
        let pair = DuoPair()
        let mine = try await pair.zoe.transport.createInvitation(name: "Zoé")
        await #expect(throws: CKError.self) { try await pair.zoe.transport.accept(.link(URL(string: "https://example.com/gone")!), name: "Zoé") }
        #expect(pair.server.zones["zoe"]?.link == mine)
    }

    /// Notre place ne se lit pas : quelqu'un y est peut-être.
    @Test func anUnreadableSeatDeletesNothing() async throws {
        let pair = DuoPair()
        _ = try await pair.zoe.transport.createInvitation(name: "Zoé")
        let other = try await pair.max.transport.createInvitation(name: "Max")
        pair.zoe.failures["seat"] = DuoTransportError.shareUnreadable
        await #expect(throws: DuoTransportError.shareUnreadable) { try await pair.zoe.transport.accept(.link(other), name: "Zoé") }
        await #expect(throws: DuoTransportError.shareUnreadable) { try await pair.zoe.transport.createInvitation(name: "Zoé") }
        #expect(pair.server.zones["zoe"] != nil)
    }

    /// Chacun touche le lien de l'autre au même instant : les deux invitations
    /// sont lues avant que l'une ou l'autre ne disparaisse.
    @Test func simultaneousAcceptancesSayStartAgain() async throws {
        let pair = DuoPair()
        let fromZoe = try await pair.zoe.transport.createInvitation(name: "Zoé")
        let fromMax = try await pair.max.transport.createInvitation(name: "Max")
        pair.max.before["closeSeat"] = {
            await #expect(throws: DuoTransportError.bothInvitationsGone) { try await pair.zoe.transport.accept(.link(fromMax), name: "Zoé") }
        }
        pair.zoe.before["accept"] = { pair.server.zones["max"] = nil }
        await #expect(throws: DuoTransportError.bothInvitationsGone) { try await pair.max.transport.accept(.link(fromZoe), name: "Max") }
        #expect(pair.server.zones.isEmpty)
        // Et l'on peut recommencer.
        try await pair.link()
        #expect(try await pair.zoe.transport.snapshot()?.isTogether == true)
    }

    /// Une panne pendant l'acceptation n'est pas une double disparition.
    @Test func aNetworkErrorWhileAcceptingStaysOne() async throws {
        let pair = DuoPair()
        _ = try await pair.max.transport.createInvitation(name: "Max")
        let url = try await pair.zoe.transport.createInvitation(name: "Zoé")
        pair.max.failures["accept"] = CKError(.networkFailure)
        await #expect(throws: CKError.self) { try await pair.max.transport.accept(.link(url), name: "Max") }
        pair.max.failures = [:]
        try await pair.max.transport.accept(.link(url), name: "Max")
        #expect(pair.server.zones["zoe"]?.guest == "max")
    }

    // MARK: - Invitation interrompue

    /// La zone est créée, son partage non : l'app a été fermée entre les deux.
    @Test func aHalfMadeInvitationIsAnErrorThenRepaired() async throws {
        let pair = DuoPair()
        pair.server.zones["zoe"] = .init()
        await #expect(throws: DuoTransportError.shareUnreadable) { try await pair.zoe.transport.snapshot() }
        _ = try await pair.zoe.transport.createInvitation(name: "Zoé")
        #expect(pair.zoe.changes == ["deleteOwnZone", "openInvitation", "modify"])
    }

    @Test func aHalfMadeInvitationDoesNotBlockAccepting() async throws {
        let pair = DuoPair()
        pair.server.zones["max"] = .init()
        try await pair.link()
        #expect(pair.server.zones["max"] == nil)
    }

    // MARK: - Zone absente ou panne

    @Test func noZoneIsAnAnswer() async throws {
        #expect(try await DuoPair().zoe.transport.snapshot() == nil)
    }

    @Test(arguments: ["places", "records", "seat"]) func aFailureIsNotAnAbsence(step: String) async throws {
        let pair = DuoPair()
        try await pair.link()
        pair.zoe.failures[step] = CKError(.networkFailure)
        await #expect(throws: CKError.self) { try await pair.zoe.transport.snapshot() }
    }

    /// Supprimée entre la liste des zones et la lecture.
    @Test func aZoneGoneWhileReadingIsAnAbsence() async throws {
        let pair = DuoPair()
        try await pair.link()
        pair.max.before["records"] = { try await pair.zoe.transport.leave() }
        #expect(try await pair.max.transport.snapshot() == nil)
    }

    /// iCloud se contredit : la zone est dans la liste. On ne conclut rien.
    @Test func aListedZoneThatCannotBeReadIsAnError() async throws {
        let pair = DuoPair()
        try await pair.link()
        pair.max.failures["records"] = CKError(.zoneNotFound)
        await #expect(throws: CKError.self) { try await pair.max.transport.snapshot() }
    }

    // MARK: - Partir

    @Test func theOwnerLeavingTakesTheZoneAway() async throws {
        let pair = DuoPair()
        let old = try await pair.link()
        try await pair.zoe.transport.leave()
        #expect(try await pair.max.transport.snapshot() == nil)
        // Une nouvelle invitation est une autre zone : l'ancien lien n'y mène pas.
        let new = try await pair.zoe.transport.createInvitation(name: "Zoé")
        #expect(new != old)
        await #expect(throws: CKError.self) { try await pair.max.transport.accept(.link(old), name: "Max") }
        #expect(try await pair.zoe.transport.snapshot() == DuoSnapshot(role: .owner, owner: .init(name: "Zoé")))
    }

    @Test func theGuestLeavesAWordAndNoDay() async throws {
        let pair = DuoPair()
        try await pair.link()
        try await pair.publish([day], by: pair.zoe, name: "Zoé")
        try await pair.publish([day], by: pair.max, name: "Max")
        try await pair.max.transport.sendCheers()
        try await pair.max.transport.leave()

        let zoe = try #require(try await pair.zoe.transport.snapshot())
        #expect(zoe.guest.left && !zoe.guestIn)
        #expect(zoe.guest.goodDays.isEmpty && zoe.owner.goodDays == [day])
        // Supprimer cette fiche ferait sonner un dernier « Santé ! ».
        #expect(zoe.guest.cheersAt != nil)
        #expect(try await pair.max.transport.snapshot() == nil)
        #expect(pair.max.changes.suffix(3) == ["modify", "modify", "exit"])
    }

    /// Partie dite, sortie ratée : rien n'est perdu, on recommence.
    @Test func leavingFailsLoudlyOffline() async throws {
        let pair = DuoPair()
        try await pair.link()
        pair.max.failures["modify"] = CKError(.networkFailure)
        await #expect(throws: CKError.self) { try await pair.max.transport.leave() }
        #expect(pair.server.zones["zoe"]?.guest == "max")
        pair.max.failures = [:]
        try await pair.max.transport.leave()
        #expect(pair.server.zones["zoe"]?.guest == nil)
    }

    /// L'espace iCloud de l'autre est plein : on part quand même.
    @Test func aFullStorageDoesNotHoldTheGuest() async throws {
        let pair = DuoPair()
        try await pair.link()
        try await pair.publish([day], by: pair.max, name: "Max")
        pair.max.failures["save"] = CKError(.quotaExceeded)
        try await pair.max.transport.leave()
        #expect(pair.server.zones["zoe"]?.guest == nil)
        #expect(try await pair.zoe.transport.snapshot()?.guest.goodDays == [])
    }

    @Test func leavingTwiceOrWithoutALinkIsDone() async throws {
        let pair = DuoPair()
        try await pair.zoe.transport.leave()
        try await pair.link()
        pair.zoe.before["deleteOwnZone"] = { pair.server.zones = [:] }
        try await pair.zoe.transport.leave()
        #expect(try await pair.zoe.transport.snapshot() == nil)
    }

    /// Sorti, l'invité a libéré la place : une nouvelle invitation refait la zone.
    @Test func aVacatedSeatIsNeverOfferedAgain() async throws {
        let pair = DuoPair()
        let old = try await pair.link()
        try await pair.max.transport.leave()
        #expect(try await pair.zoe.transport.createInvitation(name: "Zoé") != old)
        #expect(pair.server.zones["zoe"]?.records.keys.sorted() == ["profile-owner"])
    }

    /// Personne n'a écrit `left`, mais la fiche de l'invité dit qu'il est passé.
    @Test func aSeatLeftWithoutAWordIsNeverOfferedAgain() async throws {
        let pair = DuoPair()
        let old = try await pair.link()
        pair.server.zones["zoe"]?.guest = nil
        #expect(try await pair.zoe.transport.createInvitation(name: "Zoé") != old)
    }

    /// iCloud peut laisser l'ancien lien rouvrir la zone quittée : c'est un
    /// nouveau début, pas la suite de l'ancien.
    @Test func comingBackIsANewStart() async throws {
        let pair = DuoPair()
        let url = try await pair.link()
        let before = try #require(try await pair.max.transport.snapshot()?.linkedAt)
        try await pair.max.transport.leave()
        try await pair.max.transport.accept(.link(url), name: "Max")
        let after = try #require(try await pair.max.transport.snapshot())
        #expect(after.isTogether)
        #expect(try #require(after.linkedAt) > before)
    }

    /// Départ dit mais sortie ratée : la suite commence par finir de sortir.
    @Test func aHalfDoneDepartureIsFinishedFirst() async throws {
        let pair = DuoPair()
        try await pair.link()
        let zone = CKRecordZone.ID(zoneName: "Duo", ownerName: "zoe")
        try await pair.max.modify(in: .guest, saving: [DuoRecordCodec.departure(of: .guest, in: zone)], deleting: [])
        _ = try await pair.max.transport.createInvitation(name: "Max")
        #expect(pair.server.zones["zoe"]?.guest == nil)
        #expect(try await pair.max.transport.snapshot() == DuoSnapshot(role: .owner, owner: .init(name: "Max")))
    }

    // MARK: - Écrire

    @Test func onlyMyDaysAreWrittenAndRemoved() async throws {
        let pair = DuoPair()
        try await pair.link()
        try await pair.publish([day], by: pair.zoe, name: "Zoé")
        try await pair.publish([day, "2026-12-25"], by: pair.max, name: "Max")
        try await pair.publish([], removing: [day], by: pair.max, name: "Max")
        let snapshot = try #require(try await pair.max.transport.snapshot())
        #expect(snapshot.guest.goodDays == ["2026-12-25"])
        #expect(snapshot.owner.goodDays == [day])
    }

    /// Un autre de mes appareils est en train de partir.
    @Test func nothingIsPublishedDuringADeparture() async throws {
        let pair = DuoPair()
        try await pair.link()
        let zone = CKRecordZone.ID(zoneName: "Duo", ownerName: "zoe")
        try await pair.max.modify(in: .guest, saving: [DuoRecordCodec.departure(of: .guest, in: zone)], deleting: [])
        await #expect(throws: DuoTransportError.linkChanged) { try await pair.publish([day], by: pair.max, name: "Max") }
        let guest = try #require(try await pair.zoe.transport.snapshot()?.guest)
        #expect(guest.left && guest.goodDays.isEmpty)
    }

    /// Les jours ont été calculés pour Max ; entre-temps, un autre appareil de
    /// Zoé l'a retiré et Léa est entrée.
    @Test func oldDaysNeverReachANewPerson() async throws {
        let pair = DuoPair()
        try await pair.link()
        let withMax = try #require(try await pair.zoe.transport.snapshot()?.linkedAt)
        try await pair.zoe.transport.leave()
        let url = try await pair.zoe.transport.createInvitation(name: "Zoé")
        for _ in 0..<2 {
            await #expect(throws: DuoTransportError.linkChanged) {
                try await pair.zoe.transport.publish(goodDays: [day], removing: [], name: "Zoé", linkedAt: withMax)
            }
            // Au second tour, la place est prise.
            try? await pair.server.account("lea").transport.accept(.link(url), name: "Léa")
        }
        #expect(try await pair.zoe.transport.snapshot()?.owner.goodDays == [])
    }

    /// Le profil de l'invité manque : le prénom part, jamais un jour.
    @Test func withoutAStartOnlyTheNameIsWritten() async throws {
        let pair = DuoPair()
        try await pair.link()
        pair.server.zones["zoe"]?.records["profile-guest"] = nil
        await #expect(throws: DuoTransportError.linkChanged) {
            try await pair.max.transport.publish(goodDays: [day], removing: [], name: "Max", linkedAt: nil)
        }
        try await pair.max.transport.publish(goodDays: [], removing: [], name: "Max", linkedAt: nil)
        #expect(try await pair.max.transport.snapshot()?.linkedAt != nil)
    }

    @Test func nothingIsWrittenWithoutAZone() async throws {
        let cloud = DuoPair().zoe
        await #expect(throws: DuoTransportError.notLinked) { try await cloud.transport.publish(goodDays: [day], removing: [], name: "Zoé", linkedAt: nil) }
        await #expect(throws: DuoTransportError.notLinked) { try await cloud.transport.sendCheers() }
        await #expect(throws: DuoTransportError.notLinked) { try await cloud.transport.subscribeToCheers(title: "T", body: "B") }
        #expect(cloud.changes.isEmpty)
    }

    @Test func eachSideSubscribesToTheOther() async throws {
        let pair = DuoPair()
        try await pair.link()
        try await pair.zoe.transport.subscribeToCheers(title: "T", body: "B")
        try await pair.max.transport.subscribeToCheers(title: "T", body: "B")
        #expect(pair.zoe.subscriptions.map(\.subscriptionType) == [.recordZone])
        #expect(pair.max.subscriptions.map(\.subscriptionType) == [.database])
    }

    // MARK: - Barrière

    /// Sans entitlement, `CKContainer` ferait planter l'app.
    @MainActor @Test func aClosedGateGivesNoTransport() {
        #expect(CloudDuoTransport.live(gate: .init(cloudKitAvailable: false, forcedOff: false, entitlementUnlocked: true)) == nil)
        #expect(CloudDuoTransport.live(gate: .init(cloudKitAvailable: true, forcedOff: true, entitlementUnlocked: true)) == nil)
        // Les tests ferment la vraie.
        #expect(CloudDuoTransport.live() == nil)
    }
}

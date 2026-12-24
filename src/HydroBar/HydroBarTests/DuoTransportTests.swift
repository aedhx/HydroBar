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

/// Zoé invite, Max accepte.
private struct Pair {
    let server = DuoFakeServer()
    let zoe: DuoFakeCloud
    let max: DuoFakeCloud

    init() {
        zoe = server.account("zoe")
        max = server.account("max")
    }

    @discardableResult func link() async throws -> URL {
        let url = try await zoe.transport.createInvitation()
        try await zoe.transport.publish(goodDays: [], removing: [], name: "Zoé")
        try await max.transport.accept(.link(url))
        try await max.transport.publish(goodDays: [], removing: [], name: "Max")
        return url
    }
}

@Suite struct DuoTransportTests {
    // MARK: - Inviter et accepter

    @Test func twoPeopleSeeTheSameZone() async throws {
        let pair = Pair()
        try await pair.link()
        try await pair.zoe.transport.publish(goodDays: [day], removing: [], name: "Zoé")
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
        let pair = Pair()
        let first = try await pair.zoe.transport.createInvitation()
        #expect(try await pair.zoe.transport.createInvitation() == first)
        #expect(try await pair.zoe.transport.snapshot() == DuoSnapshot(role: .owner))
        #expect(pair.zoe.changes == ["openInvitation"])
    }

    @Test func noSecondInvitationWhileTogether() async throws {
        let pair = Pair()
        try await pair.link()
        await #expect(throws: DuoTransportError.alreadyTogether) { try await pair.zoe.transport.createInvitation() }
        await #expect(throws: DuoTransportError.alreadyTogether) { try await pair.max.transport.createInvitation() }
        #expect(try await pair.zoe.transport.snapshot()?.isTogether == true)
    }

    @Test func aThirdPersonIsRefused() async throws {
        let pair = Pair()
        let url = try await pair.link()
        await #expect(throws: CKError.self) { try await pair.server.account("lea").transport.accept(.link(url)) }
        #expect(pair.server.zones["zoe"]?.guest == "max")
    }

    @Test func myOwnInvitationIsRefusedAndKept() async throws {
        let pair = Pair()
        let url = try await pair.zoe.transport.createInvitation()
        await #expect(throws: DuoTransportError.ownInvitation) { try await pair.zoe.transport.accept(.link(url)) }
        #expect(pair.server.zones["zoe"]?.link == url)
    }

    @Test func anotherInvitationIsRefusedWhileTogether() async throws {
        let pair = Pair()
        try await pair.link()
        let other = try await pair.server.account("lea").transport.createInvitation()
        await #expect(throws: DuoTransportError.alreadyTogether) { try await pair.zoe.transport.accept(.link(other)) }
        await #expect(throws: DuoTransportError.alreadyTogether) { try await pair.max.transport.accept(.link(other)) }
        #expect(try await pair.zoe.transport.snapshot()?.isTogether == true)
    }

    // MARK: - Invitations croisées

    @Test func acceptingDropsMyOwnPendingInvitation() async throws {
        let pair = Pair()
        _ = try await pair.max.transport.createInvitation()
        try await pair.link()
        #expect(pair.server.zones["max"] == nil)
        #expect(try await pair.max.transport.snapshot()?.role == .guest)
    }

    /// Un lien mort ne coûte pas l'invitation déjà envoyée.
    @Test func aDeadLinkKeepsMyInvitation() async throws {
        let pair = Pair()
        let mine = try await pair.zoe.transport.createInvitation()
        await #expect(throws: CKError.self) { try await pair.zoe.transport.accept(.link(URL(string: "https://example.com/gone")!)) }
        #expect(pair.server.zones["zoe"]?.link == mine)
    }

    /// Notre place ne se lit pas : quelqu'un y est peut-être.
    @Test func anUnreadableSeatDeletesNothing() async throws {
        let pair = Pair()
        _ = try await pair.zoe.transport.createInvitation()
        let other = try await pair.max.transport.createInvitation()
        pair.zoe.failures["seat"] = DuoTransportError.shareUnreadable
        await #expect(throws: DuoTransportError.shareUnreadable) { try await pair.zoe.transport.accept(.link(other)) }
        await #expect(throws: DuoTransportError.shareUnreadable) { try await pair.zoe.transport.createInvitation() }
        #expect(pair.server.zones["zoe"] != nil)
    }

    /// Chacun touche le lien de l'autre au même instant : les deux invitations
    /// sont lues avant que l'une ou l'autre ne disparaisse.
    @Test func simultaneousAcceptancesSayStartAgain() async throws {
        let pair = Pair()
        let fromZoe = try await pair.zoe.transport.createInvitation()
        let fromMax = try await pair.max.transport.createInvitation()
        pair.max.before["deleteOwnZone"] = {
            await #expect(throws: DuoTransportError.bothInvitationsGone) { try await pair.zoe.transport.accept(.link(fromMax)) }
        }
        pair.zoe.before["accept"] = { pair.server.zones["max"] = nil }
        await #expect(throws: DuoTransportError.bothInvitationsGone) { try await pair.max.transport.accept(.link(fromZoe)) }
        #expect(pair.server.zones.isEmpty)
        // Et l'on peut recommencer.
        try await pair.link()
        #expect(try await pair.zoe.transport.snapshot()?.isTogether == true)
    }

    /// Une panne pendant l'acceptation n'est pas une double disparition.
    @Test func aNetworkErrorWhileAcceptingStaysOne() async throws {
        let pair = Pair()
        _ = try await pair.max.transport.createInvitation()
        let url = try await pair.zoe.transport.createInvitation()
        pair.max.failures["accept"] = CKError(.networkFailure)
        await #expect(throws: CKError.self) { try await pair.max.transport.accept(.link(url)) }
        pair.max.failures = [:]
        try await pair.max.transport.accept(.link(url))
        #expect(pair.server.zones["zoe"]?.guest == "max")
    }

    // MARK: - Invitation interrompue

    /// La zone est créée, son partage non : l'app a été fermée entre les deux.
    @Test func aHalfMadeInvitationIsAnErrorThenRepaired() async throws {
        let pair = Pair()
        pair.server.zones["zoe"] = .init()
        await #expect(throws: DuoTransportError.shareUnreadable) { try await pair.zoe.transport.snapshot() }
        _ = try await pair.zoe.transport.createInvitation()
        #expect(pair.zoe.changes == ["deleteOwnZone", "openInvitation"])
    }

    @Test func aHalfMadeInvitationDoesNotBlockAccepting() async throws {
        let pair = Pair()
        pair.server.zones["max"] = .init()
        try await pair.link()
        #expect(pair.server.zones["max"] == nil)
    }

    // MARK: - Zone absente ou panne

    @Test func noZoneIsAnAnswer() async throws {
        #expect(try await Pair().zoe.transport.snapshot() == nil)
    }

    @Test(arguments: ["places", "records", "seat"]) func aFailureIsNotAnAbsence(step: String) async throws {
        let pair = Pair()
        try await pair.link()
        pair.zoe.failures[step] = CKError(.networkFailure)
        await #expect(throws: CKError.self) { try await pair.zoe.transport.snapshot() }
    }

    /// Supprimée entre la liste des zones et la lecture.
    @Test func aZoneGoneWhileReadingIsAnAbsence() async throws {
        let pair = Pair()
        try await pair.link()
        pair.max.before["records"] = { try await pair.zoe.transport.leave() }
        #expect(try await pair.max.transport.snapshot() == nil)
    }

    /// iCloud se contredit : la zone est dans la liste. On ne conclut rien.
    @Test func aListedZoneThatCannotBeReadIsAnError() async throws {
        let pair = Pair()
        try await pair.link()
        pair.max.failures["records"] = CKError(.zoneNotFound)
        await #expect(throws: CKError.self) { try await pair.max.transport.snapshot() }
    }

    // MARK: - Partir

    @Test func theOwnerLeavingTakesTheZoneAway() async throws {
        let pair = Pair()
        let old = try await pair.link()
        try await pair.zoe.transport.leave()
        #expect(try await pair.max.transport.snapshot() == nil)
        // Une nouvelle invitation est une autre zone : l'ancien lien n'y mène pas.
        let new = try await pair.zoe.transport.createInvitation()
        #expect(new != old)
        await #expect(throws: CKError.self) { try await pair.max.transport.accept(.link(old)) }
        #expect(try await pair.zoe.transport.snapshot() == DuoSnapshot(role: .owner))
    }

    @Test func theGuestLeavesAWordAndNoDay() async throws {
        let pair = Pair()
        try await pair.link()
        try await pair.zoe.transport.publish(goodDays: [day], removing: [], name: "Zoé")
        try await pair.max.transport.publish(goodDays: [day], removing: [], name: "Max")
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
        let pair = Pair()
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
        let pair = Pair()
        try await pair.link()
        try await pair.max.transport.publish(goodDays: [day], removing: [], name: "Max")
        pair.max.failures["save"] = CKError(.quotaExceeded)
        try await pair.max.transport.leave()
        #expect(pair.server.zones["zoe"]?.guest == nil)
        #expect(try await pair.zoe.transport.snapshot()?.guest.goodDays == [])
    }

    @Test func leavingTwiceOrWithoutALinkIsDone() async throws {
        let pair = Pair()
        try await pair.zoe.transport.leave()
        try await pair.link()
        pair.zoe.before["deleteOwnZone"] = { pair.server.zones = [:] }
        try await pair.zoe.transport.leave()
        #expect(try await pair.zoe.transport.snapshot() == nil)
    }

    /// Sorti, l'invité a libéré la place : une nouvelle invitation refait la zone.
    @Test func aVacatedSeatIsNeverOfferedAgain() async throws {
        let pair = Pair()
        let old = try await pair.link()
        try await pair.max.transport.leave()
        #expect(try await pair.zoe.transport.createInvitation() != old)
        #expect(pair.server.zones["zoe"]?.records.isEmpty == true)
    }

    /// Personne n'a écrit `left`, mais la fiche de l'invité dit qu'il est passé.
    @Test func aSeatLeftWithoutAWordIsNeverOfferedAgain() async throws {
        let pair = Pair()
        let old = try await pair.link()
        pair.server.zones["zoe"]?.guest = nil
        #expect(try await pair.zoe.transport.createInvitation() != old)
    }

    /// iCloud peut laisser l'ancien lien rouvrir la zone quittée : c'est un
    /// nouveau début, pas la suite de l'ancien.
    @Test func comingBackIsANewStart() async throws {
        let pair = Pair()
        let url = try await pair.link()
        let before = try #require(try await pair.max.transport.snapshot()?.linkedAt)
        try await pair.max.transport.leave()
        try await pair.max.transport.accept(.link(url))
        try await pair.max.transport.publish(goodDays: [], removing: [], name: "Max")
        let after = try #require(try await pair.max.transport.snapshot())
        #expect(after.isTogether)
        #expect(try #require(after.linkedAt) > before)
    }

    /// Départ dit mais sortie ratée : la suite commence par finir de sortir.
    @Test func aHalfDoneDepartureIsFinishedFirst() async throws {
        let pair = Pair()
        try await pair.link()
        let zone = CKRecordZone.ID(zoneName: "Duo", ownerName: "zoe")
        try await pair.max.modify(in: .guest, saving: [DuoRecordCodec.departure(of: .guest, in: zone)], deleting: [])
        _ = try await pair.max.transport.createInvitation()
        #expect(pair.server.zones["zoe"]?.guest == nil)
        #expect(try await pair.max.transport.snapshot() == DuoSnapshot(role: .owner))
    }

    // MARK: - Écrire

    @Test func onlyMyDaysAreWrittenAndRemoved() async throws {
        let pair = Pair()
        try await pair.link()
        try await pair.zoe.transport.publish(goodDays: [day], removing: [], name: "Zoé")
        try await pair.max.transport.publish(goodDays: [day, "2026-12-25"], removing: [], name: "Max")
        try await pair.max.transport.publish(goodDays: [], removing: [day], name: "Max")
        let snapshot = try #require(try await pair.max.transport.snapshot())
        #expect(snapshot.guest.goodDays == ["2026-12-25"])
        #expect(snapshot.owner.goodDays == [day])
    }

    /// Un autre de mes appareils est en train de partir.
    @Test func publishingDoesNotUndoADeparture() async throws {
        let pair = Pair()
        try await pair.link()
        let zone = CKRecordZone.ID(zoneName: "Duo", ownerName: "zoe")
        try await pair.max.modify(in: .guest, saving: [DuoRecordCodec.departure(of: .guest, in: zone)], deleting: [])
        try await pair.max.transport.publish(goodDays: [day], removing: [], name: "Max")
        #expect(try await pair.zoe.transport.snapshot()?.guest.left == true)
    }

    @Test func nothingIsWrittenWithoutAZone() async throws {
        let cloud = Pair().zoe
        await #expect(throws: DuoTransportError.notLinked) { try await cloud.transport.publish(goodDays: [day], removing: [], name: "Zoé") }
        await #expect(throws: DuoTransportError.notLinked) { try await cloud.transport.sendCheers() }
        await #expect(throws: DuoTransportError.notLinked) { try await cloud.transport.subscribeToCheers(title: "T", body: "B") }
        #expect(cloud.changes.isEmpty)
    }

    @Test func eachSideSubscribesToTheOther() async throws {
        let pair = Pair()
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

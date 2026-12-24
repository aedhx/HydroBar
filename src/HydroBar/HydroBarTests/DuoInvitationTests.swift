//
//  DuoInvitationTests.swift
//  HydroBarTests
//
//  « À deux » : les cas où une invitation arrive au mauvais moment. Lien
//  touché resté ouvert, réponse perdue, entrée au dernier instant, deux zones.
//

import CloudKit
import Foundation
import Testing
@testable import HydroBar

@Suite struct DuoInvitationTests {
    // MARK: - Lien touché

    @Test func aTouchedLinkIsAccepted() async throws {
        let pair = DuoPair()
        let url = try await pair.zoe.transport.createInvitation(name: "Zoé")
        try await pair.max.transport.accept(try pair.max.touch(url), name: "Max")
        #expect(try await pair.zoe.transport.snapshot()?.isTogether == true)
    }

    /// Le système a lu l'invitation au moment du toucher ; Zoé l'a retirée
    /// depuis. La nôtre ne doit pas disparaître avec elle.
    @Test func aStaleTouchedLinkKeepsMyInvitation() async throws {
        let pair = DuoPair()
        let mine = try await pair.max.transport.createInvitation(name: "Max")
        let touched = try pair.max.touch(try await pair.zoe.transport.createInvitation(name: "Zoé"))
        try await pair.zoe.transport.leave()
        await #expect(throws: DuoTransportError.linkNeeded) { try await pair.max.transport.accept(touched, name: "Max") }
        #expect(pair.server.zones["max"]?.link == mine)
    }

    /// Sans invitation à perdre, rien à relire.
    @Test func aTouchedLinkIsOnlyReadAgainWhenItCosts() async throws {
        let pair = DuoPair()
        let touched = try pair.max.touch(try await pair.zoe.transport.createInvitation(name: "Zoé"))
        pair.max.failures["reread"] = CKError(.permissionFailure)
        try await pair.max.transport.accept(touched, name: "Max")
        #expect(pair.server.zones["zoe"]?.guest == "max")
    }

    /// Une panne reste une panne : ni « collez le lien », ni suppression.
    @Test func anOfflineCheckIsANetworkError() async throws {
        let pair = DuoPair()
        let mine = try await pair.max.transport.createInvitation(name: "Max")
        let touched = try pair.max.touch(try await pair.zoe.transport.createInvitation(name: "Zoé"))
        pair.max.failures["reread"] = CKError(.networkFailure)
        await #expect(throws: CKError.self) { try await pair.max.transport.accept(touched, name: "Max") }
        #expect(pair.server.zones["max"]?.link == mine)
    }

    @Test(arguments: [CKShare.ParticipantAcceptanceStatus.accepted, .removed, .unknown])
    func onlyAPendingSeatIsAccepted(status: CKShare.ParticipantAcceptanceStatus) async throws {
        let pair = DuoPair()
        let mine = try await pair.max.transport.createInvitation(name: "Max")
        let touched = try pair.max.touch(try await pair.zoe.transport.createInvitation(name: "Zoé"), status: status)
        await #expect(throws: DuoTransportError.invitationUsed) { try await pair.max.transport.accept(touched, name: "Max") }
        #expect(pair.server.zones["max"]?.link == mine)
        #expect(pair.server.zones["zoe"]?.guest == nil)
    }

    /// iCloud peut ne pas connaître le statut d'une place à usage unique. Sans
    /// invitation à perdre, c'est lui qui décide.
    @Test func anUnknownSeatIsTriedWhenNothingIsLost() async throws {
        let pair = DuoPair()
        let touched = try pair.max.touch(try await pair.zoe.transport.createInvitation(name: "Zoé"), status: .unknown)
        try await pair.max.transport.accept(touched, name: "Max")
        #expect(try await pair.zoe.transport.snapshot()?.isTogether == true)
    }

    /// Une invitation qui a déjà servi n'est plus à perdre.
    @Test func anUnknownSeatIsTriedAfterMyLinkEnded() async throws {
        let pair = DuoPair()
        try await pair.link()
        try await pair.max.transport.leave()
        let lea = pair.server.account("lea")
        let touched = try pair.zoe.touch(try await lea.transport.createInvitation(name: "Léa"), status: .unknown)
        pair.zoe.rereadStatus = .unknown
        try await pair.zoe.transport.accept(touched, name: "Zoé")
        #expect(try await lea.transport.snapshot()?.isTogether == true)
    }

    @Test func anUnknownSecondReadingKeepsMyInvitation() async throws {
        let pair = DuoPair()
        let mine = try await pair.max.transport.createInvitation(name: "Max")
        let touched = try pair.max.touch(try await pair.zoe.transport.createInvitation(name: "Zoé"))
        pair.max.rereadStatus = .unknown
        await #expect(throws: DuoTransportError.invitationUsed) { try await pair.max.transport.accept(touched, name: "Max") }
        #expect(pair.server.zones["max"]?.link == mine)
    }

    // MARK: - Départ à moitié fait

    /// Max a dit au revoir, sa sortie a échoué, puis il reprend le même lien.
    @Test func comingBackAfterHalfALeaveStartsANewLink() async throws {
        let pair = DuoPair()
        let url = try await pair.link()
        let start = try #require(try await pair.zoe.transport.snapshot()?.linkedAt)
        pair.max.before["modify"] = { pair.max.before["modify"] = { throw CKError(.networkFailure) } }
        await #expect(throws: CKError.self) { try await pair.max.transport.leave() }
        #expect(pair.server.zones["zoe"]?.guest == "max")
        #expect(try await pair.zoe.transport.snapshot()?.guest.left == true)

        try await pair.max.transport.accept(.link(url), name: "Maxime")
        let zoe = try #require(try await pair.zoe.transport.snapshot())
        #expect(zoe.isTogether && !zoe.guest.left && zoe.theirs.name == "Maxime")
        #expect(try #require(zoe.linkedAt) > start)
    }

    // MARK: - Invitation fermée

    /// La place est retirée, puis le réseau tombe avant la suppression.
    private func closedInvitation() async throws -> (pair: DuoPair, other: URL) {
        let pair = DuoPair()
        _ = try await pair.zoe.transport.createInvitation(name: "Zoé")
        let other = try await pair.server.account("lea").transport.createInvitation(name: "Léa")
        pair.zoe.failures["deleteOwnZone"] = CKError(.networkFailure)
        await #expect(throws: CKError.self) { try await pair.zoe.transport.accept(.link(other), name: "Zoé") }
        pair.zoe.failures = [:]
        return (pair, other)
    }

    @Test func aClosedInvitationIsNotWaiting() async throws {
        let (pair, _) = try await closedInvitation()
        await #expect(throws: DuoTransportError.invitationClosed) { try await pair.zoe.transport.snapshot() }
    }

    @Test func aClosedInvitationBlocksNothing() async throws {
        let accepting = try await closedInvitation()
        try await accepting.pair.zoe.transport.accept(.link(accepting.other), name: "Zoé")
        #expect(try await accepting.pair.zoe.transport.snapshot()?.isTogether == true)

        let inviting = try await closedInvitation().pair.zoe.transport
        _ = try await inviting.createInvitation(name: "Zoé")
        #expect(try await inviting.snapshot()?.guestIn == false)

        let leaving = try await closedInvitation().pair.zoe.transport
        try await leaving.leave()
        #expect(try await leaving.snapshot() == nil)
    }

    // MARK: - Réponse perdue

    @Test func acceptingAgainAfterALostAnswerSucceeds() async throws {
        let pair = DuoPair()
        let url = try await pair.zoe.transport.createInvitation(name: "Zoé")
        let touched = try pair.max.touch(url)
        pair.max.lostAnswers = ["accept"]
        await #expect(throws: CKError.self) { try await pair.max.transport.accept(touched, name: "Max") }
        #expect(try await pair.max.transport.snapshot()?.linkedAt == nil)

        // Le même toucher, lu avant d'entrer.
        try await pair.max.transport.accept(touched, name: "Max")
        let start = try #require(try await pair.zoe.transport.snapshot()?.linkedAt)
        // Encore, collé cette fois : le début ne bouge plus.
        try await pair.max.transport.accept(.link(url), name: "Max")
        let zoe = try #require(try await pair.zoe.transport.snapshot())
        #expect(zoe.isTogether && zoe.theirs.name == "Max")
        #expect(zoe.linkedAt == start)
    }

    // MARK: - Dernier instant

    /// Max entre chez Zoé pendant qu'elle accepte l'invitation de Léa.
    @Test func someoneEnteringAtTheLastMomentIsKept() async throws {
        let pair = DuoPair()
        let mine = try await pair.zoe.transport.createInvitation(name: "Zoé")
        let other = try await pair.server.account("lea").transport.createInvitation(name: "Léa")
        pair.zoe.before["closeSeat"] = { try await pair.max.transport.accept(.link(mine), name: "Max") }
        await #expect(throws: DuoTransportError.alreadyTogether) { try await pair.zoe.transport.accept(.link(other), name: "Zoé") }
        #expect(try await pair.zoe.transport.snapshot()?.isTogether == true)
        #expect(pair.server.zones["lea"]?.guest == nil)
    }

    // MARK: - Deux zones

    /// Invité chez Léa depuis un appareil, invitation créée depuis un autre.
    private func twoZones() async throws -> DuoPair {
        let pair = DuoPair()
        let url = try await pair.server.account("lea").transport.createInvitation(name: "Léa")
        try await pair.zoe.transport.accept(.link(url), name: "Zoé")
        _ = try await pair.zoe.openInvitation()
        return pair
    }

    @Test func twoZonesAreAnError() async throws {
        let pair = try await twoZones()
        let zoe = pair.zoe.transport
        await #expect(throws: DuoTransportError.severalLinks) { try await zoe.snapshot() }
        await #expect(throws: DuoTransportError.severalLinks) { try await zoe.createInvitation(name: "Zoé") }
        await #expect(throws: DuoTransportError.severalLinks) { try await zoe.sendCheers() }
        #expect(pair.server.zones.count == 2)
    }

    @Test func leavingLeavesBoth() async throws {
        let pair = try await twoZones()
        try await pair.zoe.transport.leave()
        #expect(pair.server.zones["zoe"] == nil)
        #expect(try await pair.server.account("lea").transport.snapshot()?.guest.left == true)
        #expect(try await pair.zoe.transport.snapshot() == nil)
    }

    // MARK: - Partage

    /// L'ajout de la place au partage plante dans une app non signée : ses
    /// deux moitiés se vérifient, et la source dit qu'elle est seule.
    @Test func theShareIsClosedToEveryoneElse() {
        let share = DuoRecordCodec.emptyShare()
        #expect(share.publicPermission == .none)
        #expect(share.recordID == DuoRecordCodec.shareID(in: DuoRecordCodec.ownZoneID))
        #expect(share.participants.allSatisfy { $0.role == .owner })
        let seat = DuoRecordCodec.seat()
        #expect(seat.permission == .readWrite)
        #expect(seat.role == .privateUser)
        #expect(seat.acceptanceStatus == .pending)
    }

    @Test(.enabled(if: SourceCatalog.isReadable)) func oneSeatAndNoMore() {
        let sources = ["DuoRecordCodec", "DuoCloud", "CloudDuoTransport"].map { SourceCatalog.source("HydroBarSync/\($0).swift") }
        #expect(sources.joined().components(separatedBy: "addParticipant(").count == 2)
        #expect(!sources.joined().contains("publicPermission = .read"))
    }

    // MARK: - Droit iCloud

    /// Sans lui, CloudKit arrête l'app dès que la place est ajoutée. Les deux
    /// autres valeurs ouvriraient l'identité et les demandes d'accès.
    @Test(.enabled(if: SourceCatalog.isReadable),
          arguments: ["HydroBar/HydroBar.entitlements", "HydroBariOS/HydroBariOS.entitlements", "../scripts/dmg/HydroBar-DeveloperID.entitlements"])
    func theAppMayCreateOneTimeLinks(path: String) throws {
        #expect(try entitlements(path)["com.apple.developer.icloud-extended-share-access"] as? [String] == ["InProcessOneTimeLinks"])
    }

    @Test(.enabled(if: SourceCatalog.isReadable),
          arguments: ["HydroBarWidgetExtension.entitlements", "HydroBariOSWidgetExtension.entitlements"])
    func theWidgetsMayNot(path: String) throws {
        #expect(try entitlements(path)["com.apple.developer.icloud-extended-share-access"] == nil)
    }

    private func entitlements(_ path: String) throws -> [String: Any] {
        let data = try Data(contentsOf: SourceCatalog.root.appendingPathComponent(path))
        return try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
    }
}

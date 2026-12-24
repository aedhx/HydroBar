//
//  DuoBenchTests.swift
//  HydroBarTests
//
//  Le banc de la barrière « À deux » : fermé sans son argument, et un journal
//  que l'on peut copier sans rien livrer de personnel.
//

import CloudKit
import Foundation
import Testing
@testable import HydroBar

@Suite struct DuoSharingPlistTests {
    /// Sans cette clé, un lien touché n'ouvre pas l'app.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: ["HydroBar/Info.plist", "HydroBariOS/Info.plist"])
    func theAppOpensSharedLinks(path: String) throws {
        let plist = try Data(contentsOf: SourceCatalog.root.appendingPathComponent(path))
        let info = try #require(try PropertyListSerialization.propertyList(from: plist, format: nil) as? [String: Any])
        #expect(info["CKSharingSupported"] as? Bool == true)
    }
}

#if DEBUG
@MainActor
@Suite final class DuoBenchTests {
    private let server = DuoFakeServer()
    private let domain = "HydroBarTests.duobench.\(UUID().uuidString)"
    private let defaults: UserDefaults

    init() {
        defaults = UserDefaults(suiteName: domain)!
        defaults.removePersistentDomain(forName: domain)
    }

    deinit { UserDefaults.standard.removePersistentDomain(forName: domain) }

    private func bench(_ cloud: DuoFakeCloud) -> DuoBench {
        DuoBench(transport: cloud.transport, defaults: defaults, account: { "…3f9a" }, allowNotifications: { true })
    }

    private func linked() async throws -> (zoe: DuoBench, max: DuoBench) {
        let zoe = bench(server.account("zoe"))
        let max = bench(server.account("max"))
        await zoe.run(.invite)
        max.paste(zoe.link?.absoluteString)
        await max.run(.accept)
        return (zoe, max)
    }

    // MARK: - Ouverture

    @Test func theBenchIsClosedWithoutItsArgument() {
        #expect(!DuoBench.isOpen(arguments: ["HydroBar", "-HBSync", "off"], defaults: defaults))
    }

    /// Un lien touché ou une notification relance l'app sans argument : ouvert
    /// une fois, le banc le reste jusqu'à ce qu'on le ferme.
    @Test func onceOpenedItStaysUntilClosed() {
        #expect(DuoBench.isOpen(arguments: ["HydroBar", "-HBDuoBench"], defaults: defaults))
        #expect(DuoBench.isOpen(arguments: ["HydroBar"], defaults: defaults))
        bench(server.account("zoe")).close()
        #expect(!DuoBench.isOpen(arguments: ["HydroBar"], defaults: defaults))
        #expect(defaults.dictionaryRepresentation().keys.filter { $0.hasPrefix("HBDuoBench") }.isEmpty)
    }

    @Test func theMacTakesATouchedLink() {
        #expect(AppDelegate.instancesRespond(to: NSSelectorFromString("application:userDidAcceptCloudKitShareWithMetadata:")))
    }

    // MARK: - Étapes

    @Test func aWholeRunBetweenTwoAccounts() async throws {
        let (zoe, max) = try await linked()
        await zoe.run(.publish)
        await max.run(.publish)
        await max.run(.cheers)
        await zoe.run(.subscribe)
        await zoe.run(.read)
        #expect(zoe.lines.last?.contains("à deux, 1 bonne journée commune") == true, "\(zoe.lines)")
        await max.run(.leave)
        await zoe.run(.read)
        #expect(zoe.lines.last?.contains("vous n'êtes plus à deux") == true, "\(zoe.lines)")
        #expect(!(zoe.lines + max.lines).contains { $0.contains("ÉCHEC") })
    }

    /// Accepter date le début du lien : l'autre le voit sans rien d'autre.
    @Test func acceptingWritesTheProfile() async throws {
        _ = try await linked()
        #expect(server.zones["zoe"]?.records.keys.sorted() == ["profile-guest", "profile-owner"])
    }

    @Test func onlyTheOwnerRemovesTheOther() async throws {
        let (zoe, max) = try await linked()
        await max.run(.removeGuest)
        #expect(max.lines.last?.contains("ÉCHEC") == true)
        #expect(server.zones["zoe"]?.guest == "max")
        await zoe.run(.removeGuest)
        #expect(server.zones.isEmpty)
    }

    /// Même refusée : c'est ce que l'essai doit apprendre.
    @Test func theStatusReceivedIsLogged() async throws {
        let (_, max) = try await linked()
        #expect(max.lines.dropLast().last?.contains("Statut reçu : 1, à prendre") == true, "\(max.lines)")

        let link = try await server.account("lea").transport.createInvitation(name: "Léa")
        let cloud = server.account("tom")
        cloud.linkStatus = .unknown
        let refused = bench(cloud)
        await refused.run(.invite)
        refused.paste(link.absoluteString)
        await refused.run(.accept)
        #expect(refused.lines.dropLast().last?.contains("Statut reçu : 0, inconnu") == true, "\(refused.lines)")
        #expect(refused.lines.last?.contains("ÉCHEC") == true)
    }

    @Test func aFailureIsLoggedAndTheBenchGoesOn() async {
        let cloud = server.account("zoe")
        let bench = bench(cloud)
        cloud.failures["places"] = CKError(.networkFailure)
        await bench.run(.read)
        #expect(bench.lines.last?.contains("ÉCHEC") == true)
        #expect(bench.lines.last?.contains("CKError 4") == true)
        #expect(!bench.isBusy)
    }

    @Test func anUnsignedAppSaysSo() async {
        let bench = DuoBench(transport: nil, defaults: defaults)
        await bench.run(.read)
        #expect(bench.lines.last?.contains("iCloud") == true)
    }

    @Test func onlyALinkIsPasted() {
        let bench = bench(server.account("zoe"))
        bench.paste("bonjour")
        bench.paste(nil)
        #expect(bench.received == nil)
        bench.paste("  https://example.com/duo/1\n")
        #expect(bench.received != nil)
    }

    // MARK: - Journal

    /// Relu après un arrêt forcé.
    @Test func theLogSurvivesARelaunch() async {
        let first = bench(server.account("zoe"))
        await first.run(.read)
        let count = first.lines.count
        let second = bench(server.account("zoe"))
        #expect(second.lines.count == count + 1)
        second.clearLog()
        #expect(second.lines.isEmpty)
    }

    @Test func theLinkIsNeverLogged() async throws {
        let (zoe, max) = try await linked()
        #expect(zoe.link != nil)
        #expect(!(zoe.lines + max.lines).contains { $0.contains("http") || $0.contains("example.com") })
    }

    @Test func theLogHidesPeople() {
        let raw = "CKError 11 zoe.martin@example.com _0123456789abcdef0123456789abcdef https://www.icloud.com/share/0abc#Duo "
            + "op=1F3A5B7C9D1E3F50; uuid=12345678-90AB-CDEF-1234-567890ABCDEF; jour 2026-12-24 à 10:42:07"
        let shown = DuoBench.redacted(raw)
        for secret in ["zoe", "example.com", "0123456789abcdef", "icloud.com", "567890ABCDEF", "1F3A5B7C"] { #expect(!shown.contains(secret), "\(shown)") }
        for kept in ["CKError 11", "2026-12-24", "10:42:07"] { #expect(shown.contains(kept), "\(shown)") }
    }

    /// Ni le journal, ni sa zone, ni les vraies journées.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: ["HydroBarSync/DuoBench.swift", "HydroBarUI/DuoBenchView.swift"])
    func theBenchKnowsNothingOfTheLog(path: String) {
        let source = SourceCatalog.source(path)
        #expect(!source.isEmpty)
        for word in ["HydrationManager", "RecordCodec.zoneID", "AppSync.coordinator", "DuoPublishing", "IntakeLog"] {
            #expect(!source.replacingOccurrences(of: "DuoRecordCodec", with: "").contains(word), "\(word)")
        }
    }
}
#endif

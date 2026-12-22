//
//  SyncZoneTests.swift
//  HydroBarTests
//
//  iCloud ne crée pas la zone : un nombre fini d'essais, rien de perdu, et
//  l'app le dit.
//

import CloudKit
import Foundation
import Testing
@testable import HydroBar

/// Un iCloud qui ne crée pas la zone : tant qu'il y a à envoyer, la zone puis
/// les fiches échouent, comme CKSyncEngine le ferait. `code` nil : il la dit
/// créée, et refuse les fiches quand même.
/// - Returns: le nombre d'envois, `limit` si rien ne l'arrête.
@MainActor
private func sendWithoutAZone(_ h: SyncHarness, _ code: CKError.Code?, limit: Int = 50) -> Int {
    var zoneRequests = h.driver.zoneRequests
    for round in 0..<limit {
        let ids = h.driver.pending
        let asksForZone = round == 0 || h.driver.zoneRequests > zoneRequests
        guard !ids.isEmpty || asksForZone else { return round }
        zoneRequests = h.driver.zoneRequests
        h.driver.clearPending()
        h.driver.onEvent?(.willSend)
        if asksForZone { h.driver.onEvent?(code.map(SyncEngineEvent.zoneSaveFailed) ?? .zoneSaved) }
        h.driver.onEvent?(.sentRecords(saved: [], failed: ids.map { FailedRecordSave(recordID: $0, code: .zoneNotFound, serverRecord: nil) }))
        h.driver.onEvent?(.didSend)
    }
    return limit
}

// MARK: - Zone refusée

@MainActor
@Suite struct RefusedZoneTests {
    private let t0 = syncTestEpoch

    @Test(arguments: [CKError.Code.serverRejectedRequest, .networkFailure, .zoneBusy, .operationCancelled, .serverResponseLost])
    func aZoneThatCannotBeCreatedIsNotTriedForever(code: CKError.Code) async {
        let event = IntakeEvent(date: t0, amountMl: 250)
        let (h, id) = await startedSync(with: event)
        let lastSync = h.store.lastSync
        h.clock.now = t0.addingTimeInterval(600)
        h.driver.enqueueSaves([id])
        let isRefusal = code == .serverRejectedRequest

        #expect(sendWithoutAZone(h, code) <= 3)
        // Rien n'est perdu, rien ne se dit à jour, et « Synchroniser
        // maintenant » reste possible.
        #expect(h.coordinator.state == (isRefusal ? .error : .upToDate(lastSync: lastSync)))
        #expect(h.store.lastSync == lastSync)

        // Une demande : la zone est redemandée, encore un nombre fini d'envois.
        await h.coordinator.syncNow()
        #expect(h.driver.pending == [id])
        #expect(sendWithoutAZone(h, code) <= 3)
        #expect(h.driver.pending.isEmpty)

        // La zone est enfin créée : la fiche repart d'elle-même.
        h.driver.onEvent?(.zoneSaved)
        #expect(h.driver.pending == [id])
        accept(h, event)
        #expect(h.store.refusedRecordNames.isEmpty)
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    @Test func aZoneSaidCreatedButStillMissingIsNotTriedForever() async {
        let (h, id) = await startedSync(with: IntakeEvent(date: t0, amountMl: 250))
        h.clock.now = t0.addingTimeInterval(600)
        h.driver.enqueueSaves([id])
        #expect(sendWithoutAZone(h, nil) <= 3)
        #expect(h.store.lastSync == t0)
        // Gardée : elle part avec la récupération suivante.
        engineFetch(h, .zoneFetched)
        #expect(h.driver.pending == [id])
    }

    /// Plus de fiches en attente de la zone que la liste n'en garde : tout
    /// repart quand elle est créée.
    @Test func aLongQueueWaitingForTheZoneAllLeavesWithIt() async {
        let event = IntakeEvent(date: t0, amountMl: 250)
        let (h, id) = await startedSync(with: event)
        h.driver.enqueueSaves((0...SyncStateStore.pendingLimit).map { _ in RecordCodec.recordID(for: .intake(UUID())) })
        _ = sendWithoutAZone(h, .networkFailure)
        h.driver.onEvent?(.zoneSaved)
        #expect(h.driver.pending.contains(id))
        #expect(!h.store.hasPendingOverflow)
    }

    @Test func aRefusedZoneIsRememberedAndAskedForOncePerDemand() async {
        let (h, id) = await startedSync(with: IntakeEvent(date: t0, amountMl: 250))
        h.driver.enqueueSaves([id])
        _ = sendWithoutAZone(h, .permissionFailure)
        #expect(h.store.refusedRecordNames == [id.recordName])
        let requests = h.driver.zoneRequests
        await h.coordinator.syncNow()
        #expect(h.driver.zoneRequests == requests + 1)

        // Relancement : le refus se voit et la zone est redemandée, avec ou
        // sans fiche en attente.
        h.store.removeRefused(h.store.refusedRecordNames)
        let driver = SyncFakeDriver()
        let relaunched = SyncCoordinator(host: h.host, driver: driver, store: h.store,
                                         gate: SyncCoordinator.Gate(cloudKitAvailable: true, forcedOff: false))
        #expect(relaunched.state == .error)
        await relaunched.start()
        #expect(driver.zoneRequests == 1)
        #expect(relaunched.state == .error)
        driver.onEvent?(.zoneSaved)
        driver.onEvent?(.didSend)
        #expect(relaunched.state != .error)
    }

    /// La zone existe finalement (créée par l'autre appareil, par exemple) : une
    /// récupération ou une fiche enregistrée le prouve, sans `zoneSaved`.
    @Test(arguments: [true, false])
    func aRefusalEndsAsSoonAsTheZoneIsSeen(byFetch: Bool) async {
        let event = IntakeEvent(date: t0, amountMl: 250)
        let (h, id) = await startedSync(with: event)
        h.driver.enqueueSaves([id])
        _ = sendWithoutAZone(h, .permissionFailure)
        #expect(h.store.zoneRefused)
        if byFetch {
            engineFetch(h, .zoneFetched)
        } else {
            accept(h, IntakeEvent(date: t0, amountMl: 100))
        }
        #expect(!h.store.zoneRefused)
        // La fiche refusée faute de zone repart, une fois.
        #expect(h.driver.pending == [id])
        accept(h, event)
        #expect(h.driver.pending == [id])
        #expect(h.store.refusedRecordNames.isEmpty)
    }

    /// Fiches refusées une par une, sans refus de zone connu : la zone est
    /// redemandée avec elles.
    @Test func resendingRefusedRecordsAsksForTheZoneToo() async {
        let (h, id) = await startedSync(with: IntakeEvent(date: t0, amountMl: 250))
        refuse(h, [id], .invalidArguments)
        let requests = h.driver.zoneRequests
        await h.coordinator.syncNow()
        #expect(h.driver.zoneRequests == requests + 1)
    }

    @Test func aFullICloudOnTheZoneStopsTheEngine() async {
        let (h, _) = await startedSync(with: IntakeEvent(date: t0, amountMl: 250))
        h.driver.onEvent?(.zoneSaveFailed(.quotaExceeded))
        #expect(h.coordinator.state == .quotaFull)
        #expect(!h.driver.isRunning)
    }
}

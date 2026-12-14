//
//  SyncCoordinatorLaunchTests.swift
//  HydroBarTests
//
//  Revue finale de la synchro : ce qui arrive avant le démarrage, la file
//  d'attente sans compte iCloud, la question de compte gardée entre deux
//  lancements, la sauvegarde d'un changement de compte.
//

import Testing
import Foundation
import CloudKit
@testable import HydroBar

private let t0 = Date(timeIntervalSince1970: 1_790_000_000)

@MainActor @Test func aJournalChangeEmittedBeforeTheStartIsSent() async {
    let h = SyncHarness()
    h.store.firstSyncDone = true
    // Prise du widget appliquée au lancement, avant `activate()` : iCloud
    // connaît déjà la fiche (modifiée ici), le filet des fiches inconnues
    // ne la rattraperait pas.
    let event = IntakeEvent(date: t0, amountMl: 250)
    h.host.syncLog.add(event)
    h.store.setSystemFields(Data([1]), forRecordName: event.id.uuidString)
    h.host.changes.send(.added(event))
    let waiting = h.store.takePendingRecordNames()
    #expect(waiting.contains(event.id.uuidString))
    h.store.addPendingRecordNames(waiting)

    h.coordinator.activate()
    await settleSync { h.driver.sendCount == 1 }
    #expect(h.driver.pending.contains(RecordCodec.recordID(for: .intake(event.id))))
}

@MainActor @Test func everyStartSendsWhatICloudLacksAndNothingElse() async {
    let h = SyncHarness()
    h.store.firstSyncDone = true
    let known = IntakeEvent(date: t0, amountMl: 250)
    let missing = IntakeEvent(date: t0.addingTimeInterval(60), amountMl: 330)
    h.host.syncLog.add(known)
    h.host.syncLog.add(missing)
    h.store.setSystemFields(Data([1]), forRecordName: known.id.uuidString)
    await h.coordinator.start()
    #expect(h.driver.pending == [RecordCodec.recordID(for: .intake(missing.id))])

    // Un « Synchroniser maintenant », moteur en marche, ne refait pas le tour.
    h.driver.stop()
    h.driver.start(stateData: nil)
    await h.coordinator.syncNow()
    #expect(h.driver.pending.isEmpty)
}

@MainActor @Test func withoutAFirstSyncNothingIsQueuedWhileStopped() async {
    let h = SyncHarness()
    h.driver.status = .noAccount
    await h.coordinator.start()
    let events = (0..<3).map { IntakeEvent(date: t0.addingTimeInterval(Double($0)), amountMl: 250) }
    for event in events {
        h.host.syncLog.add(event)
        h.host.changes.send(.added(event))
    }
    h.host.settingsSync.noteLocalWrite("targetMl")
    #expect(h.store.takePendingRecordNames().isEmpty)

    // La première synchro envoie tout ce qu'iCloud ne connaît pas.
    h.driver.status = .available
    await h.coordinator.start()
    for event in events {
        #expect(h.driver.pending.contains(RecordCodec.recordID(for: .intake(event.id))))
    }
}

@MainActor @Test func theWaitingQueueStopsGrowingAndAsksForEverything() async {
    let h = SyncHarness()
    h.store.addPendingRecordNames((0...SyncStateStore.pendingLimit).map { "r\($0)" })
    #expect(h.store.takePendingRecordNames().isEmpty)
    h.store.addPendingRecordNames(["late"])
    #expect(h.store.takePendingRecordNames().isEmpty)
    #expect(h.store.takePendingOverflow())
    #expect(!h.store.takePendingOverflow())

    // Au démarrage suivant, tout repart, même ce qu'iCloud connaît.
    h.store.firstSyncDone = true
    let event = IntakeEvent(date: t0, amountMl: 250)
    h.host.syncLog.add(event)
    h.store.setSystemFields(Data([1]), forRecordName: event.id.uuidString)
    h.store.addPendingRecordNames((0...SyncStateStore.pendingLimit).map { "r\($0)" })
    await h.coordinator.start()
    #expect(h.driver.pending.contains(RecordCodec.recordID(for: .intake(event.id))))
    #expect(!h.store.takePendingOverflow())
}

@MainActor @Test func aPendingAccountQuestionSurvivesARelaunch() async {
    let h = SyncHarness()
    h.store.firstSyncDone = true
    h.store.accountID = "_old"
    await h.coordinator.start()
    h.driver.onEvent?(.accountSwitched(userRecordName: "_new"))
    #expect(h.store.pendingAccountID == "_new")

    // Relancement : même état persistant, nouveau coordinateur.
    let driver = SyncFakeDriver()
    let relaunched = SyncCoordinator(host: h.host, driver: driver, store: h.store,
                                     gate: SyncCoordinator.Gate(cloudKitAvailable: true, forcedOff: false))
    #expect(relaunched.pendingAccountQuestion)
    #expect(relaunched.state == .accountChanged)
    await relaunched.start()
    #expect(driver.startCount == 0)

    await relaunched.resolveNewAccount(merge: true)
    #expect(!relaunched.pendingAccountQuestion)
    #expect(h.store.pendingAccountID == nil)
    #expect(h.store.accountID == "_new")
    #expect(driver.startCount == 1)
}

@MainActor @Test func turningSyncOffDropsThePendingAccountQuestion() async {
    let h = SyncHarness()
    h.store.firstSyncDone = true
    h.store.accountID = "_old"
    await h.coordinator.start()
    h.driver.onEvent?(.accountSwitched(userRecordName: "_new"))
    await h.coordinator.setEnabled(false)
    #expect(!h.coordinator.pendingAccountQuestion)
    #expect(h.store.pendingAccountID == nil)
    // Le compte connu reste l'ancien : la question reviendra.
    #expect(h.store.accountID == "_old")
}

@MainActor @Test func aFailedBackupOnAnAccountSwitchStopsInError() async {
    let h = SyncHarness()
    h.store.firstSyncDone = true
    h.store.accountID = "_old"
    await h.coordinator.start()
    h.host.backupSucceeds = false
    h.driver.onEvent?(.accountSwitched(userRecordName: "_new"))
    #expect(h.coordinator.state == .error)
    #expect(!h.coordinator.pendingAccountQuestion)
    #expect(h.store.pendingAccountID == nil)
    #expect(!h.store.backupDone)
    #expect(!h.driver.isRunning)
}

//
//  SyncHonestyTests.swift
//  HydroBarTests
//
//  Ce que l'app affiche de la synchro est vrai, et rien de refusé ne se perd.
//

import CloudKit
import Foundation
import Testing
@testable import HydroBar

// MARK: - Fiches refusées

@MainActor
@Suite struct RefusedRecordTests {
    private let t0 = syncTestEpoch

    @Test func onlyWhatTheEngineRetriesIsLeftToIt() {
        // La liste de CKSyncEngine.h, « Error Handling », l'annulation et la réponse perdue.
        let retried: [CKError.Code] = [.notAuthenticated, .accountTemporarilyUnavailable, .networkFailure, .networkUnavailable,
                                       .requestRateLimited, .serviceUnavailable, .zoneBusy, .operationCancelled, .serverResponseLost]
        #expect(retried.allSatisfy { SyncSendFailure.of($0) == .engineRetries })
        #expect(SyncSendFailure.of(.limitExceeded) == .smallerBatch)
        let refused: [CKError.Code] = [.invalidArguments, .serverRejectedRequest, .permissionFailure, .internalError,
                                       .constraintViolation, .batchRequestFailed]
        #expect(refused.allSatisfy { SyncSendFailure.of($0) == .refused })
    }

    @Test func aRefusedRecordIsKeptShownAndResentOnDemand() async {
        let event = IntakeEvent(date: t0, amountMl: 250)
        let (h, id) = await startedSync(with: event)
        refuse(h, [id], .invalidArguments)
        #expect(h.coordinator.state == .error)
        #expect(h.store.refusedRecordNames == [id.recordName])
        // Pas renvoyée d'elle-même : elle serait refusée en boucle.
        #expect(h.driver.pending.isEmpty)

        // « Synchroniser maintenant », moteur en marche.
        await h.coordinator.syncNow()
        #expect(h.driver.pending == [id])
        #expect(h.coordinator.state == .error)

        // Encore refusée : toujours gardée, une seule fois.
        h.driver.clearPending()
        refuse(h, [id], .invalidArguments)
        #expect(h.driver.pending.isEmpty)
        #expect(h.store.refusedRecordNames == [id.recordName])

        accept(h, event)
        #expect(h.store.refusedRecordNames.isEmpty)
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    @Test func aRefusedRecordIsShownAndResentAtTheNextLaunch() async {
        let event = IntakeEvent(date: t0, amountMl: 250)
        let (h, id) = await startedSync(with: event)
        refuse(h, [id], .serverRejectedRequest)
        // Connue d'iCloud (une modification a été refusée) : le filet des
        // fiches inconnues ne la renverrait pas.
        h.store.setSystemFields(Data([1]), forRecordName: id.recordName)

        let driver = SyncFakeDriver()
        let relaunched = SyncCoordinator(host: h.host, driver: driver, store: h.store,
                                         gate: SyncCoordinator.Gate(cloudKitAvailable: true, forcedOff: false))
        #expect(relaunched.state == .error)
        await relaunched.start()
        #expect(driver.pending == [id])
        #expect(h.store.refusedRecordNames == [id.recordName])
    }

    /// Le retour au premier plan récupère, sans renvoyer toutes les 30 s ce
    /// qu'iCloud vient de refuser.
    @Test func comingBackToTheAppDoesNotResendARefusedRecord() async {
        let (h, id) = await startedSync(with: IntakeEvent(date: t0, amountMl: 250))
        refuse(h, [id], .invalidArguments)
        let fetches = h.driver.fetchCount
        await h.coordinator.requestFetchIfStale()?.value
        #expect(h.driver.fetchCount == fetches + 1)
        #expect(h.driver.pending.isEmpty)
        #expect(h.coordinator.state == .error)
    }

    @Test func aRefusedRecordWhoseDataIsGoneLeavesTheList() async {
        let (h, id) = await startedSync(with: IntakeEvent(date: t0, amountMl: 250))
        refuse(h, [id], .invalidArguments)
        h.host.syncLog = IntakeLog()
        await h.coordinator.syncNow()
        #expect(h.store.refusedRecordNames.isEmpty)
        #expect(h.driver.pending.isEmpty)
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    /// Coupée puis rallumée : la liste s'efface, tout repart quand même.
    @Test func turningSyncOffAndOnSendsARefusedRecordAgain() async {
        let (h, id) = await startedSync(with: IntakeEvent(date: t0, amountMl: 250))
        refuse(h, [id], .invalidArguments)
        h.store.setSystemFields(Data([1]), forRecordName: id.recordName)
        await h.coordinator.setEnabled(false)
        #expect(h.store.refusedRecordNames.isEmpty)
        await h.coordinator.setEnabled(true)
        #expect(h.driver.pending == [id])
    }

    /// Reçue : la fusion a tranché. D'une version plus récente, elle n'a rien
    /// tranché, la nôtre attend toujours.
    @Test func onlyAReadableServerVersionSettlesARefusal() async {
        let event = IntakeEvent(date: t0, amountMl: 250)
        let (h, id) = await startedSync(with: event)
        refuse(h, [id], .invalidArguments)
        var newer = SyncMapper.record(for: event)
        newer.schema = SyncRecord.currentSchema + 1
        h.deliver([newer])
        #expect(h.store.refusedRecordNames == [id.recordName])
        h.deliver([SyncMapper.record(for: event)])
        #expect(h.store.refusedRecordNames.isEmpty)
    }

    /// Au-delà de la limite, le repère « tout renvoyer » prend le relais : rien
    /// n'est oublié, et l'app ne se dit pas à jour.
    @Test func tooManyRefusalsAskForEverything() async {
        let event = IntakeEvent(date: t0, amountMl: 250)
        let (h, id) = await startedSync(with: event)
        accept(h, event)
        let others = (0...SyncStateStore.pendingLimit).map { _ in RecordCodec.recordID(for: .intake(UUID())) }
        refuse(h, others, .invalidArguments)
        #expect(h.store.refusedRecordNames.count == SyncStateStore.pendingLimit)
        h.store.removeRefused(h.store.refusedRecordNames)
        h.driver.onEvent?(.didSend)
        #expect(h.coordinator.state == .error)

        await h.coordinator.syncNow()
        #expect(h.driver.pending.contains(id))
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    // MARK: Lots

    @Test func aTooLargeBatchIsCutThenRefusedAtTheFloor() async {
        let (h, id) = await startedSync(with: IntakeEvent(date: t0, amountMl: 250))
        let other = RecordCodec.recordID(for: .goal("2026-09-15"))
        refuse(h, [id, other], .limitExceeded)
        // Une réduction pour le lot, pas une par fiche.
        #expect(h.driver.batchReductions == 1)
        #expect(h.driver.pending == [id, other])
        #expect(h.store.refusedRecordNames.isEmpty)

        h.driver.clearPending()
        h.driver.canReduceBatch = false
        refuse(h, [id], .limitExceeded)
        #expect(h.driver.pending.isEmpty)
        #expect(h.store.refusedRecordNames == [id.recordName])
        #expect(h.coordinator.state == .error)
    }

    @Test func batchesStayUnderTheDocumentedLimit() {
        #expect(BatchSize.initial <= 250)
        #expect(BatchSize.halved(200) == 100)
        #expect(BatchSize.halved(30) == 25)
        #expect(BatchSize.halved(25) == nil)
    }

    @Test func halvingStops() {
        let engine = CloudSyncEngine(containerIdentifier: "iCloud.test")
        #expect((0..<5).map { _ in engine.reduceBatchSize() } == [true, true, true, false, false])
    }
}

// MARK: - « À jour » exact

@MainActor
@Suite struct SyncHonestyTests {
    private let t0 = syncTestEpoch

    /// Un appareil qui a synchronisé il y a une heure.
    private func syncedAnHourAgo() -> (SyncHarness, Date) {
        let h = SyncHarness()
        let last = t0.addingTimeInterval(-3600)
        h.store.firstSyncDone = true
        h.store.lastSync = last
        return (h, last)
    }

    @Test func aNetworkFailureIsLeftToTheEngineAndDatesNothing() async {
        let event = IntakeEvent(date: t0, amountMl: 250)
        let (h, id) = await startedSync(with: event)
        h.clock.now = t0.addingTimeInterval(600)
        refuse(h, [id], .networkFailure)
        #expect(h.store.refusedRecordNames.isEmpty)
        #expect(h.driver.pending.isEmpty)
        #expect(h.coordinator.state == .upToDate(lastSync: t0))
        // Une récupération réussie ne dit rien de ce qui n'est pas parti.
        engineFetch(h, .zoneFetched)
        #expect(h.coordinator.state == .upToDate(lastSync: t0))

        accept(h, event)
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    /// Absentes de la liste du moteur : l'app les renvoie elle-même. Une fois
    /// tout de suite, puis avec chaque récupération : jamais en boucle serrée.
    @Test(arguments: [CKError.Code.operationCancelled, .serverResponseLost])
    func aSaveTheEngineMayDropIsSentAgainWithoutATightLoop(code: CKError.Code) async {
        let event = IntakeEvent(date: t0, amountMl: 250)
        let (h, id) = await startedSync(with: event)
        h.clock.now = t0.addingTimeInterval(600)
        refuse(h, [id], code)
        #expect(h.driver.pending == [id])
        #expect(h.store.refusedRecordNames.isEmpty)

        h.driver.clearPending()
        refuse(h, [id], code)
        #expect(h.driver.pending.isEmpty)
        #expect(h.coordinator.state == .upToDate(lastSync: t0))
        // Une autre fiche passe : celle-ci n'est toujours pas partie.
        accept(h, IntakeEvent(date: t0, amountMl: 100))
        #expect(h.coordinator.state == .upToDate(lastSync: t0))

        engineFetch(h, .zoneFetched)
        #expect(h.driver.pending == [id])
        #expect(h.store.lastSync == t0)
        accept(h, event)
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    /// Remise dans la file après un conflit : pas encore dans iCloud. La date
    /// vient avec la réponse, y compris au cours du même envoi.
    @Test func aRequeuedRecordIsNotYetUpToDate() async {
        let key = "2026-09-15"
        let (h, _) = syncedAnHourAgo()
        h.host.syncLog = IntakeLog(dailyGoals: [key: DayGoal(ml: 2200, setAt: t0)])
        await h.coordinator.start()
        let server = syncCKRecord(SyncMapper.record(for: DayGoal(ml: 1800, setAt: t0.addingTimeInterval(-60)), dayKey: key))
        let conflict = SyncEngineEvent.sentRecords(saved: [], failed: [
            FailedRecordSave(recordID: server.recordID, code: .serverRecordChanged, serverRecord: server),
        ])
        h.clock.now = t0.addingTimeInterval(600)
        h.driver.onEvent?(.willSend)
        h.driver.onEvent?(conflict)
        h.driver.onEvent?(.didSend)
        #expect(h.coordinator.state == .upToDate(lastSync: t0))

        h.driver.onEvent?(.willSend)
        h.driver.onEvent?(conflict)
        h.driver.onEvent?(.sentRecords(saved: [server], failed: []))
        h.driver.onEvent?(.didSend)
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    /// `sendChanges` peut lever une erreur globale alors que chaque fiche a
    /// déjà eu sa réponse : c'est elle qui compte.
    @Test func aPartialFailureIsJudgedRecordByRecord() async throws {
        let mine = DayGoal(ml: 2200, setAt: t0), key = "2026-09-15"
        let server = syncCKRecord(SyncMapper.record(for: DayGoal(ml: 1800, setAt: t0.addingTimeInterval(60)), dayKey: key))
        let refusedID = RecordCodec.recordID(for: .intake(UUID()))
        for (code, isError) in [(CKError.Code.serverRecordChanged, false), (.invalidArguments, true)] {
            let (h, _) = syncedAnHourAgo()
            h.host.syncLog = IntakeLog(dailyGoals: [key: mine])
            h.driver.onSend = { [unowned h] in
                let failure = isError ? FailedRecordSave(recordID: refusedID, code: code, serverRecord: nil)
                    : FailedRecordSave(recordID: server.recordID, code: code, serverRecord: server)
                h.driver.onEvent?(.sentRecords(saved: [], failed: [failure]))
            }
            h.driver.sendError = CKError(.partialFailure)
            await h.coordinator.start()
            #expect(h.coordinator.state == (isError ? .error : .upToDate(lastSync: h.clock.now)))
        }
    }

    @Test func aFailedZoneFetchDoesNotDateUpToDate() async {
        let (h, last) = syncedAnHourAgo()
        h.driver.onFetch = { [unowned h] in
            h.driver.onEvent?(.willFetch)
            h.driver.onEvent?(.zoneFetchFailed(.networkFailure))
            h.driver.onEvent?(.didFetch)
        }
        h.driver.onSend = { [unowned h] in h.driver.onEvent?(.didSend) }
        await h.coordinator.start()
        #expect(h.store.lastSync == last)
        #expect(h.coordinator.state == .upToDate(lastSync: last))

        // Le moteur a réessayé seul, et réussi.
        engineFetch(h, .zoneFetched)
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    /// Une récupération du moteur qui échoue avant notre zone n'annonce aucune
    /// erreur : sans preuve de réussite, ni date, ni envoi de ce qui attendait.
    @Test func anEngineFetchWithoutNewsOfOurZoneDatesNothing() async {
        let (h, _) = syncedAnHourAgo()
        await h.coordinator.start()
        h.clock.now = t0.addingTimeInterval(600)
        h.store.addPendingRecordNames(["2026-09-15"])
        engineFetch(h, nil)
        #expect(h.store.lastSync == t0)
        #expect(h.coordinator.state == .upToDate(lastSync: t0))
        #expect(h.driver.pending.isEmpty)
        #expect(h.store.takePendingRecordNames() == ["2026-09-15"])

        // Un envoi réussi ne la rattrape pas, ni pendant, ni après.
        accept(h, IntakeEvent(date: t0, amountMl: 250))
        #expect(h.store.lastSync == t0)
        engineFetch(h, .zoneFetched)
        #expect(h.store.lastSync == h.clock.now)
        h.clock.now = t0.addingTimeInterval(1200)
        h.driver.onEvent?(.willFetch)
        accept(h, IntakeEvent(date: t0, amountMl: 250))
        #expect(h.store.lastSync == t0.addingTimeInterval(600))
        h.driver.onEvent?(.didFetch)

        // Notre propre récupération, elle, dit si elle a réussi.
        await h.coordinator.syncNow()
        #expect(h.store.lastSync == h.clock.now)
    }

    /// Une récupération du moteur pendant notre envoi, sans nouvelles de notre
    /// zone : la nôtre vient de réussir, elle compte toujours.
    @Test func anEngineFetchDuringOurSendKeepsOurProof() async {
        let h = SyncHarness()
        h.driver.onSend = { [unowned h] in engineFetch(h, nil) }
        await h.coordinator.start()
        #expect(h.coordinator.state == .upToDate(lastSync: t0))

        h.clock.now = t0.addingTimeInterval(600)
        await h.coordinator.syncNow()
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    /// Elle annonce un vrai échec, ou la nôtre lève une erreur : rien ne se date.
    @Test func aRealFetchFailureAroundOurSendStillCounts() async {
        let first = SyncHarness()
        first.driver.onSend = { [unowned first] in engineFetch(first, .zoneFetchFailed(.networkFailure)) }
        await first.coordinator.start()
        #expect(first.store.lastSync == nil)
        #expect(first.coordinator.state == .error)

        let (h, _) = syncedAnHourAgo()
        await h.coordinator.start()
        h.clock.now = t0.addingTimeInterval(600)
        h.driver.onSend = { [unowned h] in engineFetch(h, nil) }
        h.driver.fetchError = CKError(.networkFailure)
        await h.coordinator.syncNow()
        #expect(h.coordinator.state == .upToDate(lastSync: t0))
    }

    /// Un échec connu ne s'efface pas parce qu'une récupération commence.
    @Test func aKnownFetchFailureStaysUntilAProvenSuccess() async {
        let (h, _) = syncedAnHourAgo()
        await h.coordinator.start()
        engineFetch(h, .zoneFetchFailed(.serverRejectedRequest))
        #expect(h.coordinator.state == .error)
        engineFetch(h, nil)
        #expect(h.coordinator.state == .error)
        engineFetch(h, .zoneFetched)
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    /// Le moteur annonce `didFetch` avant que l'appel ne lève son erreur.
    @Test func aFetchThatThrowsAfterItsEndDoesNotDateUpToDate() async {
        let (h, last) = syncedAnHourAgo()
        h.driver.onFetch = { [unowned h] in
            h.driver.onEvent?(.willFetch)
            h.driver.onEvent?(.didFetch)
        }
        h.driver.errorAfterFetch = CKError(.networkUnavailable)
        await h.coordinator.start()
        #expect(h.store.lastSync == last)
        #expect(h.coordinator.state == .upToDate(lastSync: last))
    }

    @Test func aSendThatThrowsAfterItsEndDoesNotDateUpToDate() async {
        let (h, last) = syncedAnHourAgo()
        h.driver.onSend = { [unowned h] in
            h.driver.onEvent?(.willSend)
            h.driver.onEvent?(.didSend)
        }
        h.driver.sendError = CKError(.networkUnavailable)
        await h.coordinator.start()
        #expect(h.store.lastSync == last)
        #expect(h.coordinator.state == .upToDate(lastSync: last))
    }

    /// Premier lancement hors ligne : rien n'a jamais été synchronisé.
    @Test func neverSyncedIsNotUpToDate() async {
        let h = SyncHarness()
        h.driver.fetchError = CKError(.networkUnavailable)
        await h.coordinator.start()
        #expect(h.coordinator.state == .error)
        #expect(h.store.lastSync == nil)
        await h.coordinator.syncNow()
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
        #expect(h.store.firstSyncDone)
    }

    /// Le réseau revient, le moteur récupère de lui-même : le journal, jamais
    /// parti, doit partir avant que l'app se dise à jour.
    @Test func theEnginesOwnFetchFinishesAFirstSyncLeftOffline() async {
        let event = IntakeEvent(date: t0, amountMl: 250)
        let h = SyncHarness()
        h.host.syncLog = IntakeLog(events: [event])
        h.driver.fetchError = CKError(.networkUnavailable)
        await h.coordinator.start()
        #expect(h.driver.pending.isEmpty)

        // Encore raté : pas de boucle.
        h.driver.fetchError = CKError(.networkUnavailable)
        engineFetch(h, nil)
        #expect(h.coordinator.state == .syncing)
        await settleSync { h.driver.fetchCount == 2 }
        h.driver.onEvent?(.didFetch)
        await settleSync { h.driver.fetchCount > 2 }
        #expect(h.driver.fetchCount == 2)
        #expect(h.coordinator.state == .error)

        engineFetch(h, nil)
        await settleSync { h.store.firstSyncDone }
        #expect(h.driver.pending == [RecordCodec.recordID(for: .intake(event.id))])
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    /// Un envoi fini avant la première synchro ne la remplace pas.
    @Test func aSendDoesNotDateAnUnfinishedFirstSync() async {
        let h = SyncHarness()
        h.driver.fetchError = CKError(.networkUnavailable)
        await h.coordinator.start()
        h.driver.onEvent?(.willFetch)
        h.driver.onEvent?(.zoneFetched)
        accept(h, IntakeEvent(date: t0, amountMl: 250))
        #expect(h.store.lastSync == nil)
        #expect(h.coordinator.state == .error)
    }

    /// Le moteur a réessayé de lui-même pendant notre appel, et réussi.
    @Test func aZoneFetchedAfterAFailureInTheSameCallCounts() async {
        let h = SyncHarness()
        h.driver.onFetch = { [unowned h] in
            h.driver.onEvent?(.zoneFetchFailed(.zoneBusy))
            h.driver.onEvent?(.zoneFetched)
        }
        await h.coordinator.start()
        #expect(h.store.firstSyncDone)
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    @Test func aFailedFirstFetchDoesNotFinishTheFirstSync() async {
        let h = SyncHarness()
        h.driver.onFetch = { [unowned h] in h.driver.onEvent?(.zoneFetchFailed(.serverRejectedRequest)) }
        await h.coordinator.start()
        #expect(!h.store.firstSyncDone)
        #expect(h.coordinator.state == .error)
    }

    /// Zone pas encore créée : rien à recevoir, la première synchro continue.
    @Test func aMissingZoneIsNotAFailure() async {
        let h = SyncHarness()
        h.driver.onFetch = { [unowned h] in h.driver.onEvent?(.zoneFetchFailed(.zoneNotFound)) }
        await h.coordinator.start()
        #expect(h.store.firstSyncDone)
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }

    /// Conflit sans la fiche du serveur, puis récupération ratée : la fiche
    /// part avec la récupération suivante, la nôtre ou celle du moteur.
    @Test(arguments: [true, false])
    func aConflictWaitingForAFetchLeavesWithTheNextOne(engineFetches: Bool) async {
        let (h, _) = syncedAnHourAgo()
        await h.coordinator.start()
        let id = RecordCodec.recordID(for: .goal("2026-09-15"))
        h.driver.fetchError = CKError(.networkFailure)
        refuse(h, [id], .serverRecordChanged)
        await settleSync { h.driver.fetchCount == 2 }
        #expect(h.driver.pending.isEmpty)
        if engineFetches {
            engineFetch(h, .zoneFetched)
        } else {
            await h.coordinator.requestFetchIfStale()?.value
        }
        #expect(h.driver.pending == [id])
    }

    /// Un appel resté chez le moteur arrêté ne bloque pas l'état du suivant,
    /// et son erreur ne le ternit pas.
    @Test func aCallLeftInAStoppedEngineDoesNotCount() async {
        let (h, _) = syncedAnHourAgo()
        h.driver.holdsNextFetch = true
        let first = Task { await h.coordinator.start() }
        await settleSync { h.driver.heldFetch != nil }
        await h.coordinator.setEnabled(false)
        await h.coordinator.setEnabled(true)
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
        h.driver.releaseFetch(throwing: CKError(.internalError))
        await first.value
        h.driver.onEvent?(.didSend)
        #expect(h.coordinator.state == .upToDate(lastSync: h.clock.now))
    }
}

// MARK: - Tampons

@MainActor
@Suite struct GrowingStampTests {
    private let t0 = syncTestEpoch
    /// L'autre appareil avance d'une heure.
    private var ahead: Date { t0.addingTimeInterval(3600) }

    @Test func aStampNeverGoesBack() {
        #expect(t0.addingTimeInterval(0.7).after(nil) == t0)
        #expect(t0.after(t0.addingTimeInterval(-60)) == t0)
        #expect(t0.after(t0) == t0.addingTimeInterval(1))
        // Une seconde entière, comme le fichier la garde.
        #expect(t0.after(ahead.addingTimeInterval(0.5)) == ahead.addingTimeInterval(1))
    }

    @Test func aSettingChangedAfterAReceptionAlwaysWins() throws {
        let name = "HydroBarTests.stamps.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let clock = t0
        let settings = SettingsSyncStore(defaults: defaults, now: { clock })
        let key = "targetMl"
        #expect(settings.applyRemote(SyncMerge.SettingUpdate(key: key, json: "2500", modifiedAt: ahead)))
        defaults.set(1800.0, forKey: key)
        settings.noteLocalWrite(key)
        #expect(settings.stamp(forKey: key) == ahead.addingTimeInterval(1))
    }

    @Test func aGoalSetAfterAReceptionAlwaysWins() {
        let key = IntakeLog.dayKey(for: t0, calendar: .current)
        let store = HydrationStore(log: IntakeLog(dailyGoals: [key: DayGoal(ml: 2500, setAt: ahead)]), now: { t0 })
        store.setTodayGoal(1800)
        #expect(store.log.dayGoal(forKey: key) == DayGoal(ml: 1800, setAt: ahead.addingTimeInterval(1)))
    }

    @Test func aDrinkEditedAfterAReceptionAlwaysWins() throws {
        var drink = DrinkDemo.kombucha
        drink.modifiedAt = ahead
        let store = HydrationStore(log: IntakeLog(customDrinks: [drink]), now: { t0 })
        let archived = try #require(store.archiveCustomDrink(id: drink.id))
        #expect(archived.modifiedAt == ahead.addingTimeInterval(1))
    }
}

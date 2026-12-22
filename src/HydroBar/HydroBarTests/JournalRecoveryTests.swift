//
//  JournalRecoveryTests.swift
//  HydroBarTests
//
//  Journal illisible, abîmé ou perdu : rien n'est écrasé, et iCloud rend ce
//  qu'il connaît.
//

import CloudKit
import Foundation
import Testing
@testable import HydroBar

@Suite struct JournalRecoveryTests {
    private func makeStore() throws -> IntakeLogStore {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("HydroBarTests.journal.\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return IntakeLogStore(directory: directory)
    }

    private func files(_ store: IntakeLogStore) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: store.directory.path).sorted()
    }

    private func setPermissions(_ mode: Int, _ path: String) throws {
        try FileManager.default.setAttributes([.posixPermissions: mode], ofItemAtPath: path)
    }

    private func makeDefaults() -> UserDefaults {
        let name = "HydroBarTests.journal.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private let good = #"{"id":"6F9619FF-8B86-4011-B42D-00C04FC964FF","date":"2026-09-15T09:00:00Z","amountMl":250}"#
    private var partlyMalformed: Data {
        Data(#"{"version":3,"events":[\#(good),{"id":"pas-un-uuid","amountMl":100}]}"#.utf8)
    }

    // MARK: - Lecture refusée

    @Test func aRefusedReadIsNotACorruption() throws {
        let store = try makeStore()
        try store.save(IntakeLog(events: [IntakeEvent(date: Date(timeIntervalSince1970: 1_790_000_000), amountMl: 250)]))
        let path = store.fileURL.path
        try setPermissions(0, path)
        defer { try? setPermissions(0o644, path) }

        #expect(store.load() == .unreadable)
        #expect(try files(store) == [IntakeLogStore.fileName])

        try setPermissions(0o644, path)
        guard case .loaded(let log) = store.load() else {
            Issue.record("Le journal doit se relire une fois l'accès revenu")
            return
        }
        #expect(log.events.count == 1)
    }

    /// Dossier inaccessible : le fichier paraît absent sans l'être. Le croire
    /// absent ferait écrire un journal vide par-dessus.
    @Test func aRefusedFolderIsNotAFirstLaunch() throws {
        let store = try makeStore()
        try store.save(IntakeLog())
        try setPermissions(0, store.directory.path)
        defer { try? setPermissions(0o700, store.directory.path) }
        #expect(store.load() == .unreadable)
    }

    /// Même sans lecture préalable, une écriture ne passe pas par-dessus un
    /// fichier qu'on ne sait pas lire.
    @Test func aSaveNeverReplacesAFileItCannotRead() throws {
        let store = try makeStore()
        let path = store.fileURL.path
        try partlyMalformed.write(to: store.fileURL)
        try setPermissions(0, path)
        defer { try? setPermissions(0o644, path) }
        #expect(throws: (any Error).self) { try store.save(IntakeLog()) }
        try setPermissions(0o644, path)
        #expect(try Data(contentsOf: store.fileURL) == partlyMalformed)
    }

    // MARK: - Fichier abîmé

    @Test func oneMalformedIntakeKeepsTheOthers() throws {
        let store = try makeStore()
        try partlyMalformed.write(to: store.fileURL)

        guard case .loadedPartially(let log, let skipped, let copyName) = store.load() else {
            Issue.record("Une prise mal formée ne doit pas écarter le journal")
            return
        }
        #expect(log.events.map(\.amountMl) == [250])
        #expect(skipped == 1)
        let copy = try Data(contentsOf: store.directory.appendingPathComponent(copyName))
        #expect(copy == partlyMalformed)

        // Réécrit une fois, il est sain : aucune autre copie.
        try store.save(log)
        #expect(store.load() == .loaded(log))
        #expect(try files(store).count == 2)
    }

    /// Ni copie ni renommage possibles (dossier en lecture seule) : le
    /// journal est indisponible et le fichier reste tel quel.
    @Test(arguments: [true, false])
    func withoutACopyNothingIsTouched(partly: Bool) throws {
        let store = try makeStore()
        let content = partly ? partlyMalformed : Data("{ pas du json".utf8)
        try content.write(to: store.fileURL)
        try setPermissions(0o500, store.directory.path)
        defer { try? setPermissions(0o700, store.directory.path) }

        #expect(store.load() == .unreadable)
        #expect(try files(store) == [IntakeLogStore.fileName])
        #expect(try Data(contentsOf: store.fileURL) == content)
    }

    @Test func aCopyIsTakenOnceAndNeverRefreshed() throws {
        let store = try makeStore()
        try partlyMalformed.write(to: store.fileURL)
        #expect(store.keepCopy(named: "copie.json"))
        try store.save(IntakeLog())
        #expect(store.keepCopy(named: "copie.json"))
        #expect(try Data(contentsOf: store.directory.appendingPathComponent("copie.json")) == partlyMalformed)
        #expect(try files(store).contains("copie.json"))
        #expect(try files(store).allSatisfy { !$0.hasPrefix(".") })
    }

    /// L'import reste strict : un fichier choisi à la main se refuse en bloc.
    @Test func aPlainDecodeStaysStrict() {
        #expect(throws: (any Error).self) {
            try IntakeLogStore.decoder.decode(IntakeLog.self, from: partlyMalformed)
        }
    }

    // MARK: - Journal indisponible

    @Test func anUnavailableJournalRefusesEveryWrite() throws {
        let store = HydrationStore(log: IntakeLog())
        store.markUnavailable()
        #expect(store.isReadOnly)
        #expect(store.add(amountMl: 250, goalMl: 2000) == nil)
        #expect(!store.applyRemote(IntakeLog(events: [IntakeEvent(date: Date(), amountMl: 1)])))
        store.replaceLog(IntakeLog(), persist: false)
        #expect(!store.isUnavailable)
        #expect(store.add(amountMl: 250, goalMl: 2000) != nil)
    }

    @Test func anUnavailableJournalLeavesTheFileAlone() throws {
        let file = try makeStore()
        try file.save(IntakeLog(events: [IntakeEvent(date: Date(timeIntervalSince1970: 1_790_000_000), amountMl: 250)]))
        let before = try Data(contentsOf: file.fileURL)
        let store = HydrationStore(persistence: file)
        store.markUnavailable()
        store.save()
        store.setTodayGoal(3000)
        store.importBackup(IntakeLog(events: [IntakeEvent(date: Date(), amountMl: 1)]))
        #expect(try Data(contentsOf: file.fileURL) == before)
    }

    // MARK: - Repère de perte

    @Test func aLossOnlyCountsOnADeviceThatHasSynced() {
        let defaults = makeDefaults()
        #expect(!JournalRecovery.hasSynced(in: defaults))
        JournalRecovery.noteLoss(in: defaults)
        #expect(!defaults.bool(forKey: JournalRecovery.lossKey))

        defaults.set(true, forKey: JournalRecovery.firstSyncKey)
        JournalRecovery.noteLoss(in: defaults)
        #expect(defaults.bool(forKey: JournalRecovery.lossKey))
        // L'état de synchro vidé, l'appareil reste connu tant que le repère est posé.
        defaults.removeObject(forKey: JournalRecovery.firstSyncKey)
        #expect(JournalRecovery.hasSynced(in: defaults))
    }

    // MARK: - Synchro

    @MainActor @Test func aLostJournalIsFetchedAgainFromICloud() async {
        let h = SyncHarness()
        h.store.firstSyncDone = true
        h.store.engineState = Data("ancien".utf8)
        h.store.setSystemFields(Data([1]), forRecordName: "connue")
        h.store.journalWasLost = true

        await h.coordinator.start()
        #expect(h.driver.startCount == 1)
        #expect(h.driver.startedWithState == nil)
        #expect(h.store.systemFields(forRecordName: "connue") == nil)
        #expect(!h.store.journalWasLost)
        #expect(h.store.firstSyncDone)
    }

    /// Sans compte iCloud, rien ne sera relu : les repères restent, sinon une
    /// seconde perte ferait revenir l'historique v1.
    @MainActor @Test(arguments: [CKAccountStatus.noAccount, .restricted, .temporarilyUnavailable, .couldNotDetermine])
    func aLossIsRememberedUntilICloudAnswers(_ status: CKAccountStatus) async {
        let h = SyncHarness()
        h.store.firstSyncDone = true
        h.store.engineState = Data("ancien".utf8)
        h.store.journalWasLost = true
        h.driver.status = status
        await h.coordinator.start()
        #expect(h.driver.startCount == 0)
        #expect(h.store.journalWasLost)
        #expect(h.store.firstSyncDone)

        // Le compte revient : tout est relu.
        h.driver.status = .available
        await h.coordinator.syncNow()
        #expect(h.driver.startedWithState == nil)
        #expect(h.driver.startCount == 1)
        #expect(!h.store.journalWasLost)
        #expect(h.host.backups == 1)
    }

    /// Récupération commencée, état de synchro vidé, puis hors ligne : une
    /// seconde perte ne doit pas passer pour un appareil jamais synchronisé,
    /// dont `rebuildLog` reprendrait l'historique v1.
    @MainActor @Test func aSecondLossDuringARecoveryNeverBringsV1Back() async {
        let h = SyncHarness()
        h.store.firstSyncDone = true
        h.store.journalWasLost = true
        h.driver.fetchError = CKError(.networkUnavailable)
        await h.coordinator.start()
        #expect(!h.store.firstSyncDone && !h.store.journalWasLost)
        #expect(JournalRecovery.hasSynced(in: h.defaults))

        JournalRecovery.noteLoss(in: h.defaults)
        #expect(h.store.journalWasLost)

        // Au lancement suivant, la récupération va au bout.
        let driver = SyncFakeDriver()
        let relaunched = SyncCoordinator(host: h.host, driver: driver, store: h.store, gate: h.coordinator.gate)
        await relaunched.start()
        #expect(h.store.firstSyncDone && !h.store.journalWasLost)
        #expect(h.defaults.object(forKey: JournalRecovery.recoveringKey) == nil)
        #expect(JournalRecovery.hasSynced(in: h.defaults))
    }

    /// Compte absent : une boisson perso perdue ne reviendra pas d'elle-même.
    @MainActor @Test func aMissingAccountIsRememberedUntilItReturns() async {
        let h = SyncHarness()
        h.driver.status = .temporarilyUnavailable
        await h.coordinator.start()
        #expect(!h.store.accountIsMissing)
        h.driver.status = .noAccount
        await h.coordinator.start()
        #expect(h.store.accountIsMissing)
        h.driver.status = .available
        await h.coordinator.start()
        #expect(!h.store.accountIsMissing)
        h.driver.onEvent?(.accountSignedOut)
        #expect(h.store.accountIsMissing)
    }

    /// Le repère d'un ancien lancement ne vaut plus rien : un compte a pu être
    /// ajouté depuis. Une touche du widget lue juste après `activate()`
    /// attend la réponse d'iCloud.
    @MainActor @Test(arguments: [true, false])
    func anOldMissingAccountIsForgottenAtLaunch(stillMissing: Bool) async {
        let h = SyncHarness()
        h.store.accountIsMissing = true
        h.driver.status = stillMissing ? .noAccount : .available
        h.coordinator.activate()
        #expect(!h.store.accountIsMissing)
        await settleSync { stillMissing ? h.store.accountIsMissing : h.driver.startCount == 1 }
        #expect(h.store.accountIsMissing == stillMissing)
    }

    @MainActor @Test func syncWaitsForAReadableJournal() async {
        let h = SyncHarness()
        h.store.journalWasLost = true
        h.host.isJournalAvailable = false
        await h.coordinator.start()
        #expect(h.driver.startCount == 0)
        #expect(h.host.backups == 0)
        #expect(h.store.journalWasLost)

        h.host.isJournalAvailable = true
        h.host.availability.send()
        await settleSync { h.driver.startCount == 1 }
        #expect(h.driver.startCount == 1)
    }

    /// Lancé avant le premier déverrouillage, l'interrupteur se lisait « actif »
    /// (sa valeur par défaut) : il est relu avant de démarrer.
    @MainActor @Test func aSwitchedOffSyncStaysOffWhenTheJournalReturns() async {
        let h = SyncHarness()
        h.host.isJournalAvailable = false
        await h.coordinator.start()
        #expect(h.coordinator.isEnabled)

        h.store.isEnabled = false
        h.host.isJournalAvailable = true
        h.host.availability.send()
        #expect(!h.coordinator.isEnabled)
        #expect(!h.coordinator.isAwaitingFirstFetch)
        #expect(h.coordinator.state == .disabled)
        #expect(h.driver.startCount == 0)
    }

    /// Même relecture pour la question du nouveau compte iCloud.
    @MainActor @Test func aPendingAccountQuestionIsAskedWhenTheJournalReturns() async {
        let h = SyncHarness()
        h.host.isJournalAvailable = false
        await h.coordinator.start()

        h.store.pendingAccountID = "autre"
        h.host.isJournalAvailable = true
        h.host.availability.send()
        #expect(h.coordinator.pendingAccountQuestion)
        #expect(!h.coordinator.isAwaitingFirstFetch)
        #expect(h.coordinator.state == .accountChanged)
    }

    // MARK: - Santé

    @Test func healthOnlyDeletesWhatWasDeletedHere() {
        let gone = UUID().uuidString
        let deleted = UUID().uuidString
        let diff = HealthReconciler.diff(wanted: [], written: [gone: 1, deleted: 1], deleted: [deleted])
        #expect(diff.toDelete.map(\.uuidString) == [deleted])
    }
}

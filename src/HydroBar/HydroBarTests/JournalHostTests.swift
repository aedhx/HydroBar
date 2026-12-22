//
//  JournalHostTests.swift
//  HydroBarTests
//
//  Une boisson notée sans passer par l'écran (raccourci, lien, intention,
//  notification) quand le journal ne se lit pas : relue si possible, refusée
//  en le disant, ou mise en attente. L'hôte est simulé, le fichier est vrai.
//

import Foundation
import Testing
@testable import HydroBar

private let kombucha = DrinkKind(id: "00000000-0000-4000-8000-000000000001", name: "Kombucha", symbol: "leaf.fill",
                                 tint: 2, factor: 0.9, archived: false, modifiedAt: Date(timeIntervalSince1970: 0))

/// 15 septembre 2026.
private let september = Date(timeIntervalSince1970: 1_789_441_200)

/// Comme `HydrationManager`, sans réglages ni notifications.
private final class FakeJournalHost: JournalHost {
    let file: IntakeLogStore
    let journal: HydrationStore
    let settingsSync: SettingsSyncStore
    let settings: UserDefaults
    let pendingDrinks: PendingDrinkQueue
    let bottleCapacityMl = 800.0
    let currentBottle = 2
    private(set) var returns = 0
    /// Retours déjà comptés à chaque réparation : 0, elle est passée avant.
    private(set) var returnsAtRepair: [Int] = []

    /// Fiches annoncées par la réparation des clés de jour.
    private(set) var goalsToSend: [String] = []

    init(events: [IntakeEvent] = [], goals: [String: DayGoal] = [:]) throws {
        let name = "HydroBarTests.journalHost.\(UUID().uuidString)"
        file = IntakeLogStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true))
        try file.save(IntakeLog(events: events, dailyGoals: goals, customDrinks: [kombucha]))
        journal = HydrationStore(persistence: file)
        settings = UserDefaults(suiteName: name)!
        settings.removePersistentDomain(forName: name)
        settingsSync = SettingsSyncStore(defaults: settings)
        pendingDrinks = PendingDrinkQueue(defaults: settings)
    }

    func setReadable(_ readable: Bool) {
        try? FileManager.default.setAttributes([.posixPermissions: readable ? 0o644 : 0], ofItemAtPath: file.fileURL.path)
    }

    /// Les touches telles que l'app les résout : une boisson inconnue du
    /// journal revient à l'eau.
    var quickPresets: [QuickPreset] {
        QuickPresetStorage.resolvingArchived([.water(200), QuickPreset(ml: 300, drinkID: kombucha.id)],
                                             custom: journal.log.customDrinks)
    }

    func loadLog() {
        switch file.load() {
        case .loaded(let log): journal.replaceLog(log, persist: false)
        case .newerVersion(let log): journal.replaceLog(log, persist: false)
        default: journal.markUnavailable()
        }
        repairDayKeys(in: settings, now: september) { goalsToSend += $0 }
    }

    func repairDoubledLegacyHistory() { returnsAtRepair.append(returns) }

    func journalDidReturn() {
        returns += 1
        journal.applyPending(journal.consumePendingDrinks(from: pendingDrinks), goalOn: { _ in 2000 })
    }

    func addDrink(amount: Double, drink: DrinkKind, bottle: Int?) -> IntakeEvent? {
        journal.add(amountMl: amount, bottle: bottle, drink: drink, goalMl: 2000)
    }

    func setBottleLevel(_ fraction: Double) {
        let drunk = Bottle.drunkMl(events: journal.log.events, bottle: currentBottle, on: Date(), calendar: journal.calendar)
        guard let amount = Bottle.amountToReach(fraction: fraction, drunkMl: drunk, capacityMl: bottleCapacityMl) else { return }
        _ = addDrink(amount: amount, drink: DrinkCatalog.water, bottle: currentBottle)
    }
}

@Suite struct JournalHostTests {
    /// Un hôte dont le journal vient d'être trouvé illisible.
    private func makeUnavailableHost(events: [IntakeEvent] = []) throws -> FakeJournalHost {
        let host = try FakeJournalHost(events: events)
        host.setReadable(false)
        host.loadLog()
        #expect(host.journal.isUnavailable)
        return host
    }

    // MARK: - Raccourci, lien, intention

    @Test func aRefusedDrinkIsReportedAndNothingIsWritten() throws {
        let host = try makeUnavailableHost()
        #expect(throws: JournalRefusal.unavailable) { try host.logWater(ml: 250) }
        #expect(throws: JournalRefusal.unavailable) { try host.logPreset(at: 0) }
        #expect(throws: JournalRefusal.unavailable) { try host.requireWritableJournal() }
        #expect(throws: JournalRefusal.unavailable) { try host.requireReadableJournal() }
        // Refusée et dite : elle n'attend pas dans la file, l'appelant réessaiera.
        #expect(host.pendingDrinks.consume().isEmpty)

        host.setReadable(true)
        host.loadLog()
        #expect(host.journal.log.events.isEmpty)
    }

    @Test func aJournalFromANewerVersionRefusesTooButStaysReadable() throws {
        let host = try FakeJournalHost()
        host.journal.replaceLog(.placeholder(forNewerVersion: 4), persist: false)
        #expect(throws: JournalRefusal.newerVersion) { try host.logWater(ml: 250) }
        #expect(throws: Never.self) { try host.requireReadableJournal() }
    }

    /// Le journal se relit avant les touches : sans lui, la boisson perso de
    /// la touche serait inconnue et compterait comme de l'eau.
    @Test func aPresetIsReadAfterTheJournalReturns() throws {
        let host = try makeUnavailableHost()
        #expect(host.quickPresets[1].isWater)
        host.setReadable(true)

        let preset = try host.logPreset(at: 1)
        #expect(preset?.drinkID == kombucha.id)
        #expect(host.journal.log.events.map(\.drinkID) == [kombucha.id])
        #expect(host.returns == 1)
        #expect(try host.logPreset(at: 9) == nil)
        #expect(host.journal.log.events.count == 1)
    }

    /// L'historique v1 doublé se répare dès que le journal se relit, avant que
    /// la synchro ne démarre (`journalDidReturn`), et pas tant qu'il ne se lit pas.
    @Test func theDoubledHistoryIsRepairedBeforeSyncStarts() throws {
        let host = try makeUnavailableHost()
        #expect(!host.reloadJournalIfUnavailable())
        #expect(host.returnsAtRepair.isEmpty)
        host.setReadable(true)
        #expect(host.reloadJournalIfUnavailable())
        #expect(host.returnsAtRepair == [0])
        #expect(host.returns == 1)
    }

    // MARK: - Clés de jour

    private static let oldChallenge = #"{"id":"noSoda","start":"2569-09-14"}"#

    /// Rien tant que le journal ne se lit pas ; à son retour, avant que les
    /// réglages ne soient observés : la réparation n'est pas un geste.
    @Test @MainActor func dayKeysAreRepairedWhenTheJournalReturnsAndBeforeSettingsAreObserved() throws {
        let goal = DayGoal(ml: 1500, setAt: september)
        let host = try FakeJournalHost(goals: ["2569-09-14": goal])
        defer { host.settingsSync.stopObserving() }
        let copy = host.file.directory.appendingPathComponent(IntakeLogStore.beforeDayKeysFileName)
        host.settings.set(Self.oldChallenge, forKey: ActiveChallenge.key)
        host.setReadable(false)
        host.loadLog()
        #expect(host.journal.isUnavailable)
        #expect(host.settings.string(forKey: ActiveChallenge.key) == Self.oldChallenge)
        #expect(!FileManager.default.fileExists(atPath: copy.path))

        host.setReadable(true)
        host.reloadJournalIfUnavailable()
        #expect(host.journal.log.dailyGoals == ["2026-09-14": goal])
        #expect(host.goalsToSend == ["2026-09-14"])
        #expect(FileManager.default.fileExists(atPath: copy.path))
        #expect(host.settings.string(forKey: ActiveChallenge.key) == #"{"id":"noSoda","start":"2026-09-14"}"#)
        #expect(host.settingsSync.stamp(forKey: ActiveChallenge.key) == nil)
    }

    @Test func aReadOnlyJournalAndItsSettingsKeepTheirKeys() throws {
        let host = try FakeJournalHost()
        let newer = #"{"version":4,"events":[],"dailyGoals":{"2569-09-14":1500}}"#
        try Data(newer.utf8).write(to: host.file.fileURL)
        host.settings.set(Self.oldChallenge, forKey: ActiveChallenge.key)
        host.loadLog()
        #expect(host.journal.refusal == .newerVersion)
        #expect(host.journal.log.dailyGoals.keys.sorted() == ["2569-09-14"])
        #expect(host.goalsToSend.isEmpty)
        #expect(host.settings.string(forKey: ActiveChallenge.key) == Self.oldChallenge)
        #expect(try String(contentsOf: host.file.fileURL, encoding: .utf8) == newer)
    }

    // MARK: - Notification

    @Test func aNotificationDrinkWaitsAndIsAppliedExactlyOnce() throws {
        let host = try makeUnavailableHost()
        let tap = Date().addingTimeInterval(-60).wholeSeconds
        host.logFromNotification(.amount(330), at: tap)
        host.logFromNotification(.preset(0), at: tap)
        host.logFromNotification(.preset(9), at: tap)
        #expect(host.journal.log.events.isEmpty)

        host.setReadable(true)
        #expect(host.reloadJournalIfUnavailable())
        #expect(host.journal.log.events.map(\.amountMl).sorted() == [200, 330])
        #expect(host.journal.log.events.allSatisfy { $0.date == tap })

        // Rien ne la rejoue : ni un nouvel essai, ni un relancement.
        #expect(!host.reloadJournalIfUnavailable())
        #expect(host.pendingDrinks.consume().isEmpty)
        host.loadLog()
        host.journalDidReturn()
        #expect(host.journal.log.events.count == 2)
    }

    /// Le journal revient au moment du toucher : la prise en attente et la
    /// nouvelle comptent chacune une fois.
    @Test func aNotificationDrinkIsLoggedDirectlyOnceTheJournalReturns() throws {
        let host = try makeUnavailableHost()
        host.logFromNotification(.amount(330))
        host.setReadable(true)
        host.logFromNotification(.amount(150))
        #expect(host.journal.log.events.map(\.amountMl).sorted() == [150, 330])
        #expect(host.pendingDrinks.consume().isEmpty)
    }

    /// Un niveau de gourde se compare à ce qu'elle contenait déjà, connu
    /// seulement une fois le journal relu.
    @Test func aBottleLevelIsResolvedAgainstTheReturnedJournal() throws {
        let drunk = IntakeEvent(date: Date().wholeSeconds, amountMl: 200, bottle: 2)
        let host = try makeUnavailableHost(events: [drunk])
        host.logFromNotification(.bottleLevel(0.5))
        host.logFromNotification(.bottleLevel(0.25))
        host.setReadable(true)
        host.reloadJournalIfUnavailable()
        // La moitié de 800 ml, dont 200 déjà bus ; le quart était déjà atteint.
        #expect(host.journal.log.events.map(\.amountMl).sorted() == [200, 200])
        #expect(host.journal.log.events.allSatisfy { $0.bottle == 2 })
    }

    @Test func aPendingBottleLevelSurvivesStorageAndOldEntriesStillRead() {
        let date = Date(timeIntervalSinceReferenceDate: 800_000_000)
        let level = PendingDrink(date: date, amountMl: 400, bottle: 2)
        #expect(PendingDrink(storedValue: level.storedValue) == level)
        #expect(PendingDrink(storedValue: [800_000_000.0, 250.0]) == PendingDrink(date: date, amountMl: 250))
        #expect(PendingDrink(storedValue: [800_000_000.0, 250.0, "x"]) == PendingDrink(date: date, amountMl: 250, drinkID: "x"))
    }

    // MARK: - Réglages synchronisés

    /// Avant le premier déverrouillage, les réglages peuvent se lire vides :
    /// les observer alors ferait passer d'anciennes valeurs pour nouvelles.
    @Test @MainActor func settingsAreObservedOnlyOnceTheJournalReads() throws {
        let host = try makeUnavailableHost()
        defer { host.settingsSync.stopObserving() }
        host.observeSettingsIfReadable()
        host.settings.set(2400.0, forKey: "targetMl")
        #expect(host.settingsSync.stamp(forKey: "targetMl") == nil)

        host.setReadable(true)
        host.reloadJournalIfUnavailable()
        host.settings.set(2400.0, forKey: "targetMl")
        #expect(host.settingsSync.stamp(forKey: "targetMl") == nil)
        host.settings.set(2600.0, forKey: "targetMl")
        #expect(host.settingsSync.stamp(forKey: "targetMl") != nil)
    }
}

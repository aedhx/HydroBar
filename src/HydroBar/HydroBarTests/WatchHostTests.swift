//
//  WatchHostTests.swift
//  HydroBarTests
//
//  L'iPhone reçoit la file de la montre : gestes appliqués, confirmés, puis
//  l'état rendu. Le journal est vrai, sur un fichier jetable ; les réglages et
//  la file des prises en attente sont dans un domaine jetable. L'app peut
//  s'arrêter entre deux étapes : un second hôte sur le même fichier la relance.
//

import Foundation
import Testing
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func at(_ day: Int, _ hour: Int, _ minute: Int = 0, _ second: Int = 0) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour, minute: minute, second: second))!
}

/// Comme `HydrationManager`, sans rappels ni widget.
private final class FakeWatchHost: WatchHost {
    let file: IntakeLogStore
    let journal: HydrationStore
    let settingsSync: SettingsSyncStore
    let watchDefaults: UserDefaults
    let pendingDrinks: PendingDrinkQueue
    let clock: Clock
    final class Clock { var now = at(15, 12) }
    /// iCloud n'a pas encore rendu les boissons perso (`JournalRecovery`).
    var recovering = false
    /// Gestes déjà confirmés sur l'appareil à chaque écriture de l'instantané.
    private(set) var confirmedAtFlush: [[String]] = []
    /// Une écriture différée attend, comme `pendingPersist`.
    var hasPendingWrites = false
    /// Appui long en cours : l'anneau de l'iPhone le compte déjà.
    var holdMl = 0.0
    /// Prises appliquées comme venues d'un widget, dont l'astuce s'efface alors.
    private(set) var widgetDrinks = 0

    let quickPresets: [QuickPreset] = [.water(250)]
    let currentBottle = 1
    let bottleCapacityMl = 750.0

    /// - Parameter isSettled: `false`, l'accueil de l'iPhone reste à faire.
    init(events: [IntakeEvent] = [], isSettled: Bool = true) throws {
        let name = "HydroBarTests.watchHost.\(UUID().uuidString)"
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true)
        let file = IntakeLogStore(directory: folder)
        try file.save(IntakeLog(events: events))
        self.file = file
        clock = Clock()
        watchDefaults = UserDefaults(suiteName: name)!
        if isSettled { watchDefaults.set(true, forKey: OnboardingGate.completedKey) }
        settingsSync = SettingsSyncStore(defaults: watchDefaults)
        pendingDrinks = PendingDrinkQueue(defaults: watchDefaults)
        journal = HydrationStore(persistence: file, calendar: utc, now: { [clock] in clock.now })
        loadLog()
    }

    /// L'app s'est arrêtée et repart : ne reste que ce qui était écrit.
    init(restarting old: FakeWatchHost) {
        file = old.file
        clock = old.clock
        watchDefaults = old.watchDefaults
        settingsSync = SettingsSyncStore(defaults: watchDefaults)
        pendingDrinks = old.pendingDrinks
        journal = HydrationStore(persistence: file, calendar: utc, now: { [clock] in clock.now })
        loadLog()
    }

    /// La règle de `HydrationManager.onboardingIsSettled`, sur ces réglages.
    var onboardingIsSettled: Bool {
        !OnboardingGate.isNeeded(completed: watchDefaults.bool(forKey: OnboardingGate.completedKey),
                                 hasEvents: !journal.log.events.isEmpty,
                                 hasStoredGoal: watchDefaults.object(forKey: "targetMl") != nil,
                                 hasStoredPresets: QuickPresetStorage.hasStored(in: watchDefaults))
    }

    /// À l'heure du journal, pas à celle du Mac.
    func receive(_ outbox: WatchOutbox) -> WatchState? { applyWatchOutbox(outbox, now: clock.now) }

    func loadLog() {
        switch file.load() {
        case .loaded(let log): journal.replaceLog(log, persist: false)
        case .newerVersion(let log): journal.replaceLog(log, persist: false)
        default: journal.markUnavailable()
        }
    }

    func setPermissions(_ permissions: Int, of url: URL) {
        try? FileManager.default.setAttributes([.posixPermissions: permissions], ofItemAtPath: url.path)
    }

    var targetMl = 2000.0
    var unit = "cl"
    var streak: StreakSnapshot?
    var goalsAhead: [String: Double]?

    func shownSnapshot(now: Date) -> HydrationSnapshot {
        let shownMl = journal.todayTotal + holdMl
        return HydrationSnapshot(currentMl: shownMl, targetMl: targetMl, unit: unit, lastUpdated: now,
                          weekHistory: [HistoryEntrySnapshot(date: utc.startOfDay(for: now), amountMl: shownMl, targetMl: targetMl)],
                          drinks: [SnapshotDrink(id: "coffee", name: "Coffee", symbol: "mug.fill", tintHex: 0xa9744f, factor: 0.8)],
                          streak: streak, goalsAhead: goalsAhead)
    }

    func flushPendingWrites() {
        hasPendingWrites = false
        confirmedAtFlush.append(watchDefaults.stringArray(forKey: WatchLinkKeys.acknowledged) ?? [])
    }

    func applyPendingWidgetDrinks() -> Bool {
        let before = journal.log.events.count
        defer { widgetDrinks += journal.log.events.count - before }
        return applyPendingWatchDrinks()
    }

    func applyPendingWatchDrinks() -> Bool {
        !journal.applyPending(journal.consumePendingDrinks(from: pendingDrinks, recovering: recovering), goalOn: { _ in 2000 }).isEmpty
    }

    func removeEvent(id: UUID) { journal.remove(id: id) }
    func rollOverIfNewDay() -> Bool { journal.rollOverIfNewDay() }
    func addDrink(amount: Double, drink: DrinkKind, bottle: Int?) -> IntakeEvent? { nil }
    func setBottleLevel(_ fraction: Double) {}
    func repairDoubledLegacyHistory() {}
    func journalDidReturn() { _ = applyPendingWidgetDrinks() }
    func clearDeliveredReminders() {}
}

@Suite struct WatchHostTests {
    private let glass = UUID()

    private func add(_ id: UUID, at date: Date = at(15, 9), ml: Double = 250, drinkID: String? = nil) -> WatchCommand {
        .add(id: id, date: date, ml: ml, drinkID: drinkID)
    }

    private func counted(_ state: WatchState) -> Double { state.drinks.map(\.countedMl).reduce(0, +) }

    // MARK: - Recevoir

    @Test func aDrinkIsLoggedAtItsTimeConfirmedAndShown() throws {
        let host = try FakeWatchHost()
        let state = try #require(host.receive(.init(commands: [add(glass, drinkID: "coffee")])))
        #expect(host.journal.log.events.map(\.id) == [glass])
        #expect(host.journal.log.events.map(\.date) == [at(15, 9)])
        #expect(state.acknowledged == [glass])
        #expect(state.drinks.map(\.id) == [glass])
        #expect(state.drinks.first?.symbol == "mug.fill")
        #expect(state.snapshot.currentMl == 200)
        #expect(counted(state) == 200)
        #expect(host.pendingDrinks.waiting.isEmpty)
    }

    /// Le doublon n'écrit rien (`applyPendingWidgetDrinks` rend `false`) : il
    /// est confirmé quand même, sinon la montre renverrait sans fin.
    @Test func aRepeatedOutboxCountsOnceAndIsConfirmedAgain() throws {
        let host = try FakeWatchHost()
        let outbox = WatchOutbox(commands: [add(glass)])
        #expect(host.receive(outbox) != nil)
        let state = try #require(host.receive(outbox))
        #expect(state.acknowledged == [glass])
        #expect(state.snapshot.currentMl == 250)
    }

    /// Un verre ajouté puis retiré dans la même file ne laisse de trace que
    /// dans les gestes confirmés : ils sont lus avant l'ajout des nouveaux.
    @Test func aLateOutboxDoesNotBringBackADrinkRemovedAtOnce() throws {
        let host = try FakeWatchHost()
        #expect(host.receive(.init(commands: [add(glass), .remove(id: UUID(), drink: glass)])) != nil)
        let state = try #require(host.receive(.init(commands: [add(glass)])))
        #expect(host.journal.log.events.isEmpty)
        #expect(state.drinks.isEmpty)
        #expect(state.acknowledged.contains(glass))
    }

    @Test func aDrinkIsRemovedFromTheJournal() throws {
        let event = IntakeEvent(id: glass, date: at(15, 9), amountMl: 250)
        let host = try FakeWatchHost(events: [event])
        let gesture = UUID()
        let state = try #require(host.receive(.init(commands: [.remove(id: gesture, drink: glass)])))
        #expect(host.journal.log.events.isEmpty)
        #expect(host.journal.log.deletedIDs[glass.uuidString] != nil)
        #expect(state.acknowledged == [gesture])
        #expect(state.snapshot.currentMl == 0)
    }

    /// Bu à 23:59:58, annulé après minuit : `known` couvre tout le journal.
    @Test func yesterdaysDrinkCancelledAfterMidnightLeavesTheJournal() throws {
        let host = try FakeWatchHost()
        host.clock.now = at(15, 23, 59, 59)
        #expect(host.receive(.init(commands: [add(glass, at: at(15, 23, 59, 58))])) != nil)
        host.clock.now = at(16, 0, 0, 2)
        let state = try #require(host.receive(.init(commands: [.remove(id: UUID(), drink: glass)])))
        #expect(host.journal.log.events.isEmpty)
        #expect(state.drinks.isEmpty)
    }

    @Test func anEmptyOutboxAsksForTheState() throws {
        let host = try FakeWatchHost(events: [IntakeEvent(id: glass, date: at(15, 9), amountMl: 250)])
        #expect(host.receive(.init(commands: []))?.drinks.map(\.id) == [glass])
    }

    /// Écrire l'instantané recharge les widgets, un nombre limité de fois par
    /// jour : une demande d'état ou un doublon n'y touche pas.
    @Test func nothingNewWritesNothing() throws {
        let host = try FakeWatchHost(events: [IntakeEvent(date: at(15, 8), amountMl: 500)])
        #expect(host.receive(.init(commands: [])) != nil)
        #expect(host.confirmedAtFlush.isEmpty)
        let outbox = WatchOutbox(commands: [add(glass)])
        #expect(host.receive(outbox) != nil)
        #expect(host.confirmedAtFlush.count == 1)
        #expect(host.receive(outbox)?.acknowledged == [glass])
        #expect(host.confirmedAtFlush.count == 1)
        #expect(host.receive(.init(commands: [.remove(id: UUID(), drink: glass)])) != nil)
        #expect(host.confirmedAtFlush.count == 2)
    }

    /// Une bascule de jour ou une touche du widget vient de demander une
    /// écriture : l'app peut se rendormir avant son délai.
    @Test func aWriteAlreadyWaitingIsDoneAtOnce() throws {
        let host = try FakeWatchHost()
        host.hasPendingWrites = true
        #expect(host.receive(.init(commands: [])) != nil)
        #expect(host.confirmedAtFlush.count == 1)
    }

    /// L'appui long en cours n'est pas encore une prise : la montre recevrait
    /// un total que sa liste n'explique pas, puis le verre une seconde fois.
    @Test func theHoldInProgressIsLeftOut() throws {
        let host = try FakeWatchHost(events: [IntakeEvent(id: glass, date: at(15, 9), amountMl: 250)])
        host.holdMl = 100
        #expect(host.shownSnapshot(now: at(15, 12)).currentMl == 350)
        let state = try #require(host.watchState(now: at(15, 12)))
        #expect(state.snapshot.currentMl == 250)
        #expect(state.snapshot.weekHistory.map(\.amountMl) == [250])
        #expect(counted(state) == 250)
    }

    /// Un verre noté au poignet n'apprend rien sur les widgets de l'iPhone.
    @Test func aWatchDrinkDoesNotCountAsAWidgetTap() throws {
        let host = try FakeWatchHost()
        host.pendingDrinks.enqueue(PendingDrink(date: at(15, 10), amountMl: 200, id: UUID()))
        #expect(host.receive(.init(commands: [add(glass)])) != nil)
        #expect(host.journal.log.events.count == 2)
        #expect(host.widgetDrinks == 1)
    }

    // MARK: - Accueil de l'iPhone pas encore fait

    /// La montre ouverte avant l'iPhone : sans état, elle garde sa phrase
    /// d'accueil. Avec 2 L par défaut, elle noterait un verre.
    @Test func noStateIsGivenBeforeTheOnboarding() throws {
        let host = try FakeWatchHost(isSettled: false)
        #expect(host.watchState(now: host.clock.now) == nil)
        host.watchDefaults.set(true, forKey: OnboardingGate.completedKey)
        #expect(host.watchState(now: host.clock.now) != nil)
    }

    /// Un verre au journal ferait croire l'app déjà réglée : l'accueil ne
    /// s'ouvrirait plus. La montre garde sa file et la renvoie ensuite.
    @Test func aWatchDrinkDoesNotReplaceTheOnboarding() throws {
        let host = try FakeWatchHost(isSettled: false)
        let outbox = WatchOutbox(commands: [add(glass)])
        #expect(host.receive(outbox) == nil)
        #expect(host.journal.log.events.isEmpty)
        #expect(host.pendingDrinks.waiting.isEmpty)
        #expect(!host.onboardingIsSettled)
        host.watchDefaults.set(true, forKey: OnboardingGate.completedKey)
        let state = try #require(host.receive(outbox))
        #expect(state.acknowledged == [glass])
        #expect(state.snapshot.currentMl == 250)
    }

    /// App réglée sans passer par l'accueil : prises, objectif ou touches,
    /// d'ici ou d'iCloud. Le drapeau de l'accueil y reste faux.
    @Test(arguments: ["prises", "targetMl", "quickPresets"])
    func anAppAlreadySetUpAnswersTheWatch(_ source: String) throws {
        let events = source == "prises" ? [IntakeEvent(date: at(14, 9), amountMl: 250)] : []
        let host = try FakeWatchHost(events: events, isSettled: false)
        if source == "targetMl" { host.watchDefaults.set(2500.0, forKey: source) }
        if source == "quickPresets" { host.watchDefaults.set(QuickPresetStorage.encode([.water(250)]), forKey: QuickPresetStorage.key) }
        #expect(host.watchState(now: host.clock.now) != nil)
        #expect(host.receive(.init(commands: [add(glass)]))?.acknowledged == [glass])
    }

    /// Dernière prise retirée au poignet, sans autre réglage : le retrait est
    /// confirmé, et la montre n'est pas mise de côté ensuite.
    @Test func anEmptiedJournalStillAnswersTheWatch() throws {
        let host = try FakeWatchHost(events: [IntakeEvent(id: glass, date: at(15, 9), amountMl: 250)], isSettled: false)
        // La montre a reçu la prise avant de la retirer.
        #expect(host.watchState(now: host.clock.now)?.drinks.map(\.id) == [glass])
        let gesture = UUID()
        let state = try #require(host.receive(.init(commands: [.remove(id: gesture, drink: glass)])))
        #expect(state.acknowledged == [gesture])
        #expect(host.journal.log.events.isEmpty)
        #expect(host.watchState(now: host.clock.now) != nil)
        #expect(host.receive(.init(commands: [add(UUID())])) != nil)
    }

    /// « Terminé » sans rien changer n'écrit aucun réglage : l'état part quand même.
    @Test func finishingTheOnboardingSendsTheState() {
        let app = SourceCatalog.source("HydroBariOS/HydroBariOSApp.swift")
        #expect(app.contains(#/set\(true, forKey: OnboardingGate\.completedKey\)\s+(?://[^\n]*\s+)*manager\.syncToAppGroup\(\)/#))
    }

    // MARK: - Boisson perso pas encore rendue par iCloud

    /// Elle attend dans la file : confirmée, affichée, comptée à 100 %, et son
    /// retrait la retire de la file.
    @Test func aWaitingDrinkIsShownThenRemovedFromTheQueue() throws {
        let host = try FakeWatchHost()
        host.recovering = true
        let state = try #require(host.receive(.init(commands: [add(glass, drinkID: "kombucha")])))
        #expect(host.journal.log.events.isEmpty)
        #expect(state.acknowledged == [glass])
        #expect(state.drinks.map(\.id) == [glass])
        #expect(state.snapshot.currentMl == 250)
        #expect(counted(state) == 250)

        let after = try #require(host.receive(.init(commands: [.remove(id: UUID(), drink: glass)])))
        #expect(host.pendingDrinks.waiting.isEmpty)
        #expect(after.drinks.isEmpty)
        #expect(after.snapshot.currentMl == 0)
    }

    /// Une prise en attente datée d'hier n'est pas dans le total du jour, donc
    /// pas dans la liste non plus ; ni un niveau de gourde, ni une quantité
    /// que l'instantané refuse.
    @Test func onlyDrinksCountedInTheTotalAreListed() throws {
        let host = try FakeWatchHost(events: [IntakeEvent(date: at(14, 20), amountMl: 500),
                                              IntakeEvent(date: at(15, 8), amountMl: 300, drinkID: "coffee", factor: 0.8)])
        let queue = host.pendingDrinks
        queue.enqueue(PendingDrink(date: at(14, 23, 59), amountMl: 330, drinkID: "kombucha", id: UUID()))
        queue.enqueue(PendingDrink(date: at(15, 10), amountMl: 200, drinkID: "kombucha", id: glass))
        queue.enqueue(PendingDrink(date: at(15, 10), amountMl: 100, drinkID: "coffee", id: UUID()))
        queue.enqueue(PendingDrink(date: at(15, 10), amountMl: 750, bottle: 1, bottleCapacityMl: 750, id: UUID()))
        queue.enqueue(PendingDrink(date: at(15, 10), amountMl: 9000, drinkID: "kombucha", id: UUID()))
        // L'horloge avançait au moment du tap : la prise compte à maintenant.
        queue.enqueue(PendingDrink(date: at(16, 1), amountMl: 50, id: UUID()))
        let state = try #require(host.watchState(now: at(15, 12)))
        #expect(state.drinks.count == 4)
        #expect(state.drinks.map(\.date) == [at(15, 12), at(15, 10), at(15, 10), at(15, 8)])
        #expect(state.snapshot.currentMl == 570)
        #expect(counted(state) == 570)
    }

    // MARK: - Journal qui ne s'écrit pas

    @Test func anUnreadableJournalConfirmsNothingUntilItReturns() throws {
        let host = try FakeWatchHost()
        host.setPermissions(0, of: host.file.fileURL)
        host.loadLog()
        #expect(host.journal.isUnavailable)
        let outbox = WatchOutbox(commands: [add(glass)])
        #expect(host.receive(outbox) == nil)
        #expect(host.watchState(now: at(15, 12)) == nil)
        #expect(host.watchDefaults.stringArray(forKey: WatchLinkKeys.acknowledged) == nil)
        #expect(host.pendingDrinks.waiting.isEmpty)

        host.setPermissions(0o644, of: host.file.fileURL)
        #expect(host.receive(outbox)?.acknowledged == [glass])
        #expect(host.journal.log.events.map(\.id) == [glass])
    }

    /// Journal d'une version plus récente : rien n'est confirmé, mais l'état
    /// se lit. Le total ignore alors la file, la liste aussi.
    @Test func aNewerJournalConfirmsNothingButIsShown() throws {
        let host = try FakeWatchHost()
        host.journal.replaceLog(.placeholder(forNewerVersion: 4), persist: false)
        host.pendingDrinks.enqueue(PendingDrink(date: at(15, 10), amountMl: 200, id: UUID()))
        #expect(host.receive(.init(commands: [add(glass)])) == nil)
        #expect(host.watchDefaults.stringArray(forKey: WatchLinkKeys.acknowledged) == nil)
        let state = try #require(host.watchState(now: at(15, 12)))
        #expect(state.drinks.isEmpty)
        #expect(state.snapshot.currentMl == 0)
    }

    /// Disque plein : le verre n'est qu'en mémoire. Confirmé, il ne serait
    /// plus nulle part après un arrêt de l'app.
    @Test func aDrinkThatCouldNotBeSavedIsNotConfirmed() throws {
        let host = try FakeWatchHost()
        let outbox = WatchOutbox(commands: [add(glass)])
        host.setPermissions(0o555, of: host.file.directory)
        #expect(host.receive(outbox) == nil)
        // Toujours refusé au renvoi, où plus rien n'est à ajouter.
        #expect(host.receive(outbox) == nil)
        #expect(host.watchDefaults.stringArray(forKey: WatchLinkKeys.acknowledged) == nil)

        host.setPermissions(0o755, of: host.file.directory)
        #expect(host.receive(outbox)?.acknowledged == [glass])
        #expect(FakeWatchHost(restarting: host).journal.log.events.map(\.id) == [glass])
    }

    // MARK: - Arrêt de l'app entre deux étapes

    enum Stop: CaseIterable { case received, queued, taken, logged, removed }

    /// Rien n'a été confirmé avant l'arrêt : la montre renvoie toute sa file,
    /// et chaque verre finit compté une fois, le verre annulé jamais.
    @Test(arguments: Stop.allCases)
    func aStopBetweenTwoStepsNeitherLosesNorDoublesADrink(stop: Stop) throws {
        let old = IntakeEvent(date: at(15, 8), amountMl: 500)
        let host = try FakeWatchHost(events: [old])
        let outbox = WatchOutbox(commands: [add(glass), .remove(id: UUID(), drink: old.id)])
        let drink = PendingDrink(date: at(15, 9), amountMl: 250, id: glass)
        if stop != .received { host.pendingDrinks.enqueue(drink) }
        // Sorti de la file, pas encore écrit au journal.
        if stop == .taken { _ = host.pendingDrinks.consume(now: at(15, 12)) }
        if stop == .logged || stop == .removed { _ = host.applyPendingWidgetDrinks() }
        if stop == .removed { host.removeEvent(id: old.id) }

        let restarted = FakeWatchHost(restarting: host)
        let state = try #require(restarted.receive(outbox))
        #expect(restarted.journal.log.events.map(\.id) == [glass])
        #expect(state.snapshot.currentMl == 250)
        #expect(state.acknowledged == outbox.commands.map(\.id))
        #expect(FakeWatchHost(restarting: restarted).journal.log.events.map(\.id) == [glass])
    }

    /// Les confirmations sont gardées avant l'écriture de l'instantané, qui
    /// déclenche l'envoi du contexte.
    @Test func gesturesAreConfirmedBeforeTheSnapshotIsWritten() throws {
        let host = try FakeWatchHost()
        #expect(host.receive(.init(commands: [add(glass)])) != nil)
        #expect(host.confirmedAtFlush.last == [glass.uuidString])
    }

    // MARK: - Confirmations et dates

    @Test func confirmationsSurviveARestartAndStopAt200() throws {
        let host = try FakeWatchHost()
        #expect(host.receive(.init(commands: [add(glass)])) != nil)
        let others = (0..<199).map { _ in UUID() }
        let restarted = FakeWatchHost(restarting: host)
        var state = try #require(restarted.receive(.init(commands: others.map { add($0, ml: 1) })))
        #expect(state.acknowledged == [glass] + others)
        let last = UUID()
        state = try #require(restarted.receive(.init(commands: [add(last, ml: 1)])))
        #expect(state.acknowledged == others + [last])
    }

    @Test func anOutboxLongerThan200IsConfirmedInFull() throws {
        let host = try FakeWatchHost()
        let ids = (0..<300).map { _ in UUID() }
        let state = try #require(host.receive(.init(commands: ids.map { add($0, ml: 5) })))
        #expect(state.acknowledged == ids)
        #expect(state.snapshot.currentMl == 1500)
    }

    /// Même compteur pour tous les envois, gardé d'un lancement à l'autre,
    /// même si l'horloge recule.
    @Test func sendingDatesAlwaysGrow() throws {
        let host = try FakeWatchHost()
        let first = try #require(host.watchState(now: at(15, 12)))
        let second = try #require(host.receive(.init(commands: [])))
        let third = try #require(FakeWatchHost(restarting: host).watchState(now: at(13, 12)))
        #expect(first.sentAt < second.sentAt)
        #expect(second.sentAt < third.sentAt)
    }

    // MARK: - Taille et complication

    /// WatchConnectivity refuse un message de plus de 65 536 octets : une
    /// journée très chargée et 200 confirmations restent loin dessous.
    @Test func aBusyDayFitsInOneMessage() throws {
        let events = (0..<60).map { IntakeEvent(date: at(15, 8, $0), amountMl: 123.456, drinkID: "coffee", factor: 0.85) }
        let host = try FakeWatchHost(events: events)
        #expect(host.receive(.init(commands: (0..<200).map { _ in .remove(id: UUID(), drink: UUID()) })) != nil)
        let state = try #require(host.watchState(now: at(15, 12)))
        #expect(state.drinks.count == 60)
        #expect(state.acknowledged.count == 200)
        let data = try #require(WatchPayload.encode(state).values.first as? Data)
        #expect(data.count < 40_000)
    }

    private func complication(of host: FakeWatchHost) -> WatchComplicationMark {
        WatchComplicationMark(defaults: host.watchDefaults, calendar: utc)
    }

    private func state(of host: FakeWatchHost, at date: Date = at(15, 12)) throws -> WatchState {
        host.clock.now = date
        return try #require(host.watchState(now: date))
    }

    /// La complication ne se réveille que si ce qu'elle montre change ; un
    /// nouveau jour compte comme un changement.
    @Test func theComplicationIsSentOnlyWhatItDoesNotShow() throws {
        let host = try FakeWatchHost(events: [IntakeEvent(date: at(15, 9), amountMl: 500)])
        let mark = complication(of: host)
        func isNews(_ date: Date = at(15, 12)) throws -> Bool {
            let state = try state(of: host, at: date)
            defer { mark.noteShown(state) }
            return mark.isNews(state)
        }
        #expect(try isNews())
        #expect(try !isNews(at(15, 13)))
        host.journal.add(amountMl: 250, goalMl: 2000)
        #expect(try isNews())
        // Même pourcentage, autre objectif : le total écrit à côté change.
        host.journal.add(amountMl: 750, goalMl: 2000)
        host.targetMl = 4000
        #expect(try isNews())
        host.unit = "oz"
        #expect(try isNews())
        host.streak = StreakSnapshot(current: 3, todayRegular: false, paused: false, computedOn: at(15, 9))
        #expect(try isNews())
        // Recalculée, la même série ne se voit pas.
        host.streak?.computedOn = at(15, 12)
        #expect(try !isNews())
        host.streak = StreakSnapshot(current: 3, todayRegular: true, paused: false)
        #expect(try isNews())
        #expect(try isNews(at(16, 9)))
        #expect(try isNews(at(17, 9)))
        #expect(try !isNews(at(17, 10)))
    }

    @Test func theGoalAloneIsNews() throws {
        let host = try FakeWatchHost()
        let mark = complication(of: host)
        mark.noteShown(try state(of: host))
        host.targetMl = 2500
        // 0 % avant comme après.
        #expect(mark.isNews(try state(of: host)))
    }

    /// L'entrée de minuit est déjà dessinée : un objectif changé pour demain
    /// ne se verrait sinon qu'au prochain envoi. Les jours d'après attendent.
    @Test func theGoalOfTomorrowIsNews() throws {
        let host = try FakeWatchHost()
        let mark = complication(of: host)
        host.goalsAhead = ["2026-09-16": 2000]
        mark.noteShown(try state(of: host))
        host.goalsAhead = ["2026-09-16": 2000, "2026-09-17": 1500]
        #expect(mark.isNews(try state(of: host)) == false)
        host.goalsAhead = ["2026-09-16": 1500]
        #expect(mark.isNews(try state(of: host)))
    }

    /// Un verre noté au poignet : la réponse a déjà mis la montre à jour,
    /// l'envoi groupé qui suit ne dépense rien.
    @Test func whatTheWatchGotAsAReplyIsNotSentToItsComplication() throws {
        let host = try FakeWatchHost()
        let mark = complication(of: host)
        mark.noteShown(try state(of: host))
        let reply = try #require(host.receive(.init(commands: [add(glass)])))
        #expect(mark.isNews(reply))
        mark.noteReply(reply, to: .init(commands: [add(glass)]))
        #expect(mark.isNews(try state(of: host, at: at(15, 12, 0, 1))) == false)
    }

    /// Une simple demande d'état : la montre ne la répétera pas si la réponse
    /// se perd, la complication resterait en retard.
    @Test func aReplyToAnEmptyQueueMayBeLost() throws {
        let host = try FakeWatchHost()
        let mark = complication(of: host)
        let reply = try #require(host.receive(.init(commands: [])))
        mark.noteReply(reply, to: .init(commands: []))
        #expect(mark.isNews(reply))
    }

    /// Un envoi raté : l'état suivant repart, même identique.
    @Test func aFailedTransferIsSentAgain() throws {
        let host = try FakeWatchHost()
        let mark = complication(of: host)
        let state = try state(of: host)
        mark.noteShown(state)
        mark.transferFailed(state)
        #expect(mark.isNews(state))
    }

    /// Un envoi annulé par un plus récent échoue après lui : le récent, lui, part.
    @Test func aReplacedTransferForgetsNothing() throws {
        let host = try FakeWatchHost()
        let mark = complication(of: host)
        let old = try state(of: host)
        mark.noteShown(old)
        host.journal.add(amountMl: 500, goalMl: 2000)
        let recent = try state(of: host)
        mark.noteShown(recent)
        mark.transferFailed(old)
        #expect(!mark.isNews(recent))
    }

    /// App de la montre ou complication retirée puis remise : elle est vide.
    @Test(arguments: [(true, true, false), (false, true, true), (true, false, true)])
    func aMissingComplicationForgetsWhatItShowed(isInstalled: Bool, isEnabled: Bool, forgets: Bool) throws {
        let host = try FakeWatchHost()
        let mark = complication(of: host)
        let state = try state(of: host)
        mark.noteShown(state)
        mark.watchStateChanged(isAppInstalled: isInstalled, isComplicationEnabled: isEnabled)
        #expect(mark.isNews(state) == forgets)
    }
}

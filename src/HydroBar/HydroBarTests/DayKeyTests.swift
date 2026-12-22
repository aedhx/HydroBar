//
//  DayKeyTests.swift
//  HydroBarTests
//
//  Une journée a la même clé quel que soit le calendrier de l'appareil.
//

import Foundation
import Testing
@testable import HydroBar

private func calendar(_ identifier: Calendar.Identifier) -> Calendar {
    var calendar = Calendar(identifier: identifier)
    calendar.timeZone = TimeZone(identifier: "Asia/Bangkok")!
    return calendar
}

/// 15 septembre 2026, 9 h à Bangkok.
private let day = calendar(.gregorian).date(from: DateComponents(year: 2026, month: 9, day: 15, hour: 9))!

/// La clé des premières versions : les chiffres du calendrier de l'utilisateur.
private func oldKey(_ date: Date, _ calendar: Calendar) -> String {
    let parts = calendar.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
}

/// Chaque jour du 1er janvier 2025 à un an après `day`.
private let everyDay: [Date] = {
    let gregorian = calendar(.gregorian)
    let first = gregorian.date(from: DateComponents(year: 2025, month: 1, day: 1))!
    return (0..<980).map { gregorian.date(byAdding: .day, value: $0, to: first)! }
}()

private let regional: [Calendar.Identifier] = [.buddhist, .japanese, .republicOfChina, .persian, .hebrew]
private let islamic: [Calendar.Identifier] = [.islamic, .islamicCivil, .islamicTabular, .islamicUmmAlQura]
private let others: [Calendar.Identifier] = [.indian, .coptic, .ethiopicAmeteMihret, .ethiopicAmeteAlem]

@Suite struct DayKeyTests {
    @Test(arguments: [Calendar.Identifier.gregorian, .iso8601, .chinese] + regional + islamic + others)
    func everyCalendarGivesTheSameKey(_ identifier: Calendar.Identifier) throws {
        let user = calendar(identifier)
        #expect(IntakeLog.dayKey(for: day, calendar: user) == "2026-09-15")
        #expect(DailyCelebration.dayKey(for: day, calendar: user) == "2026-09-15")
        let back = try #require(DayPlan.date(fromKey: "2026-09-15", calendar: user))
        #expect(back == user.startOfDay(for: day))
        #expect(StreakPauses.date(fromDayKey: "2026-09-15", calendar: user) == back)
    }

    // MARK: - Une clé

    @Test func oldKeysAreConvertedOnce() {
        let thai = calendar(.buddhist)
        #expect(DayKey.repaired("2569-09-15", calendar: thai, now: day) == "2026-09-15")
        #expect(DayKey.repaired("2026-09-15", calendar: thai, now: day) == nil)
        // L'utilisateur est repassé au calendrier grégorien depuis.
        #expect(DayKey.repaired("2569-09-15", calendar: calendar(.gregorian), now: day) == "2026-09-15")
        #expect(DayKey.repaired("0008-09-15", calendar: calendar(.gregorian), now: day) == "2026-09-15")
        #expect(DayKey.repaired("n'importe quoi", calendar: thai, now: day) == nil)
        #expect(DayKey.repaired("9999-01-01", calendar: thai, now: day) == nil)
        // Un jour qui n'existe pas ne devient pas le suivant.
        #expect(DayKey.repaired("2569-02-30", calendar: thai, now: day) == nil)
    }

    /// Chaque jour, dans le calendrier qui l'a écrit et une fois revenu au
    /// grégorien : le bon jour, et plus rien à changer ensuite.
    @Test(arguments: regional)
    func everyOldKeyFindsItsRealDay(_ identifier: Calendar.Identifier) {
        let user = calendar(identifier), gregorian = calendar(.gregorian)
        let wrong = everyDay.filter { date in
            let old = oldKey(date, user), right = oldKey(date, gregorian)
            return DayKey.repaired(old, calendar: user, now: day) != right
                || DayKey.repaired(old, calendar: gregorian, now: day) != right
                || DayKey.repaired(right, calendar: user, now: day) != nil
        }
        #expect(wrong.isEmpty)
    }

    /// Les calendriers islamiques diffèrent d'un jour ou deux : sans le
    /// calendrier qui l'a écrite, la clé reste.
    @Test(arguments: islamic + others)
    func aKeyNobodyCanPlaceStays(_ identifier: Calendar.Identifier) {
        let user = calendar(identifier), gregorian = calendar(.gregorian)
        let wrong = everyDay.filter { date in
            let old = oldKey(date, user)
            return DayKey.repaired(old, calendar: user, now: day) != oldKey(date, gregorian)
                || DayKey.repaired(old, calendar: gregorian, now: day) != nil
        }
        #expect(wrong.isEmpty)
    }

    /// Même année que le calendrier national indien, autres mois : lue comme
    /// telle, le 15 septembre deviendrait le 26 août. Certains jours y sont
    /// redoublés : leur clé reste.
    @Test func keysFromTheIndianRegionalCalendarsNeverMoveToAWrongDay() {
        guard #available(macOS 26, iOS 26, *) else { return }
        let gregorian = calendar(.gregorian)
        for identifier in [Calendar.Identifier.telugu, .marathi, .kannada, .tamil] {
            let user = calendar(identifier)
            // 2026 et un mois : ces calendriers sont lents, et 2026 redouble un mois.
            let days = Dictionary(grouping: everyDay[365..<765]) { oldKey($0, user) }
            let wrong = days.filter { key, dates in
                let own = DayKey.repaired(key, calendar: user, now: day)
                return DayKey.repaired(key, calendar: gregorian, now: day) != nil
                    || (dates.count == 1 ? own != nil && own != oldKey(dates[0], gregorian) : own != nil)
            }
            #expect(wrong.isEmpty, "\(identifier) : \(wrong.count)")
            // Le tamoul est solaire : aucun jour n'y est redoublé.
            #expect(days.values.contains { $0.count > 1 } == (identifier != .tamil), "\(identifier)")
            let read = days.keys.filter { DayKey.repaired($0, calendar: user, now: day) != nil }
            #expect(read.count > 300, "\(identifier) : \(read.count)")
        }
        // Les autres calendriers récents : aucun ne passe pour un des nôtres.
        for identifier in [Calendar.Identifier.bangla, .gujarati, .malayalam, .odia, .vikram, .dangi, .vietnamese] {
            let user = calendar(identifier)
            let read = stride(from: 0, to: everyDay.count, by: 7).map { oldKey(everyDay[$0], user) }
                .filter { DayKey.repaired($0, calendar: gregorian, now: day) != nil }
            #expect(read.isEmpty, "\(identifier) : \(read.count)")
        }
    }

    /// Mois redoublé : deux jours ont la même clé, elle reste.
    @Test func aKeySharedByTwoDaysStays() {
        let chinese = calendar(.chinese), gregorian = calendar(.gregorian)
        let days = Dictionary(grouping: everyDay) { oldKey($0, chinese) }
        #expect(days.values.contains { $0.count == 2 })
        let wrong = days.filter { key, dates in
            DayKey.repaired(key, calendar: chinese, now: day) != (dates.count == 1 ? oldKey(dates[0], gregorian) : nil)
        }
        #expect(wrong.isEmpty)
    }

    /// Y compris avant 2025 (prise oubliée, sauvegarde), où la plage
    /// plausible ne protège pas.
    @Test(arguments: [Calendar.Identifier.gregorian, .iso8601, .chinese] + regional + islamic + others)
    func aGregorianKeyIsNeverConverted(_ identifier: Calendar.Identifier) {
        let gregorian = calendar(.gregorian), user = calendar(identifier)
        let first = gregorian.date(from: DateComponents(year: 2021, month: 1, day: 1))!
        let converted = (0..<3650).map { oldKey(gregorian.date(byAdding: .day, value: $0, to: first)!, gregorian) }
            .filter { DayKey.repaired($0, calendar: user, now: day) != nil }
        #expect(converted.isEmpty)
    }

    // MARK: - Journal

    @Test func goalsMoveToTheirRealDayAndTheNewestWins() {
        let old = DayGoal(ml: 1500, setAt: day)
        let recent = DayGoal(ml: 2500, setAt: day.addingTimeInterval(60))
        var log = IntakeLog(dailyGoals: ["2569-09-15": recent, "2026-09-15": old, "2569-09-16": old])
        let changed = log.repairDayKeys(calendar: calendar(.buddhist), now: day)
        #expect(changed)
        #expect(log.dailyGoals == ["2026-09-15": recent, "2026-09-16": old])
        let changedAgain = log.repairDayKeys(calendar: calendar(.buddhist), now: day)
        #expect(!changedAgain)
    }

    @Test func aValidNewerGoalAndAnUnreadableKeyStay() {
        let old = DayGoal(ml: 1500, setAt: day)
        let recent = DayGoal(ml: 2500, setAt: day.addingTimeInterval(60))
        var log = IntakeLog(dailyGoals: ["2569-09-15": old, "2026-09-15": recent, "1448-04-02": old])
        let changed = log.repairDayKeys(calendar: calendar(.buddhist), now: day)
        #expect(changed)
        #expect(log.dailyGoals == ["2026-09-15": recent, "1448-04-02": old])
    }

    /// Copie, puis fiches à envoyer, puis journal : un arrêt entre deux étapes
    /// se rejoue au lancement suivant.
    @Test func theStoreCopiesThenAnnouncesThenSaves() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("HydroBarTests.dayKeys.\(UUID().uuidString)")
        let file = IntakeLogStore(directory: directory)
        let goal = DayGoal(ml: 1500, setAt: DayGoal.unknownDate)
        let recent = DayGoal(ml: 2500, setAt: day.wholeSeconds)
        let before = IntakeLog(events: [IntakeEvent(date: day, amountMl: 250)],
                               dailyGoals: ["2569-09-14": goal, "2569-09-15": goal, "2026-09-15": recent, "2026-09-13": goal])
        try file.save(before)
        let store = HydrationStore(log: before, persistence: file, calendar: calendar(.buddhist), now: { day })

        #expect(!store.repairDayKeys(now: day, keepingCopy: { false }, beforeSaving: { _ in Issue.record("Rien à annoncer") }))
        #expect(store.log == before)
        #expect(file.load() == .loaded(before))

        var announced: [[String]] = []
        let repaired = store.repairDayKeys(now: day, keepingCopy: store.keepCopyBeforeDayKeys) {
            announced.append($0)
            #expect(file.load() == .loaded(before))
        }
        #expect(repaired)
        // Le 15 avait déjà un objectif plus récent : rien de neuf à envoyer.
        #expect(announced == [["2026-09-14"]])
        #expect(store.log.dailyGoals == ["2026-09-13": goal, "2026-09-14": goal, "2026-09-15": recent])
        #expect(store.log.events == before.events)
        #expect(file.load() == .loaded(store.log))
        let copy = try Data(contentsOf: directory.appendingPathComponent(IntakeLogStore.beforeDayKeysFileName))
        #expect(try IntakeLogStore.decoder.decode(IntakeLog.self, from: copy) == before)
        #expect(!store.repairDayKeys(now: day, keepingCopy: { true }, beforeSaving: { _ in }))
    }

    @Test func anImportedBackupIsRepaired() throws {
        let goal = DayGoal(ml: 1500, setAt: Date(timeIntervalSince1970: 1_790_000_000))
        let data = try DataPortability.backupJSON(from: IntakeLog(dailyGoals: ["2569-09-15": goal]))
        let log = try DataPortability.readBackup(data, calendar: calendar(.gregorian), defaultGoal: 2000, now: day)
        #expect(log.dailyGoals == ["2026-09-15": goal])
    }

    // MARK: - Historique v1

    /// Le même historique, migré sur deux appareils aux calendriers
    /// différents, ne compte qu'une fois.
    @Test(arguments: [Calendar.Identifier.chinese] + regional + islamic + others)
    func theV1HistoryHasTheSameIdentityInEveryCalendar(_ identifier: Calendar.Identifier) {
        let gregorian = calendar(.gregorian)
        // Notée en partie à Bangkok, en partie à Paris (minuit, ailleurs).
        let history = (0..<40).map { offset in
            HistoryEntry(date: gregorian.date(byAdding: .day, value: -offset, to: gregorian.startOfDay(for: day))!
                            .addingTimeInterval(offset > 20 ? 5 * 3600 : 0),
                         amountMl: 1500 + Double(offset), targetMl: 2000)
        }
        func migrated(_ calendar: Calendar) -> IntakeLog {
            IntakeLog.migrating(history: history, pendingDay: day, pendingMl: 700, defaultGoal: 2000, calendar: calendar)
        }
        let reference = migrated(gregorian)
        var log = migrated(calendar(identifier))
        #expect(log.events.first { $0.amountMl == 700 }?.id == IntakeLog.legacyAggregateID(dayKey: "2026-09-15", amountMl: 700))
        #expect(log == reference)
        #expect(log.merge(reference, keepingCopy: { true }) == 0)
        #expect(log.events.count == reference.events.count)
    }

    // MARK: - Synchro

    private func goalRecord(_ key: String, _ goal: DayGoal) throws -> SyncRecord {
        try #require(SyncMapper.record(for: .goal(key), in: IntakeLog(dailyGoals: [key: goal]), setting: { _ in nil }))
    }

    private func receive(_ records: [SyncRecord], in log: IntakeLog,
                         setting: (json: String, modifiedAt: Date)? = nil) -> SyncMerge.Outcome {
        SyncMerge.apply(records, to: log, settingKeys: SyncedSettings.keys, localSetting: { _ in setting },
                        calendar: calendar(.gregorian), now: day)
    }

    @Test func aReceivedOldKeyLandsOnItsRealDay() throws {
        let goal = DayGoal(ml: 1500, setAt: Date(timeIntervalSince1970: 1_790_000_000))
        let outcome = try receive([goalRecord("2569-09-15", goal)], in: IntakeLog())
        #expect(outcome.log.dailyGoals == ["2026-09-15": goal])
        #expect(outcome.logChanged)
        // La fiche au bon nom part ; l'ancienne ne repart jamais.
        #expect(outcome.staleRemote == [.goal("2026-09-15")])
        #expect(SyncMapper.record(for: .goal("2569-09-15"), in: outcome.log, setting: { _ in nil }) == nil)
        // Reçue à nouveau : plus rien à faire, ni à dire.
        let again = try receive([goalRecord("2569-09-15", goal)], in: outcome.log)
        #expect(!again.logChanged)
        #expect(again.staleRemote.isEmpty)
    }

    /// Les deux fiches du même jour, dans les deux ordres : le réglage le plus
    /// récent reste, et part si la bonne fiche ne l'a pas.
    @Test(arguments: [true, false])
    func bothRecordsOfADayConverge(oldKeyIsNewer: Bool) throws {
        let first = DayGoal(ml: 1500, setAt: day.wholeSeconds)
        let second = DayGoal(ml: 2500, setAt: day.wholeSeconds.addingTimeInterval(60))
        let old = try goalRecord("2569-09-15", oldKeyIsNewer ? second : first)
        let valid = try goalRecord("2026-09-15", oldKeyIsNewer ? first : second)
        for records in [[old, valid], [valid, old]] {
            let outcome = receive(records, in: IntakeLog())
            #expect(outcome.log.dailyGoals == ["2026-09-15": second])
            #expect(outcome.staleRemote == (oldKeyIsNewer ? [.goal("2026-09-15")] : []))
        }
    }

    /// Un ancien appareil reste en route : sa fiche n'est pas renvoyée, sinon
    /// il perdrait ses congés, et les deux se répondraient sans fin.
    @Test func aReceivedSettingIsRepairedWithoutAnAnswer() throws {
        let plan = #"{"enabled":true,"leaveStart":"2569-09-20","leaveEnd":"2569-09-25"}"#
        let sent = try #require(String(data: JSONEncoder().encode(plan), encoding: .utf8))
        let record = SyncMapper.settingRecord(key: "dayPlan", json: sent, modifiedAt: day)
        let outcome = receive([record], in: IntakeLog())
        let update = try #require(outcome.settings.first)
        #expect(update.modifiedAt == day)
        #expect(outcome.staleRemote.isEmpty)
        let raw = try JSONDecoder().decode(String.self, from: Data(update.json.utf8))
        #expect(raw == #"{"enabled":true,"leaveEnd":"2026-09-25","leaveStart":"2026-09-20"}"#)

        let again = receive([record], in: IntakeLog(), setting: (update.json, update.modifiedAt))
        #expect(again.settings.isEmpty)
        #expect(again.staleRemote.isEmpty)
    }

    @Test func receivedPausesAreRepaired() throws {
        let pause = StreakPause(id: UUID(), startDay: "2569-09-10", endDay: "2569-09-12", reason: .travel)
        let sent = try #require(String(data: JSONEncoder().encode(JSONEncoder().encode([pause])), encoding: .utf8))
        let outcome = receive([SyncMapper.settingRecord(key: StreakPauseStore.key, json: sent, modifiedAt: day)], in: IntakeLog())
        let update = try #require(outcome.settings.first)
        let data = try JSONDecoder().decode(Data.self, from: Data(update.json.utf8))
        #expect(try JSONDecoder().decode([StreakPause].self, from: data)
            == [StreakPause(id: pause.id, startDay: "2026-09-10", endDay: "2026-09-12", reason: .travel)])
    }

    /// Le bon nom part tout de suite, une fois, et l'ancien jamais.
    @Test @MainActor func theCoordinatorSendsTheRightNameOnce() async throws {
        let h = SyncHarness()
        await h.coordinator.start()
        h.driver.clearPending()
        let record = try goalRecord("2569-09-15", DayGoal(ml: 1500, setAt: day.wholeSeconds))
        h.deliver([record])
        #expect(h.driver.pending.map(\.recordName) == ["2026-09-15"])
        #expect(h.coordinator.makeRecord(for: RecordCodec.recordID(for: .goal("2026-09-15"))) != nil)
        #expect(h.coordinator.makeRecord(for: RecordCodec.recordID(for: .goal("2569-09-15"))) == nil)
        h.driver.clearPending()
        h.deliver([record])
        #expect(h.driver.pending.isEmpty)
    }

    // MARK: - Réglages

    @Test func settingsAreRepairedWhereverTheKeyIs() throws {
        let json = #"{"dayOverrides":{"2026-09-16":"off","2569-09-15":"off","2569-09-16":"work"},"leaveStart":"2569-09-20","note":"2569-09-15T10"}"#
        let repaired = try #require(DayKey.repairedJSON(Data(json.utf8), calendar: calendar(.buddhist), now: day))
        let object = try #require(try JSONSerialization.jsonObject(with: repaired) as? [String: Any])
        // Déjà une clé juste pour ce jour : elle reste.
        #expect(object["dayOverrides"] as? [String: String] == ["2026-09-15": "off", "2026-09-16": "off"])
        #expect(object["leaveStart"] as? String == "2026-09-20")
        #expect(object["note"] as? String == "2569-09-15T10")
        #expect(DayKey.repairedJSON(repaired, calendar: calendar(.buddhist), now: day) == nil)
    }

    /// Une borne lisible, l'autre non : convertir la première seule mettrait en
    /// pause tous les jours passés, ou couperait des congés en cours.
    @Test(arguments: [("startDay", "endDay"), ("leaveStart", "leaveEnd")])
    func bothEndsOfARangeMoveTogetherOrNotAtAll(_ range: (start: String, end: String)) throws {
        func repaired(_ start: String, _ end: String) throws -> [String]? {
            let json = try JSONSerialization.data(withJSONObject: [[range.start: start, range.end: end]])
            guard let data = DayKey.repairedJSON(json, calendar: calendar(.gregorian), now: day) else { return nil }
            let object = try #require(try JSONSerialization.jsonObject(with: data) as? [[String: String]]).first
            return [try #require(object?[range.start]), try #require(object?[range.end])]
        }
        #expect(try repaired("1448-04-02", "2569-09-20") == nil)
        #expect(try repaired("2569-09-10", "1448-04-02") == nil)
        // Trop loin pour être lue sans deviner.
        #expect(try repaired("2569-09-10", "2571-09-10") == nil)
        #expect(try repaired("2569-09-10", "2569-09-20") == ["2026-09-10", "2026-09-20"])
        #expect(try repaired("2026-09-10", "2569-09-20") == ["2026-09-10", "2026-09-20"])
        #expect(try repaired("2569-09-10", "2026-09-20") == ["2026-09-10", "2026-09-20"])
    }

    /// Le reste du réglage ne dépend pas d'une période illisible.
    @Test func anUnreadableLeaveDoesNotHoldBackTheOverrides() throws {
        let json = #"{"dayOverrides":{"2569-09-15":"off"},"leaveEnd":"1448-04-02","leaveStart":"2569-09-10"}"#
        #expect(DayKey.repairedText(json, calendar: calendar(.gregorian), now: day)
            == #"{"dayOverrides":{"2026-09-15":"off"},"leaveEnd":"1448-04-02","leaveStart":"2569-09-10"}"#)
    }

    /// Chaque réglage dans son vrai format, relu par le vrai code.
    @Test func everyStoredDayIsRepaired() throws {
        let name = "HydroBarTests.dayKeySettings.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        var plan = DayPlan()
        plan.enabled = true
        plan.offGoalMl = 1733.3
        plan.dayOverrides = ["2569-09-15": .off]
        plan.leaveStart = "2569-09-20"
        plan.leaveEnd = "2569-09-25"
        defaults.set(plan.encoded(), forKey: "dayPlan")
        let pause = StreakPause(id: UUID(), startDay: "2569-09-10", endDay: "2569-09-12", reason: .sick)
        StreakPauseStore(defaults: defaults).save([pause])
        let challenge = ActiveChallenge(id: try #require(ChallengeID.allCases.first), start: day, calendar: calendar(.gregorian))
        defaults.set(challenge.encoded().replacingOccurrences(of: "2026", with: "2569"), forKey: ActiveChallenge.key)
        defaults.set(ChallengeHistory.encode([ChallengeRecord(id: "x", end: "2569-08-01", days: 6)]), forKey: ChallengeHistory.key)
        defaults.set(GoalBonusState(day: "2569-09-15", ml: 250).encoded(), forKey: GoalBonusState.key)
        defaults.set(GoalBonusDecisions(day: "2569-09-15", keys: ["heat"]).encoded(), forKey: GoalBonusDecisions.key)
        defaults.set(HeatCache(day: "2569-09-15", celsius: 31.5).encoded(), forKey: HeatCache.key)
        let plain = ["bottleDay", "lastGoalCelebrationDay", DailyCelebration.storageKey, HydrationManager.safetyDismissedKey]
        for key in plain { defaults.set("2569-09-15", forKey: key) }

        DayKey.repairSettings(in: defaults, calendar: calendar(.buddhist), now: day)

        plan.dayOverrides = ["2026-09-15": .off]
        plan.leaveStart = "2026-09-20"
        plan.leaveEnd = "2026-09-25"
        let thai = calendar(.buddhist)
        let storedPlan = DayPlan.decode(try #require(defaults.string(forKey: "dayPlan")))
        #expect(storedPlan == plan)
        #expect(storedPlan.kind(on: day, calendar: thai) == .off)
        #expect(StreakPauseStore(defaults: defaults).load()
            == [StreakPause(id: pause.id, startDay: "2026-09-10", endDay: "2026-09-12", reason: .sick)])
        #expect(ActiveChallenge.decode(try #require(defaults.string(forKey: ActiveChallenge.key))) == challenge)
        #expect(ChallengeHistory.decode(try #require(defaults.string(forKey: ChallengeHistory.key))).map(\.end) == ["2026-08-01"])
        #expect(GoalBonusState.ml(in: try #require(defaults.string(forKey: GoalBonusState.key)), on: day, calendar: thai) == 250)
        #expect(GoalBonusDecisions.load(defaults.string(forKey: GoalBonusDecisions.key), on: day, calendar: thai).keys == ["heat"])
        #expect(HeatCache.today(defaults.string(forKey: HeatCache.key), now: day, calendar: thai)?.celsius == 31.5)
        for key in plain { #expect(defaults.string(forKey: key) == "2026-09-15", "\(key)") }
    }
}

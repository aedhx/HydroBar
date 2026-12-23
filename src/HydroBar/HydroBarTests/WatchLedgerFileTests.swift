//
//  WatchLedgerFileTests.swift
//  HydroBarTests
//
//  L'état et la file sur le disque de la montre, et quand redessiner la
//  complication.
//

import Testing
import Foundation
@testable import HydroBar

struct WatchLedgerFileTests {

    private let now = Date(timeIntervalSince1970: 1_789_466_400)
    private let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func withFile(_ body: (WatchLedgerFile) throws -> Void) throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("WatchLedger-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        try body(WatchLedgerFile(directory: folder))
    }

    private func snapshot(_ total: Double = 500, target: Double = 2000, unit: String = "cl", streak: StreakSnapshot? = nil,
                          theme: String? = nil, goalsAhead: [String: Double]? = nil, at date: Date? = nil) -> HydrationSnapshot {
        HydrationSnapshot(currentMl: total, targetMl: target, unit: unit, lastUpdated: date ?? now, weekHistory: [],
                          streak: streak, goalsAhead: goalsAhead, ringTheme: theme)
    }

    private func ledger(glasses: Int) -> WatchLedger {
        var ledger = WatchLedger()
        ledger.receive(WatchState(version: 1, sentAt: now, snapshot: snapshot(), drinks: [], acknowledged: []))
        for _ in 0..<glasses { _ = ledger.add(ml: 250, drinkID: "coffee", now: now) }
        return ledger
    }

    // MARK: - Fichier

    @Test func aFirstLaunchStartsEmpty() throws {
        try withFile { file in
            let ledger = try #require(file.load())
            #expect(ledger.state == nil && ledger.outbox.commands.isEmpty)
        }
    }

    @Test func theLedgerComesBack() throws {
        try withFile { file in
            let saved = ledger(glasses: 2)
            try file.save(saved)
            let read = try #require(file.load())
            #expect(read.outbox == saved.outbox && read.state?.sentAt == now)
        }
    }

    /// Montre pas encore déverrouillée depuis son démarrage : rien ne doit
    /// passer pour un premier lancement, la file serait écrasée.
    @Test func aFileThatCannotBeReadIsNotAnEmptyLedger() throws {
        try withFile { file in
            try file.save(ledger(glasses: 1))
            try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: file.url.path)
            #expect(file.load() == nil)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.url.path)
            #expect(file.load()?.outbox.commands.count == 1)
        }
    }

    @Test func aDamagedFileIsSetAside() throws {
        try withFile { file in
            try file.save(ledger(glasses: 1))
            try Data("{".utf8).write(to: file.url)
            #expect(file.load()?.outbox.commands.isEmpty == true)
            let names = try FileManager.default.contentsOfDirectory(atPath: file.url.deletingLastPathComponent().path)
            #expect(names.count == 1 && names[0].contains("corrupt"))
        }
    }

    /// Une semaine loin de l'iPhone doit tenir dans un message.
    @Test func aLongQueueStaysSmall() throws {
        let message = WatchPayload.encode(ledger(glasses: 200).outbox)
        #expect(try PropertyListSerialization.data(fromPropertyList: message, format: .binary, options: 0).count < 60_000)
    }

    // MARK: - Complication

    private func face(_ snapshot: HydrationSnapshot) -> WatchFace { WatchFace(snapshot, at: now, calendar: utc) }

    @Test func theComplicationIsRedrawnForWhatItShows() {
        let shown = face(snapshot())
        let streak = StreakSnapshot(current: 3, todayRegular: false, paused: false, computedOn: now)
        #expect(shown != face(snapshot(750)))
        #expect(shown != face(snapshot(target: 2500)))
        #expect(shown != face(snapshot(unit: "oz")))
        #expect(shown != face(snapshot(streak: streak)))
        #expect(shown != face(snapshot(theme: "forest")))
        // L'entrée de minuit est déjà dessinée. Les jours d'après, pas encore.
        #expect(shown != face(snapshot(goalsAhead: [dayAfter(1): 1800])))
        #expect(shown == face(snapshot(goalsAhead: [dayAfter(1): 2000, dayAfter(2): 1800])))
    }

    private func dayAfter(_ days: Int) -> String {
        DayKey.string(for: utc.date(byAdding: .day, value: days, to: now)!, calendar: utc)
    }

    /// La confirmation d'un geste déjà affiché ne coûte pas un rechargement.
    @Test func theComplicationIsNotRedrawnForTheRest() {
        let morning = StreakSnapshot(current: 3, todayRegular: false, paused: false, computedOn: now)
        let later = StreakSnapshot(current: 3, todayRegular: false, paused: false, computedOn: now + 60)
        #expect(face(snapshot(500, streak: morning)) == face(snapshot(500 + 1e-10, streak: later, at: now + 60)))
    }
}

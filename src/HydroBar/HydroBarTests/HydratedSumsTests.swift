//
//  HydratedSumsTests.swift
//  HydroBarTests
//
//  Toutes les sommes passent par la part comptée (spec § 3.3). Le test de
//  garde relit les sources : aucune somme de `amountMl` hors d'IntakeLog.swift.
//

import Testing
import Foundation
@testable import HydroBar

private let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func at(day: Int = 15, _ hour: Int) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 9, day: day, hour: hour))!
}

private func coffee(_ date: Date, _ ml: Double = 250, bottle: Int? = nil) -> IntakeEvent {
    IntakeEvent(date: date, amountMl: ml, bottle: bottle, drinkID: "coffee", factor: 0.8)
}

@Test func totalsAndHistoryCountTheHydratedPart() throws {
    let log = IntakeLog(events: [coffee(at(9)), IntakeEvent(date: at(11), amountMl: 300)])
    #expect(log.total(on: at(12), calendar: utc) == 500)
    let entry = try #require(log.dailyEntries(calendar: utc, defaultGoal: 2000).first)
    #expect(entry.amountMl == 500)
    #expect(log.dailyVolumes(calendar: utc)[utc.startOfDay(for: at(12))] == 550)
}

@Test func hourlyAveragesUseTheHydratedPart() {
    let events = [coffee(at(day: 14, 9)), IntakeEvent(date: at(day: 14, 9), amountMl: 300)]
    let result = HydrationStats.hourlyAverages(events: events, days: 30, today: at(12), calendar: utc)
    #expect(result.dayCount == 1)
    #expect(result.averages[9] == 500)
}

@Test func theBottleLevelFollowsTheVolumeDrunk() {
    let events = [coffee(at(9), bottle: 1), IntakeEvent(date: at(10), amountMl: 250, bottle: 1)]
    #expect(Bottle.drunkMl(events: events, bottle: 1, on: at(12), calendar: utc) == 500)
}

// MARK: - Garde

/// `src/HydroBar`, retrouvé depuis ce fichier.
private let sourceRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
private let scannedFolders = ["HydroBarCore", "HydroBarShared", "HydroBarUI", "HydroBariOS", "HydroBar",
                              "HydroBarWidget", "HydroBarIntents", "HydroBarBrand", "HydroBarSync"]
/// Sommes de `HistoryEntry.amountMl` : une journée déjà en part comptée.
private let allowedSnippets = ["entry(on: day, in: history, calendar: calendar)?.amountMl",
                               "inMonth.reduce(0) { $0 + $1.amountMl }"]

/// Faux dans un test lancé depuis Xcode avec signature (bac à sable) : les
/// deux tests de garde sont alors sautés. La ligne de commande (TEST) les lance.
private var sourcesAreReadable: Bool {
    FileManager.default.isReadableFile(atPath: sourceRoot.appendingPathComponent("HydroBarCore/IntakeLog.swift").path)
}

private func swiftFiles() -> [URL] {
    scannedFolders.flatMap { folder -> [URL] in
        let directory = sourceRoot.appendingPathComponent(folder, isDirectory: true)
        guard let items = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil) else { return [] }
        return items.compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
    }
}

@Test(.enabled(if: sourcesAreReadable))
func noCodeSumsTheVolumeOutsideIntakeLog() throws {
    let patterns = try [#"\+=.*\bamountMl\b"#,
                        #"\+\s*\$1\.amountMl\b"#,
                        #"\\\.amountMl\)\s*\.reduce"#,
                        #"\.reduce\([^)]*\)\s*\{[^}]*\bamountMl\b"#].map { try Regex($0) }
    var offenders: [String] = []
    for file in swiftFiles() where file.lastPathComponent != "IntakeLog.swift" {
        let text = try String(contentsOf: file, encoding: .utf8)
        for (index, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            let code = line.trimmingCharacters(in: .whitespaces)
            guard !code.hasPrefix("//"), !allowedSnippets.contains(where: { code.contains($0) }) else { continue }
            if patterns.contains(where: { code.contains($0) }) {
                offenders.append("\(file.lastPathComponent):\(index + 1): \(code)")
            }
        }
    }
    #expect(offenders.isEmpty, "Sommes de amountMl hors d'IntakeLog.swift : \(offenders)")
}

@Test(.enabled(if: sourcesAreReadable))
func theGuardScansTheWholeApp() {
    // Une garde qui ne lit rien passerait toujours.
    #expect(swiftFiles().count > 50)
}

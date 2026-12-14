//
//  SyncBackupTests.swift
//  HydroBarTests
//
//  Sauvegarde automatique avant la première synchro (spec § 5.3, point 2).
//

import Testing
import Foundation
@testable import HydroBar

private let moment = Date(timeIntervalSince1970: 1_790_000_000) // 2026-09-21 14:13:20 UTC

@Test func theBackupNameCarriesTheDateAndTime() {
    #expect(SyncBackup.fileName(at: moment, timeZone: TimeZone(identifier: "UTC")!)
            == "avant-synchro-2026-09-21-141320.json")
}

@Test func theBackupGoesInTheBackupsFolderAndNeverOverwrites() throws {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("HydroBarTests.backup.\(UUID().uuidString)", isDirectory: true)
    let url = try SyncBackup.write(Data("{}".utf8), in: directory, at: moment)
    #expect(url.deletingLastPathComponent().lastPathComponent == "Backups")
    #expect(try Data(contentsOf: url) == Data("{}".utf8))
    #expect(throws: (any Error).self) {
        try SyncBackup.write(Data("[]".utf8), in: directory, at: moment)
    }
    #expect(try Data(contentsOf: url) == Data("{}".utf8))
}

//
//  SyncStatusTextTests.swift
//  HydroBarTests
//
//  Chaque état de la synchro a son libellé (spec § 7).
//

import Testing
import Foundation
@testable import HydroBar

@Test func everySyncStateHasItsOwnLabel() {
    let now = Date(timeIntervalSince1970: 1_790_000_000)
    let states: [SyncState] = [.disabled, .syncing, .upToDate(lastSync: nil), .upToDate(lastSync: now.addingTimeInterval(-120)),
                               .noAccount, .quotaFull, .newerVersionElsewhere, .accountChanged, .cloudDataDeleted, .error]
    let labels = states.map { SyncStatusText.text(for: $0, now: now) }
    #expect(Set(labels).count == states.count)
    #expect(labels.allSatisfy { !$0.isEmpty })
    // « À jour · il y a 2 min » : la date relative est dans le libellé.
    let relative = RelativeDateTimeFormatter()
    relative.unitsStyle = .short
    #expect(labels[3].contains(relative.localizedString(for: now.addingTimeInterval(-120), relativeTo: now)))
}

@Test func aLastSyncInTheFutureReadsAsNow() {
    // Une horloge en avance d'un appareil à l'autre ne doit pas afficher « dans 5 min ».
    let now = Date(timeIntervalSince1970: 1_790_000_000)
    let future = SyncStatusText.text(for: .upToDate(lastSync: now.addingTimeInterval(300)), now: now)
    let present = SyncStatusText.text(for: .upToDate(lastSync: now), now: now)
    #expect(future == present)
}

@Test func debugNamesCoverEverySyncState() {
    let now = Date(timeIntervalSince1970: 1_790_000_000)
    let names = ["disabled", "syncing", "uptodate", "noaccount", "quotafull", "newer", "accountchanged", "clouddeleted", "error"]
    let states = names.compactMap { SyncState(debugName: $0, now: now) }
    #expect(states.count == names.count)
    #expect(SyncState(debugName: "nope", now: now) == nil)
}

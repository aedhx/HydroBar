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

@Test func unknownDebugNameIsIgnored() {
    #expect(SyncState(debugName: "nope", now: Date()) == nil)
}

/// Un nom de débogage par cas, en `switch` exhaustif : un nouveau cas de
/// `SyncState` ne compile plus tant qu'il n'a pas son nom et son échantillon.
private func sample(for state: SyncState) -> (name: String, state: SyncState) {
    switch state {
    case .disabled: return ("disabled", state)
    case .syncing: return ("syncing", state)
    case .upToDate: return ("uptodate", state)
    case .noAccount: return ("noaccount", state)
    case .quotaFull: return ("quotafull", state)
    case .newerVersionElsewhere: return ("newer", state)
    case .accountChanged: return ("accountchanged", state)
    case .cloudDataDeleted: return ("clouddeleted", state)
    case .error: return ("error", state)
    }
}

private let allStates: [SyncState] = [.disabled, .syncing, .upToDate(lastSync: nil), .noAccount, .quotaFull,
                                      .newerVersionElsewhere, .accountChanged, .cloudDataDeleted, .error]

@Test func everyDebugNameBuildsItsState() {
    let now = Date(timeIntervalSince1970: 1_790_000_000)
    for state in allStates {
        let (name, _) = sample(for: state)
        let built = SyncState(debugName: name, now: now)
        #expect(built != nil, "\(name)")
        if let built { #expect(sample(for: built).name == name) }
    }
}

@Test func syncNowIsOfferedOnlyWhereItCanHelp() {
    for state in allStates {
        for enabled in [false, true] {
            for gate in [false, true] {
                let controls = SyncControls(state: state, isEnabled: enabled, gateAllows: gate)
                #expect(controls.toggleEnabled == gate)
                let blocked: Bool
                switch state {
                case .syncing, .newerVersionElsewhere, .cloudDataDeleted: blocked = true
                default: blocked = false
                }
                #expect(controls.syncNowEnabled == (enabled && gate && !blocked), "\(state) \(enabled) \(gate)")
            }
        }
    }
}

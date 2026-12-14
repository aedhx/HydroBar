//
//  SyncStatusText.swift
//  HydroBar
//
//  Ligne d'état de la section iCloud (spec § 7), iPhone et Mac.
//

import Foundation

enum SyncStatusText {
    static func text(for state: SyncState, now: Date) -> String {
        switch state {
        case .disabled:
            return String(localized: "Off", comment: "iCloud sync status: turned off")
        case .syncing:
            return String(localized: "Syncing…", comment: "iCloud sync status: in progress")
        case .upToDate(let lastSync?):
            let relative = RelativeDateTimeFormatter()
            relative.unitsStyle = .short
            return String(format: String(localized: "Up to date · %@",
                                         comment: "iCloud sync status; %@ is a relative time such as 2 min ago"),
                          relative.localizedString(for: min(lastSync, now), relativeTo: now))
        case .upToDate(nil):
            return String(localized: "Up to date", comment: "iCloud sync status without a known time")
        case .noAccount:
            return String(localized: "No iCloud Account", comment: "iCloud sync status: no account on this device")
        case .quotaFull:
            return String(localized: "iCloud Is Full", comment: "iCloud sync status: storage quota exceeded")
        case .newerVersionElsewhere:
            return String(localized: "Update HydroBar on this device",
                          comment: "iCloud sync status: data comes from a newer version of the app")
        case .accountChanged:
            return String(localized: "Sync paused", comment: "iCloud sync status: waiting for the new account question")
        case .cloudDataDeleted:
            return String(localized: "iCloud data deleted · sync off",
                          comment: "iCloud sync status: the user deleted HydroBar's iCloud data, sync was turned off, local data kept")
        case .error:
            return String(localized: "Sync error", comment: "iCloud sync status: unexpected error")
        }
    }

    /// Pastille de la ligne d'état (iPhone) : jamais verte, le vert est réservé à l'objectif atteint.
    static func symbol(for state: SyncState) -> String {
        switch state {
        case .upToDate: return "checkmark.circle"
        case .syncing: return "arrow.triangle.2.circlepath"
        case .disabled: return "icloud.slash"
        case .noAccount: return "person.crop.circle.badge.exclamationmark"
        case .quotaFull: return "exclamationmark.icloud"
        case .newerVersionElsewhere: return "arrow.down.app"
        case .accountChanged: return "pause.circle"
        case .cloudDataDeleted: return "icloud.slash"
        case .error: return "exclamationmark.triangle"
        }
    }
}

//
//  SyncState.swift
//  HydroBar
//
//  État affiché de la synchro (spec § 5.1, § 7) et verrou de gratuité.
//

import Foundation

enum SyncState: Equatable {
    /// Interrupteur coupé, ou build sans iCloud (tests, CI, `-HBSync off`).
    case disabled
    case syncing
    case upToDate(lastSync: Date?)
    case noAccount
    case quotaFull
    /// Une fiche ou le journal viennent d'une version plus récente.
    case newerVersionElsewhere
    /// Un autre compte iCloud : en pause, en attendant « Fusionner » ou « Garder séparé ».
    case accountChanged
    /// L'utilisateur a effacé les données iCloud de l'app (Réglages) ou
    /// réinitialisé ses données chiffrées : la synchro s'est coupée sans rien
    /// renvoyer. Les données de l'appareil restent.
    case cloudDataDeleted
    case error

    /// `-HBSyncState <nom>` (Debug) : un état pour les captures.
    init?(debugName: String, now: Date) {
        switch debugName {
        case "disabled": self = .disabled
        case "syncing": self = .syncing
        case "uptodate": self = .upToDate(lastSync: now.addingTimeInterval(-120))
        case "noaccount": self = .noAccount
        case "quotafull": self = .quotaFull
        case "newer": self = .newerVersionElsewhere
        case "accountchanged": self = .accountChanged
        case "clouddeleted": self = .cloudDataDeleted
        case "error": self = .error
        default: return nil
        }
    }
}

/// Verrou de gratuité (spec § 2) : la synchro est gratuite. Si elle cessait
/// de l'être, ce serait le seul endroit à changer.
enum SyncEntitlement {
    static let isUnlocked = true
}

/// Sauvegarde JSON écrite avant la première synchro d'un appareil, et avant
/// de passer à un autre compte iCloud : Application Support/HydroBar/Backups/
/// avant-synchro-<date>.json. Jamais écrasée.
enum SyncBackup {
    static let folderName = "Backups"

    static func fileName(at date: Date, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd-HHmmss"
        return "avant-synchro-\(formatter.string(from: date)).json"
    }

    @discardableResult
    static func write(_ data: Data, in directory: URL, at date: Date,
                      fileManager: FileManager = .default) throws -> URL {
        let folder = directory.appendingPathComponent(folderName, isDirectory: true)
        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(fileName(at: date))
        try data.write(to: url, options: .withoutOverwriting)
        return url
    }
}

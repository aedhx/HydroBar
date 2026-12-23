//
//  WatchLedgerFile.swift
//  HydroBarCore
//
//  L'état et la file de la montre sur son disque. Un fichier plutôt que
//  UserDefaults : un fichier qu'on ne peut pas lire se distingue d'un fichier
//  absent, et la file, qui n'existe qu'ici, n'est jamais écrasée par une vide.
//

import Foundation

struct WatchLedgerFile {
    let url: URL

    init(directory: URL) {
        url = directory.appendingPathComponent("watchLedger.json")
    }

    /// - Returns: `nil` si le fichier est là mais ne se lit pas pour l'instant
    ///   (montre pas encore déverrouillée depuis son démarrage) : ne rien
    ///   écrire, et réessayer. Un fichier abîmé est mis de côté.
    func load() -> WatchLedger? {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return WatchLedger()
        } catch {
            return nil
        }
        if let ledger = try? JSONDecoder().decode(WatchLedger.self, from: data) { return ledger }
        let aside = url.appendingPathExtension("corrupt-\(UUID().uuidString)")
        guard (try? FileManager.default.moveItem(at: url, to: aside)) != nil else { return nil }
        return WatchLedger()
    }

    func save(_ ledger: WatchLedger) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(ledger).write(to: url, options: [.atomic])
    }
}

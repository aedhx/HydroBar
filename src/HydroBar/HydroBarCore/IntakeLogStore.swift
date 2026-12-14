//
//  IntakeLogStore.swift
//  HydroBar
//
//  Persistance du journal des prises. Le dossier est injecté : les tests
//  travaillent dans un dossier temporaire, l'app dans Application Support.
//

import Foundation

struct IntakeLogStore {

    static let fileName = "intakeLog.json"
    /// Ancien format, un total par jour. Lu une seule fois, pour la migration,
    /// puis laissé en place : on ne détruit pas un fichier utilisateur.
    static let legacyHistoryFileName = "historyEntries.json"

    /// Copie du fichier tel qu'il était avant la première écriture v3, faite
    /// une seule fois : on peut toujours revenir à l'app d'avant les boissons.
    static let previousVersionBackupFileName = "intakeLog.v2-backup.json"

    /// Refus d'écrire : le journal vient d'une version plus récente.
    enum WriteError: Error, Equatable {
        case newerVersion
    }

    let directory: URL
    var fileManager: FileManager
    /// Partagé par les copies de ce store : le manager lit avec l'une, le
    /// journal écrit avec l'autre.
    private let diskVersion = DiskVersion()

    init(directory: URL, fileManager: FileManager = .default) {
        self.directory = directory
        self.fileManager = fileManager
    }

    /// Application Support/HydroBar, créé au besoin.
    static func applicationSupport() -> IntakeLogStore {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return IntakeLogStore(directory: base.appendingPathComponent("HydroBar", isDirectory: true))
    }

    var fileURL: URL { directory.appendingPathComponent(Self.fileName) }
    var legacyHistoryURL: URL { directory.appendingPathComponent(Self.legacyHistoryFileName) }

    // MARK: Lecture

    enum LoadResult: Equatable {
        /// Aucun journal : premier lancement, ou migration à faire.
        case missing
        case loaded(IntakeLog)
        /// Fichier présent mais illisible, mis de côté sous ce nom (`nil` si le
        /// renommage a échoué lui aussi).
        case corrupt(backupName: String?)
        /// Écrit par une version plus récente : ni mis de côté, ni réécrit.
        /// Le journal est celui qu'on a pu lire, ou un journal vide qui porte
        /// la version du fichier.
        case newerVersion(IntakeLog)
    }

    func load() -> LoadResult {
        guard fileManager.fileExists(atPath: fileURL.path) else {
            // Rien sur le disque : aucun fichier d'avant la v3 à garder.
            diskVersion.markCurrent()
            return .missing
        }
        guard let data = try? Data(contentsOf: fileURL) else {
            return .corrupt(backupName: quarantine(fileURL))
        }
        if let version = Self.storedVersion(of: data), version > IntakeLog.currentVersion {
            let log = (try? Self.decoder.decode(IntakeLog.self, from: data))
                ?? .placeholder(forNewerVersion: version)
            return .newerVersion(log)
        }
        do {
            let log = try Self.decoder.decode(IntakeLog.self, from: data)
            if log.version < IntakeLog.currentVersion {
                keepPreviousVersion(data)
            } else {
                diskVersion.markCurrent()
            }
            return .loaded(log)
        } catch {
            return .corrupt(backupName: quarantine(fileURL))
        }
    }

    /// Version annoncée par un journal ou une sauvegarde, sans le décoder en
    /// entier : un format futur peut ne pas se lire.
    static func storedVersion(of data: Data) -> Int? {
        struct Probe: Decodable { let version: Int? }
        return (try? decoder.decode(Probe.self, from: data))?.version
    }

    /// Avant d'écraser un fichier plus ancien que la v3, s'assure que sa copie
    /// existe. Si la copie échoue, l'écriture échoue : le v2 n'est jamais perdu.
    /// Le fichier n'est relu qu'une fois : dès qu'il est en v3 (lu ou écrit
    /// ainsi), plus aucune écriture ne le relit.
    private func ensurePreviousVersionBackup() throws {
        guard !diskVersion.isCurrent else { return }
        let backup = directory.appendingPathComponent(Self.previousVersionBackupFileName)
        guard !fileManager.fileExists(atPath: backup.path) else { return }
        diskVersion.noteProbeRead()
        guard let data = try? Data(contentsOf: fileURL),
              let version = Self.storedVersion(of: data), version < IntakeLog.currentVersion
        else { return }
        try data.write(to: backup, options: [.atomic])
    }

    /// Lectures du fichier faites avant une écriture pour savoir s'il date
    /// d'avant la v3 (tests).
    var previousVersionProbeReads: Int { diskVersion.probeReads }

    private func keepPreviousVersion(_ data: Data) {
        let backup = directory.appendingPathComponent(Self.previousVersionBackupFileName)
        guard !fileManager.fileExists(atPath: backup.path) else { return }
        try? data.write(to: backup, options: [.atomic])
    }

    /// Ancien historique, ou `nil` s'il n'existe pas ou ne se lit pas. Un fichier
    /// illisible n'est pas mis de côté ici : il n'est plus jamais réécrit.
    func loadLegacyHistory() -> [HistoryEntry]? {
        guard let data = try? Data(contentsOf: legacyHistoryURL) else { return nil }
        return try? Self.decoder.decode([HistoryEntry].self, from: data)
    }

    // MARK: Écriture

    /// Écriture atomique : un fichier temporaire renommé à la fin, jamais un
    /// JSON à moitié écrit (cf. AUDIT § P3-3).
    func save(_ log: IntakeLog) throws {
        guard !log.isFromNewerVersion else { throw WriteError.newerVersion }
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        try ensurePreviousVersionBackup()
        let data = try Self.encoder.encode(log)
        try data.write(to: fileURL, options: [.atomic])
        diskVersion.markCurrent()
    }

    // MARK: Encodage partagé (export, import)

    static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    // MARK: Version du fichier sur le disque

    /// Le fichier sur le disque est-il déjà en v3 ? Une référence, pour que
    /// les copies du store le sachent toutes ; verrouillée, une écriture
    /// pouvant venir d'ailleurs que du fil principal.
    private final class DiskVersion: @unchecked Sendable {
        private let lock = NSLock()
        private var current = false
        private var reads = 0

        var isCurrent: Bool { lock.withLock { current } }
        var probeReads: Int { lock.withLock { reads } }
        func markCurrent() { lock.withLock { current = true } }
        func noteProbeRead() { lock.withLock { reads += 1 } }
    }

    // MARK: Fichier illisible

    /// Renomme le fichier en `<nom>.corrupt-<date>` pour que son contenu reste
    /// récupérable à la main, plutôt que d'être écrasé à la prochaine écriture.
    private func quarantine(_ url: URL) -> String? {
        let stamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")
        let backup = url.appendingPathExtension("corrupt-\(stamp)")
        do {
            try fileManager.moveItem(at: url, to: backup)
            return backup.lastPathComponent
        } catch {
            return nil
        }
    }
}

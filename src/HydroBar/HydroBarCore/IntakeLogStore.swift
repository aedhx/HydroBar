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

    /// Copie du journal avant qu'un total v1 en trop n'en soit retiré.
    static let beforeDedupFileName = "intakeLog.before-dedup.json"

    /// Copie du journal avant la conversion de ses clés de jour (`DayKey`).
    static let beforeDayKeysFileName = "intakeLog.before-daykeys.json"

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
        /// Des prises mal formées ont été sautées ; le fichier d'origine est
        /// déjà copié sous `copyName`, le réécrire ne perd donc rien.
        case loadedPartially(IntakeLog, skipped: Int, copyName: String)
        /// Fichier lu mais abîmé, mis de côté sous ce nom.
        case corrupt(backupName: String)
        /// Écrit par une version plus récente : ni mis de côté, ni réécrit.
        /// Le journal est celui qu'on a pu lire, ou un journal vide qui porte
        /// la version du fichier.
        case newerVersion(IntakeLog)
        /// Le fichier est là mais ne se lit pas, ou ne peut être ni copié ni
        /// mis de côté : il est resté intact, et rien ne doit l'écraser.
        case unreadable
    }

    func load() -> LoadResult {
        let data: Data
        do {
            // L'erreur, et non `fileExists` : un dossier refusé ferait passer
            // le journal pour absent.
            data = try Data(contentsOf: fileURL)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            // Rien sur le disque : aucun fichier d'avant la v3 à garder.
            diskVersion.markCurrent()
            return .missing
        } catch {
            // iPhone pas encore déverrouillé depuis son démarrage, droits,
            // disque. Ce n'est pas une corruption : on n'y touche pas, on
            // réessaiera.
            return .unreadable
        }
        if let version = Self.storedVersion(of: data), version > IntakeLog.currentVersion {
            let log = (try? Self.decoder.decode(IntakeLog.self, from: data))
                ?? .placeholder(forNewerVersion: version)
            return .newerVersion(log)
        }
        let report = LossyIntakeReport()
        let decoder = Self.decoder
        decoder.userInfo[.lossyIntakes] = report
        guard let log = try? decoder.decode(IntakeLog.self, from: data) else {
            // Mise de côté impossible : ne rien écrire par-dessus.
            guard let name = quarantine(fileURL) else { return .unreadable }
            return .corrupt(backupName: name)
        }
        if log.version < IntakeLog.currentVersion {
            keepPreviousVersion(data)
        } else {
            diskVersion.markCurrent()
        }
        guard report.skipped > 0 else { return .loaded(log) }
        let copyName = "intakeLog.partial-\(Int(Date().timeIntervalSince1970)).json"
        guard keepCopy(named: copyName) else { return .unreadable }
        return .loadedPartially(log, skipped: report.skipped, copyName: copyName)
    }

    /// Copie le fichier actuel sous `name`, une seule fois. À appeler avant une
    /// réparation : `false` si la copie n'existe pas à la sortie, et la
    /// réparation attend alors. Une copie déjà là n'est jamais remplacée :
    /// elle montre le journal d'avant la première réparation, pas d'avant les
    /// suivantes.
    @discardableResult
    func keepCopy(named name: String) -> Bool {
        let copy = directory.appendingPathComponent(name)
        if fileManager.fileExists(atPath: copy.path) { return true }
        guard fileManager.fileExists(atPath: fileURL.path) else { return true }
        // Renommée une fois complète : une copie interrompue (disque plein) ne
        // passe jamais pour la bonne au prochain essai.
        let draft = directory.appendingPathComponent(".\(name).\(UUID().uuidString)")
        do {
            try fileManager.copyItem(at: fileURL, to: draft)
            try fileManager.moveItem(at: draft, to: copy)
            return true
        } catch {
            try? fileManager.removeItem(at: draft)
            return false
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
    /// Un fichier présent mais illisible la fait échouer aussi.
    /// Le fichier n'est relu qu'une fois : dès qu'il est en v3 (lu ou écrit
    /// ainsi), plus aucune écriture ne le relit.
    private func ensurePreviousVersionBackup() throws {
        guard !diskVersion.isCurrent else { return }
        let backup = directory.appendingPathComponent(Self.previousVersionBackupFileName)
        guard !fileManager.fileExists(atPath: backup.path) else { return }
        diskVersion.noteProbeRead()
        let data: Data
        do {
            data = try Data(contentsOf: fileURL)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return
        }
        guard let version = Self.storedVersion(of: data), version < IntakeLog.currentVersion else { return }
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

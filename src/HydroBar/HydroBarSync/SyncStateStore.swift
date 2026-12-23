//
//  SyncStateStore.swift
//  HydroBar
//
//  Ce que la synchro garde entre deux lancements (spec § 5.1) : l'état
//  sérialisé du moteur et les champs système des fiches, dans Application
//  Support/HydroBar ; l'interrupteur et les repères, dans UserDefaults
//  (jamais synchronisés).
//

import Foundation

@MainActor
final class SyncStateStore {
    static let engineStateFileName = "syncEngineState.data"
    static let systemFieldsFileName = "syncRecordFields.plist"

    enum Key {
        static let enabled = JournalRecovery.enabledKey
        static let firstSyncDone = JournalRecovery.firstSyncKey
        static let backupDone = "syncBackupDone"
        static let lastSync = "syncLastSync"
        static let accountID = "syncAccountID"
        static let pendingRecordNames = "syncPendingRecordNames"
        static let cloudDataDeleted = "syncCloudDataDeleted"
        static let pendingOverflow = "syncPendingOverflow"
        static let pendingAccountID = "syncPendingAccountID"
        static let refusedRecordNames = "syncRefusedRecordNames"
        static let zoneRefused = "syncZoneRefused"
        static let knownSettingKeys = "syncKnownSettingKeys"
    }

    /// Au-delà, la file d'attente n'est plus tenue fiche par fiche : un
    /// repère demande de tout renvoyer au prochain démarrage. Sans compte
    /// iCloud, chaque prise y ajoutait un nom, sans fin, et la liste entière
    /// était réécrite à chaque fois.
    static let pendingLimit = 1000

    let directory: URL
    private let defaults: UserDefaults
    private lazy var systemFieldsByName: [String: Data] = loadSystemFields()

    init(directory: URL, defaults: UserDefaults = .standard) {
        self.directory = directory
        self.defaults = defaults
    }

    private var engineStateURL: URL { directory.appendingPathComponent(Self.engineStateFileName) }
    private var systemFieldsURL: URL { directory.appendingPathComponent(Self.systemFieldsFileName) }

    var engineState: Data? {
        get { try? Data(contentsOf: engineStateURL) }
        set {
            if let newValue {
                try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                try? newValue.write(to: engineStateURL, options: .atomic)
            } else {
                try? FileManager.default.removeItem(at: engineStateURL)
            }
        }
    }

    /// L'interrupteur « Synchroniser avec iCloud », actif par défaut.
    var isEnabled: Bool {
        get { defaults.object(forKey: Key.enabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.enabled) }
    }

    var firstSyncDone: Bool {
        get { defaults.bool(forKey: Key.firstSyncDone) }
        set {
            defaults.set(newValue, forKey: Key.firstSyncDone)
            if newValue { defaults.removeObject(forKey: JournalRecovery.recoveringKey) }
        }
    }

    /// Le journal local a été perdu depuis la dernière synchro.
    var journalWasLost: Bool {
        get { defaults.bool(forKey: JournalRecovery.lossKey) }
        set { defaults.set(newValue, forKey: JournalRecovery.lossKey) }
    }

    /// Tout est à relire après une perte du journal : l'état est vidé, et cet
    /// appareil reste connu d'iCloud (`JournalRecovery.hasSynced`) jusqu'à la
    /// fin de la récupération (`firstSyncDone`). Le repère est posé d'abord :
    /// un arrêt en cours de route ne l'oublie pas.
    func beginRecovery() {
        defaults.set(true, forKey: JournalRecovery.recoveringKey)
        clear()
        journalWasLost = false
    }

    /// Pas de compte iCloud au dernier essai : rien ne peut revenir de là.
    var accountIsMissing: Bool {
        get { defaults.bool(forKey: JournalRecovery.accountMissingKey) }
        set { defaults.set(newValue, forKey: JournalRecovery.accountMissingKey) }
    }

    /// La sauvegarde d'avant la première synchro est écrite.
    var backupDone: Bool {
        get { defaults.bool(forKey: Key.backupDone) }
        set { defaults.set(newValue, forKey: Key.backupDone) }
    }

    var lastSync: Date? {
        get { defaults.object(forKey: Key.lastSync) as? Date }
        set { defaults.set(newValue, forKey: Key.lastSync) }
    }

    /// `recordName` de l'utilisateur iCloud de la dernière synchro.
    var accountID: String? {
        get { defaults.string(forKey: Key.accountID) }
        set { defaults.set(newValue, forKey: Key.accountID) }
    }

    /// Les données iCloud de l'app ont été effacées (Réglages) ou réinitialisées
    /// pendant que la synchro tournait : elle s'est coupée. Gardé jusqu'à ce
    /// que l'utilisateur la rallume, pour le dire dans les réglages.
    var cloudDataWasDeleted: Bool {
        get { defaults.bool(forKey: Key.cloudDataDeleted) }
        set { defaults.set(newValue, forKey: Key.cloudDataDeleted) }
    }

    /// L'utilisateur iCloud qui attend « Fusionner » ou « Garder séparé ».
    /// Gardé entre deux lancements : la synchro reste en pause tant que la
    /// question n'a pas de réponse.
    var pendingAccountID: String? {
        get { defaults.string(forKey: Key.pendingAccountID) }
        set { defaults.set(newValue, forKey: Key.pendingAccountID) }
    }

    /// Les réglages que connaissait la version qui a lu iCloud ; `nil` : une
    /// version antérieure à cette liste.
    var knownSettingKeys: Set<String>? {
        get { defaults.stringArray(forKey: Key.knownSettingKeys).map(Set.init) }
        set { defaults.set(newValue?.sorted(), forKey: Key.knownSettingKeys) }
    }

    // MARK: - Champs système

    func systemFields(forRecordName name: String) -> Data? {
        systemFieldsByName[name]
    }

    /// En mémoire ; `saveSystemFields()` écrit le fichier, une fois par lot.
    func setSystemFields(_ data: Data?, forRecordName name: String) {
        systemFieldsByName[name] = data
    }

    func saveSystemFields() {
        guard let data = try? PropertyListEncoder().encode(systemFieldsByName) else { return }
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: systemFieldsURL, options: .atomic)
    }

    /// Les fiches qu'iCloud connaît déjà (reçues ou envoyées).
    var knownRecordNames: Set<String> { Set(systemFieldsByName.keys) }

    private func loadSystemFields() -> [String: Data] {
        guard let data = try? Data(contentsOf: systemFieldsURL) else { return [:] }
        return (try? PropertyListDecoder().decode([String: Data].self, from: data)) ?? [:]
    }

    // MARK: - Fiches en attente, moteur arrêté

    /// Sans doublon. Passé `pendingLimit`, la liste laisse place au repère
    /// « tout renvoyer » (`takePendingOverflow()`), qui ne grossit plus.
    func addPendingRecordNames(_ names: [String]) {
        guard !names.isEmpty, !defaults.bool(forKey: Key.pendingOverflow) else { return }
        let current = defaults.stringArray(forKey: Key.pendingRecordNames) ?? []
        var seen = Set(current)
        let added = names.filter { seen.insert($0).inserted }
        guard !added.isEmpty else { return }
        if current.count + added.count > Self.pendingLimit {
            defaults.removeObject(forKey: Key.pendingRecordNames)
            defaults.set(true, forKey: Key.pendingOverflow)
        } else {
            defaults.set(current + added, forKey: Key.pendingRecordNames)
        }
    }

    var hasPendingRecords: Bool { defaults.stringArray(forKey: Key.pendingRecordNames)?.isEmpty == false }

    func takePendingRecordNames() -> [String] {
        let names = defaults.stringArray(forKey: Key.pendingRecordNames) ?? []
        defaults.removeObject(forKey: Key.pendingRecordNames)
        return names
    }

    /// La file a débordé : tout est à renvoyer. Remis à zéro par la lecture.
    func takePendingOverflow() -> Bool {
        let overflowed = defaults.bool(forKey: Key.pendingOverflow)
        defaults.removeObject(forKey: Key.pendingOverflow)
        return overflowed
    }

    /// Tout reste à renvoyer (`takePendingOverflow()`).
    var hasPendingOverflow: Bool { defaults.bool(forKey: Key.pendingOverflow) }

    // MARK: - Fiches refusées

    /// Fiches refusées par iCloud, sans doublon, bornées comme la file
    /// d'attente : au-delà, le repère « tout renvoyer » prend le relais.
    var refusedRecordNames: [String] { defaults.stringArray(forKey: Key.refusedRecordNames) ?? [] }

    /// iCloud a refusé de créer la zone : aucune fiche ne peut partir. Gardé
    /// jusqu'à ce qu'elle soit créée.
    var zoneRefused: Bool {
        get { defaults.bool(forKey: Key.zoneRefused) }
        set { defaults.set(newValue, forKey: Key.zoneRefused) }
    }

    /// iCloud a refusé quelque chose que l'app doit encore envoyer.
    var hasRefusals: Bool { zoneRefused || !refusedRecordNames.isEmpty }

    func addRefused(_ names: [String]) {
        let all = Set(refusedRecordNames).union(names).sorted()
        guard !names.isEmpty, all != refusedRecordNames else { return }
        if all.count > Self.pendingLimit { defaults.set(true, forKey: Key.pendingOverflow) }
        defaults.set(Array(all.prefix(Self.pendingLimit)), forKey: Key.refusedRecordNames)
    }

    func removeRefused(_ names: [String]) {
        let current = refusedRecordNames
        guard !current.isEmpty, !names.isEmpty else { return }
        let left = Set(current).subtracting(names).sorted()
        if left.count != current.count { defaults.set(left, forKey: Key.refusedRecordNames) }
    }

    /// Interrupteur coupé, zone supprimée, autre compte : on repart de zéro.
    /// L'interrupteur, le compte connu, la question de compte en attente,
    /// l'avis de données effacées et les repères de perte restent.
    func clear() {
        engineState = nil
        systemFieldsByName = [:]
        try? FileManager.default.removeItem(at: systemFieldsURL)
        // Fiches refusées comprises : la prochaine première synchro renvoie tout.
        for key in [Key.firstSyncDone, Key.backupDone, Key.lastSync, Key.pendingRecordNames, Key.pendingOverflow,
                    Key.refusedRecordNames, Key.zoneRefused] {
            defaults.removeObject(forKey: key)
        }
    }
}

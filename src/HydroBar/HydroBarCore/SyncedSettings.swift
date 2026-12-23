//
//  SyncedSettings.swift
//  HydroBar
//
//  Réglages synchronisés (spec § 6). Les clés `@AppStorage` restent où elles
//  sont ; `SettingsSyncStore` observe leurs écritures (KVO sur UserDefaults),
//  les tamponne et prévient la synchro. Une valeur reçue s'écrit par
//  `applyRemote`, qui ne tamponne pas « maintenant » et ne renvoie rien.
//

import Foundation

enum SyncedSettings {
    enum ValueType {
        case double, int, bool, string
        /// Liste de chaînes (`stringArray(forKey:)`) : les jalons fêtés.
        case stringArray
        /// Données (`data(forKey:)`), en base64 dans le JSON : les pauses de la série.
        case data
    }

    /// Les 32 réglages partagés par l'iPhone et le Mac (spec § 6.2, spec
    /// Santé pour six d'entre eux, la série calme et la raison d'usage depuis
    /// la fusion, puis les pauses et les jalons fêtés, spec Accueil « Et
    /// aussi » § 7 b, puis le coach et le déclic, spec Coach § A2 et A3). Rien
    /// de ce qui vient de Santé ou de la météo n'y entre (`DeviceOnlyKeys`),
    /// ni une réponse de santé (`HealthAnswers`).
    static let registry: [String: ValueType] = [
        // Objectifs
        "targetMl": .double,
        "weekdayGoals": .string,
        // Saisie
        "quickPresets": .string,
        "selectedUnit": .string,
        "dismissedPresetSuggestions": .string,
        // Jours et horaires
        "activeHoursStart": .int,
        "activeHoursEnd": .int,
        "dayPlan": .string,
        // Gourde
        "bottleModeEnabled": .bool,
        "bottleCapacityMl": .double,
        // Rappels
        "notificationsEnabled": .bool,
        "notificationInterval": .string,
        "customNotificationMinutes": .int,
        "adaptiveReminders": .bool,
        "lastCallEnabled": .bool,
        "remindersSnoozedUntil": .double,
        "weeklySummaryEnabled": .bool,
        // Boissons
        "hiddenDrinks": .string,
        // Objectif adaptatif : seul le bonus accepté du jour (spec Santé § 4.3)
        "goalBonus": .string,
        // Programmes (spec Santé § 5)
        "programWake": .bool,
        "programBedtime": .bool,
        "programBedtimeLeadMinutes": .int,
        // Défis (spec Santé § 6.2)
        "challengeActive": .string,
        "challengeHistory": .string,
        // Série calme : l'afficher ou non (spec synchro § 6.2, après la fusion)
        "showStreak": .bool,
        // « Qu'est-ce qui vous amène ? » : la raison, et « ne plus proposer
        // d'objectif plus haut » (`UsageReasonGate`). « Avis médical » et
        // « déjà demandé » restent locaux.
        "usageReason": .string,
        "goalSuggestionsOff": .bool,
        // Série calme, suite (spec Accueil « Et aussi » § 7 b) : les pauses
        // (le plus récent gagne : « Reprendre » efface ou raccourcit) et les
        // jalons fêtés (union, `unionKeys`). « Amorcé » reste local.
        "streakPauses": .data,
        "celebratedMilestones": .stringArray,
        // Coach (spec Coach § A2, A3) : allumé ou non, les conseils acceptés
        // et refusés (un refus vaut partout), et le déclic choisi, sans son
        // texte libre (`DeviceOnlyKeys.habitCueText`).
        "coachEnabled": .bool,
        "coachLog": .string,
        "habitCue": .string,
    ]

    /// Réglages sans `@AppStorage` : les extensions du manager les lisent et
    /// les écrivent directement dans `UserDefaults.standard` (le manager n'est
    /// pas modifié). Une réception n'a rien à recharger.
    static let directKeys: Set<String> = [
        "goalBonus", "programWake", "programBedtime", "programBedtimeLeadMinutes", "challengeActive", "challengeHistory",
        "usageReason", "goalSuggestionsOff", "streakPauses", "celebratedMilestones",
        "coachEnabled", "coachLog", "habitCue",
    ]

    /// Réglages fusionnés par union plutôt que « le plus récent gagne » : des
    /// listes où rien ne se retire (un jalon fêté le reste). `SyncMerge` les
    /// unit quel que soit le tampon.
    static let unionKeys: Set<String> = [MilestoneTracker.celebratedKey]

    static var keys: Set<String> { Set(registry.keys) }

    /// La valeur stockée sous `key`, en JSON ; `nil` si la clé n'est pas
    /// synchronisée ou n'a jamais été écrite. Seule sortie vers iCloud : une
    /// réponse de santé y prend sa valeur neutre (`HealthAnswers`).
    static func json(forKey key: String, in defaults: UserDefaults) -> String? {
        guard let type = registry[key], let stored = defaults.object(forKey: key) else { return nil }
        guard let object = HealthAnswers.neutral(stored, forKey: key) else { return nil }
        let encoder = JSONEncoder()
        let data: Data?
        switch type {
        case .double: data = (object as? NSNumber).flatMap { try? encoder.encode($0.doubleValue) }
        case .int: data = (object as? NSNumber).flatMap { try? encoder.encode($0.intValue) }
        case .bool: data = (object as? NSNumber).flatMap { try? encoder.encode($0.boolValue) }
        case .string: data = (object as? String).flatMap { try? encoder.encode($0) }
        case .stringArray: data = (object as? [String]).flatMap { try? encoder.encode($0) }
        case .data: data = (object as? Data).flatMap { try? encoder.encode($0) }
        }
        return data.flatMap { String(data: $0, encoding: .utf8) }
    }

    /// `true` si `json` est une valeur du type de `key` dans le registre :
    /// `write` l'accepterait.
    static func isValid(json: String, forKey key: String) -> Bool {
        decodedValue(json: json, forKey: key) != nil
    }

    /// L'union triée de deux listes, en JSON ; `nil` si `key` ne se fusionne
    /// pas par union ou si l'un des JSON n'est pas une liste.
    static func union(_ local: String, _ remote: String, forKey key: String) -> String? {
        guard unionKeys.contains(key),
              let mine = decodedValue(json: local, forKey: key) as? [String],
              let theirs = decodedValue(json: remote, forKey: key) as? [String],
              let data = try? JSONEncoder().encode(Set(mine).union(theirs).sorted())
        else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// Une valeur reçue, ses clés de jour converties (`DayKey`) ; telle quelle
    /// s'il n'y a rien à convertir.
    static func repairingDayKeys(_ json: String, forKey key: String, calendar: Calendar, now: Date) -> String {
        guard DayKey.syncedKeys.contains(key) else { return json }
        let encoder = JSONEncoder()
        let repaired: Data?
        switch decodedValue(json: json, forKey: key) {
        case let text as String:
            repaired = DayKey.repairedText(text, calendar: calendar, now: now).flatMap { try? encoder.encode($0) }
        case let data as Data:
            repaired = DayKey.repairedJSON(data, calendar: calendar, now: now).flatMap { try? encoder.encode($0) }
        default:
            repaired = nil
        }
        return repaired.flatMap { String(data: $0, encoding: .utf8) } ?? json
    }

    /// Écrit une valeur reçue. `false` si la clé n'est pas synchronisée ou si
    /// le JSON ne correspond pas à son type.
    @discardableResult
    static func write(json: String, forKey key: String, to defaults: UserDefaults) -> Bool {
        guard let value = decodedValue(json: json, forKey: key) else { return false }
        defaults.set(value, forKey: key)
        return true
    }

    /// La valeur à ranger dans UserDefaults, du type du registre ; `nil` si la
    /// clé n'est pas synchronisée ou si le JSON ne correspond pas.
    private static func decodedValue(json: String, forKey key: String) -> Any? {
        guard let type = registry[key], let data = json.data(using: .utf8) else { return nil }
        let decoder = JSONDecoder()
        switch type {
        case .double:
            guard let value = try? decoder.decode(Double.self, from: data), value.isFinite else { return nil }
            return value
        case .int:
            return try? decoder.decode(Int.self, from: data)
        case .bool:
            return try? decoder.decode(Bool.self, from: data)
        case .string:
            return try? decoder.decode(String.self, from: data)
        case .stringArray:
            return try? decoder.decode([String].self, from: data)
        case .data:
            return try? decoder.decode(Data.self, from: data)
        }
    }
}

/// Tampons des réglages synchronisés et détection des écritures locales.
///
/// Chaque écriture d'une clé du registre, d'où qu'elle vienne (`@AppStorage`,
/// raccourcis, intentions), arrive par KVO : elle reçoit un tampon à la
/// seconde (`settingsStamps`) et `onLocalChange` est appelé avec sa clé.
///
/// **Fil principal seulement.** Toute écriture d'une clé synchronisée, dans
/// l'app comme dans une intention, se fait sur le fil principal : le KVO
/// rappelle sur le fil de l'écriture, et ni `lastJSON` ni les tampons ne sont
/// protégés. `observeValue` et `applyRemote` le vérifient
/// (`dispatchPrecondition`).
final class SettingsSyncStore: NSObject {
    static let stampsKey = "settingsStamps"

    let defaults: UserDefaults
    private let now: () -> Date
    private(set) var isObserving = false
    /// L'écriture en cours porte sa propre date : reçue, ou groupée.
    private var isDatedByCaller = false
    /// Dernier JSON vu par clé : réécrire la même valeur ne tamponne pas.
    private var lastJSON: [String: String] = [:]

    /// Appelé sur le fil principal, celui de l'écriture, après
    /// chaque écriture locale d'un réglage synchronisé.
    var onLocalChange: ((String) -> Void)?

    init(defaults: UserDefaults = .standard, now: @escaping () -> Date = Date.init) {
        self.defaults = defaults
        self.now = now
        super.init()
    }

    deinit {
        stopObserving()
    }

    func startObserving() {
        guard !isObserving else { return }
        isObserving = true
        for key in SyncedSettings.registry.keys {
            lastJSON[key] = SyncedSettings.json(forKey: key, in: defaults)
            defaults.addObserver(self, forKeyPath: key, options: [.new], context: nil)
        }
    }

    func stopObserving() {
        guard isObserving else { return }
        isObserving = false
        for key in SyncedSettings.registry.keys {
            defaults.removeObserver(self, forKeyPath: key)
        }
    }

    // Les clés de UserDefaults sont des chaînes, pas des key paths Swift :
    // le KVO par blocs ne s'applique pas ici.
    // swiftlint:disable:next block_based_kvo
    override func observeValue(forKeyPath keyPath: String?, of object: Any?,
                               change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        dispatchPrecondition(condition: .onQueue(.main))
        guard let key = keyPath, SyncedSettings.registry[key] != nil else { return }
        let json = SyncedSettings.json(forKey: key, in: defaults)
        guard json != lastJSON[key] else { return }
        lastJSON[key] = json
        guard !isDatedByCaller else { return }
        noteLocalWrite(key)
    }

    /// Tamponne `key` maintenant, toujours après la valeur qu'elle remplace,
    /// et prévient la synchro.
    func noteLocalWrite(_ key: String) {
        guard SyncedSettings.registry[key] != nil else { return }
        setStamp(now().after(stamp(forKey: key)), forKey: key)
        onLocalChange?(key)
    }

    /// Plusieurs réglages écrits comme une seule réponse : la même date pour
    /// tous, même inchangés, après toutes celles qu'elle remplace. La réponse
    /// la plus récente gagne alors en entier.
    /// - Parameter date: maintenant, sauf pour une ancienne valeur réécrite.
    func write(together keys: [String], at date: Date? = nil, _ change: () -> Void) {
        let stamp = (date ?? now()).after(keys.compactMap { self.stamp(forKey: $0) }.max())
        isDatedByCaller = true
        change()
        isDatedByCaller = false
        for key in keys where SyncedSettings.registry[key] != nil {
            setStamp(stamp, forKey: key)
            onLocalChange?(key)
        }
    }

    func stamp(forKey key: String) -> Date? {
        stamps[key].map { Date(timeIntervalSince1970: $0) }
    }

    /// Écrit une valeur reçue avec le tampon de sa fiche, sans `onLocalChange`.
    /// - Returns: `false` si la clé est inconnue ou la valeur invalide.
    @discardableResult
    func applyRemote(_ update: SyncMerge.SettingUpdate) -> Bool {
        dispatchPrecondition(condition: .onQueue(.main))
        guard SyncedSettings.registry[update.key] != nil else { return false }
        isDatedByCaller = true
        defer { isDatedByCaller = false }
        guard SyncedSettings.write(json: update.json, forKey: update.key, to: defaults) else { return false }
        HealthAnswers.didApplyRemote(update.key, in: defaults)
        HabitCue.didApplyRemote(update.key, in: defaults)
        lastJSON[update.key] = SyncedSettings.json(forKey: update.key, in: defaults)
        setStamp(update.modifiedAt, forKey: update.key)
        return true
    }

    /// La valeur d'ici est déjà celle de la fiche : seule sa date est reprise.
    func adoptStamp(_ update: SyncMerge.SettingUpdate) {
        guard SyncedSettings.registry[update.key] != nil else { return }
        setStamp(update.modifiedAt, forKey: update.key)
    }

    /// Clés synchronisées qui ont une valeur à envoyer sur cet appareil.
    var storedKeys: [String] {
        SyncedSettings.registry.keys.filter { SyncedSettings.json(forKey: $0, in: defaults) != nil }.sorted()
    }

    /// La valeur à envoyer : son JSON et son tampon (l'epoch si elle a été
    /// écrite avant cette version).
    func syncedValue(forKey key: String) -> (json: String, modifiedAt: Date)? {
        guard let json = SyncedSettings.json(forKey: key, in: defaults) else { return nil }
        return (json, stamp(forKey: key) ?? DayGoal.unknownDate)
    }

    private var stamps: [String: Double] {
        defaults.dictionary(forKey: Self.stampsKey) as? [String: Double] ?? [:]
    }

    private func setStamp(_ date: Date, forKey key: String) {
        var stamps = self.stamps
        stamps[key] = date.timeIntervalSince1970
        defaults.set(stamps, forKey: Self.stampsKey)
    }
}

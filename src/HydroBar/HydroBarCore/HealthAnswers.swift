//
//  HealthAnswers.swift
//  HydroBarCore
//
//  Les réponses qui parlent de santé ne vont pas dans iCloud (règle App Store
//  5.1.3 ii) : « Je suis un avis médical » et la raison « malade » d'une
//  pause. `SyncedSettings.json` ne laisse sortir que leur valeur neutre, même
//  si l'ancienne est encore dans les préférences.
//

import Foundation

enum HealthAnswers {
    /// Ce qui part à la place de la valeur stockée ; la même si elle ne dit
    /// rien de la santé, `nil` si on ne sait pas la lire : rien ne part.
    static func neutral(_ stored: Any, forKey key: String) -> Any? {
        switch key {
        case UsageReasonStore.reasonKey:
            return stored as? String == UsageReason.medical.rawValue ? "" : stored
        case StreakPauseStore.key:
            guard let data = stored as? Data, let pauses = decode(data) else { return nil }
            return isSick(pauses) ? encode(rested(pauses)) : data
        default:
            return stored
        }
    }

    /// Les valeurs écrites avant cette règle, au lancement et avant
    /// l'observation des réglages (`JournalHost.observeSettingsIfReadable`) :
    /// la réponse médicale passe sous sa clé locale, une pause « malade »
    /// devient « repos ». Datées juste après l'ancienne valeur : elles la
    /// remplacent dans iCloud, sans battre une réponse donnée depuis ailleurs.
    /// - Returns: les réglages à renvoyer ; aucun la fois suivante.
    static func moveOffSync(_ sync: SettingsSyncStore) -> [String] {
        let defaults = sync.defaults
        // Une valeur jamais datée part comme `DayGoal.unknownDate`.
        let oldest = DayGoal.unknownDate.addingTimeInterval(1)
        var moved: [String] = []
        if defaults.string(forKey: UsageReasonStore.reasonKey) == UsageReason.medical.rawValue {
            UsageReasonStore(defaults: defaults, sync: sync).setReason(.medical, at: oldest)
            moved += UsageReasonStore.syncedKeys
        }
        if let pauses = defaults.data(forKey: StreakPauseStore.key).flatMap(decode), isSick(pauses) {
            sync.write(together: [StreakPauseStore.key], at: oldest) {
                StreakPauseStore(defaults: defaults).save(rested(pauses))
            }
            moved.append(StreakPauseStore.key)
        }
        return moved
    }

    /// Un « faux » reçu et retenu : la personne a répondu autre chose ailleurs.
    /// Le repère d'ici s'efface, sinon un avis médical choisi plus tard sur
    /// l'autre appareil s'afficherait ici.
    static func didApplyRemote(_ key: String, in defaults: UserDefaults) {
        guard key == UsageReasonStore.suggestionsOffKey, !defaults.bool(forKey: key) else { return }
        defaults.removeObject(forKey: DeviceOnlyKeys.usageReasonMedical)
    }

    private static func decode(_ data: Data) -> [StreakPause]? {
        try? JSONDecoder().decode([StreakPause].self, from: data)
    }

    /// Clés triées : le même texte à chaque lecture, sinon il passerait pour un
    /// changement.
    private static func encode(_ pauses: [StreakPause]) -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try? encoder.encode(pauses)
    }

    private static func isSick(_ pauses: [StreakPause]) -> Bool { pauses.contains { $0.reason == .sick } }

    private static func rested(_ pauses: [StreakPause]) -> [StreakPause] {
        pauses.map { pause in
            var pause = pause
            if pause.reason == .sick { pause.reason = .rest }
            return pause
        }
    }
}

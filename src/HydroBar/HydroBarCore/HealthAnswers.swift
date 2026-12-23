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
    /// rien de la santé.
    static func neutral(_ stored: Any, forKey key: String) -> Any {
        switch key {
        case UsageReasonStore.reasonKey:
            return stored as? String == UsageReason.medical.rawValue ? "" : stored
        case StreakPauseStore.key:
            return (stored as? Data).flatMap(withoutSickness) ?? stored
        default:
            return stored
        }
    }

    /// Les valeurs écrites avant cette règle, au lancement et avant
    /// l'observation des réglages : la réponse médicale passe sous sa clé
    /// locale, une pause « malade » devient « repos ». Tamponnées maintenant,
    /// les valeurs neutres remplacent ce qu'iCloud garde encore.
    /// - Returns: les réglages à renvoyer ; aucun la fois suivante.
    static func moveOffSync(in defaults: UserDefaults, stamping sync: SettingsSyncStore) -> [String] {
        var moved: [String] = []
        if defaults.string(forKey: UsageReasonStore.reasonKey) == UsageReason.medical.rawValue {
            UsageReasonStore(defaults: defaults, sync: sync).setReason(.medical)
            moved += UsageReasonStore.syncedKeys
        }
        if let rested = defaults.data(forKey: StreakPauseStore.key).flatMap(withoutSickness) {
            defaults.set(rested, forKey: StreakPauseStore.key)
            sync.noteLocalWrite(StreakPauseStore.key)
            moved.append(StreakPauseStore.key)
        }
        return moved
    }

    /// `nil` : aucune pause « malade ». Clés triées : le même texte à chaque
    /// lecture, sinon il passerait pour un changement.
    private static func withoutSickness(_ data: Data) -> Data? {
        guard var pauses = try? JSONDecoder().decode([StreakPause].self, from: data),
              pauses.contains(where: { $0.reason == .sick }) else { return nil }
        for index in pauses.indices where pauses[index].reason == .sick { pauses[index].reason = .rest }
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try? encoder.encode(pauses)
    }
}

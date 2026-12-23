//
//  UsageReasonStore.swift
//  HydroBar
//
//  La raison choisie et le fait que la question a été posée. La raison suit
//  la synchro iCloud des réglages (`SyncedSettings`), sauf « avis médical »,
//  qui reste ici comme « déjà demandé » : l'autre appareil reçoit une raison
//  vide et « pas d'objectif plus haut » (`goalSuggestionsOff`). Les préférences sont
//  injectées (défaut : `.standard`).
//

import Foundation

struct UsageReasonStore {
    /// Valeur brute de `UsageReason`, vide pour « Non précisé », absente si
    /// la question n'a jamais reçu de réponse.
    static let reasonKey = "usageReason"
    /// Vrai dès que la question a reçu une réponse, a été passée ou écartée.
    static let askedKey = "usageReasonAsked"

    /// Vrai : ne plus proposer d'objectif plus haut, sur aucun appareil. Ne dit
    /// pas pourquoi. Seule une nouvelle réponse le remet à faux.
    static let suggestionsOffKey = "goalSuggestionsOff"
    /// Les deux moitiés synchronisées d'une réponse.
    static let syncedKeys = [reasonKey, suggestionsOffKey]

    private let defaults: UserDefaults
    /// Pour dater la réponse (`setReason`) ; `nil` : personne ne l'envoie.
    private let sync: SettingsSyncStore?

    init(defaults: UserDefaults = .standard, sync: SettingsSyncStore? = nil) {
        self.defaults = defaults
        self.sync = sync
    }

    /// `nil` sans raison, ou pour une valeur brute inconnue. Drapeau seul (posé
    /// par un autre appareil) : `nil` aussi, quelle que soit la raison restée
    /// ici. Les deux ne se contredisent donc jamais à l'écran, et choisir
    /// n'importe quelle raison est une nouvelle réponse.
    var reason: UsageReason? {
        if UsageReasonGate.isMedical(defaults: defaults) { return .medical }
        guard !UsageReasonGate.suggestionsAreOff(defaults: defaults) else { return nil }
        return defaults.string(forKey: Self.reasonKey).flatMap(UsageReason.init(rawValue:))
    }

    /// « Non précisé » reçu d'un autre appareil est aussi une réponse, le
    /// drapeau également.
    var asked: Bool {
        defaults.bool(forKey: Self.askedKey) || defaults.string(forKey: Self.reasonKey)?.isEmpty == true
            || UsageReasonGate.suggestionsAreOff(defaults: defaults)
    }

    /// Carte, Réglages, fin de l'accueil. `nil` (« Non précisé ») vide la
    /// raison sans retirer la clé : une clé absente ne s'envoie pas, et l'autre
    /// appareil garderait l'ancienne. Dans tous les cas, la question est
    /// marquée posée.
    /// - Parameter date: celle de la réponse ; maintenant par défaut.
    func setReason(_ reason: UsageReason?, at date: Date? = nil) {
        let isMedical = reason == .medical
        let write = {
            defaults.set(isMedical, forKey: DeviceOnlyKeys.usageReasonMedical)
            defaults.set(isMedical, forKey: Self.suggestionsOffKey)
            defaults.set(isMedical ? "" : reason?.rawValue ?? "", forKey: Self.reasonKey)
        }
        if let sync { sync.write(together: Self.syncedKeys, at: date, write) } else { write() }
        markAsked()
    }

    /// « Plus tard » ou « Passer » : la carte ne reviendra pas.
    func markAsked() {
        defaults.set(true, forKey: Self.askedKey)
    }

    /// « Terminé » de l'accueil : enregistre la raison (« Passer » n'en
    /// enregistre aucune) et renvoie la visibilité de la série à appliquer.
    /// Seul `track` la masque ; une série déjà masquée le reste.
    func completeOnboarding(with reason: UsageReason?, showStreak: Bool) -> Bool {
        if let reason {
            setReason(reason)
        } else {
            markAsked()
        }
        return reason?.hidesStreak == true ? false : showStreak
    }
}

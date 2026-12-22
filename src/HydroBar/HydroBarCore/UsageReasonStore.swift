//
//  UsageReasonStore.swift
//  HydroBar
//
//  La raison choisie et le fait que la question a été posée. La raison suit
//  la synchro iCloud des réglages (`SyncedSettings`) ; « déjà demandé » reste
//  propre à l'appareil. Rien d'autre n'est envoyé. Les préférences sont
//  injectées (défaut : `.standard`).
//

import Foundation

struct UsageReasonStore {
    /// Valeur brute de `UsageReason`, vide pour « Non précisé », absente si
    /// la question n'a jamais reçu de réponse.
    static let reasonKey = "usageReason"
    /// Vrai dès que la question a reçu une réponse, a été passée ou écartée.
    static let askedKey = "usageReasonAsked"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// `nil` sans raison, ou pour une valeur brute inconnue.
    var reason: UsageReason? {
        defaults.string(forKey: Self.reasonKey).flatMap(UsageReason.init(rawValue:))
    }

    /// « Non précisé » reçu d'un autre appareil est aussi une réponse.
    var asked: Bool {
        defaults.bool(forKey: Self.askedKey) || defaults.string(forKey: Self.reasonKey)?.isEmpty == true
    }

    /// Carte, Réglages, fin de l'accueil. `nil` (« Non précisé ») vide la
    /// raison sans retirer la clé : une clé absente ne s'envoie pas, et l'autre
    /// appareil garderait l'ancienne. Dans tous les cas, la question est
    /// marquée posée.
    func setReason(_ reason: UsageReason?) {
        defaults.set(reason?.rawValue ?? "", forKey: Self.reasonKey)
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

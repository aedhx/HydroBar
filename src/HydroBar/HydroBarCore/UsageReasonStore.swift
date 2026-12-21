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
    /// Valeur brute de `UsageReason`, absente si aucune raison n'a été choisie.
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

    var asked: Bool {
        defaults.bool(forKey: Self.askedKey)
    }

    /// Carte, Réglages, fin de l'accueil. `nil` (« Non précisé ») efface la
    /// raison ; dans tous les cas, la question est marquée posée.
    func setReason(_ reason: UsageReason?) {
        if let reason {
            defaults.set(reason.rawValue, forKey: Self.reasonKey)
        } else {
            defaults.removeObject(forKey: Self.reasonKey)
        }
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

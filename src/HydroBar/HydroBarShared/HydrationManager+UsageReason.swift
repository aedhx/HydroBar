//
//  HydrationManager+UsageReason.swift
//  HydroBar
//
//  « Qu'est-ce qui vous amène ? » côté app. La logique vit dans Core
//  (UsageReason, UsageReasonStore) ; ce fichier la branche. Seule la fin de
//  l'accueil touche un réglage : `track` y masque la série. La carte et les
//  Réglages ne changent que la phrase de rappel.
//

import Foundation

/// Le brouillon de l'accueil se lit et s'écrit ici (OnboardingDraft).
extension HydrationManager: OnboardingSettings {}

extension HydrationManager {
    var usageReason: UsageReason? {
        UsageReasonStore().reason
    }

    var usageReasonAsked: Bool {
        UsageReasonStore().asked
    }

    /// Carte d'Aujourd'hui et Réglages. Aucun réglage ne bouge, même pour
    /// `track`.
    func setUsageReason(_ reason: UsageReason?) {
        objectWillChange.send()
        UsageReasonStore(sync: settingsSync).setReason(reason)
    }

    /// « Plus tard » sur la carte : elle ne revient plus.
    func markUsageReasonAsked() {
        objectWillChange.send()
        UsageReasonStore().markAsked()
    }

    /// « Terminé » de l'accueil, avant que l'hôte ne le ferme : la raison
    /// est enregistrée, la question marquée posée, et la série masquée pour
    /// `track`. Jamais au simple tap sur une raison.
    func completeOnboarding(with reason: UsageReason?) {
        objectWillChange.send()
        let streakVisible = UsageReasonStore(sync: settingsSync).completeOnboarding(with: reason, showStreak: showStreak)
        if streakVisible != showStreak { setShowStreak(streakVisible) }
    }

    /// L'étape Objectif de l'accueil. Sans réponse ici, celle d'un autre
    /// appareil, reçue entre-temps, tient.
    func offersWeightSuggestion(for reason: UsageReason?) -> Bool {
        reason?.offersWeightSuggestion ?? !goalSuggestionsAreOff
    }

    /// L'accueil n'a plus lieu d'être : il est terminé, ou l'app était déjà
    /// réglée (OnboardingGate). Sur iPhone, `hasCompletedOnboarding` reste
    /// faux dans ce second cas : le drapeau seul ne suffit pas.
    var onboardingIsSettled: Bool {
        !OnboardingGate.isNeeded(in: .standard, hasEvents: !log.events.isEmpty)
    }
}

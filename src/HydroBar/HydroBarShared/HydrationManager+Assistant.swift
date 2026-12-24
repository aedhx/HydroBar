//
//  HydrationManager+Assistant.swift
//  HydroBar
//
//  « Demander » branché au journal : ce que l'assistant lit, et la prise
//  ajoutée après « Ajouter ». La phrase elle-même n'est jamais gardée.
//

import Foundation

extension HydrationManager {
    /// À relire à chaque question. La langue est celle de l'app, la région et
    /// les nombres ceux de l'appareil.
    func assistantContext(now: Date = Date()) -> Assistant.Context {
        let language = Self.assistantLanguage, locale = Locale.current
        let parser = DrinkPhraseParser(language: language, customDrinks: customDrinks.filter { !$0.archived }, presets: quickPresets,
                                       now: now, calendar: .current, locale: locale)
        return Assistant.Context(language: language, region: locale.region?.identifier ?? "", parser: parser,
                                 isMedical: isMedicalProfile, suggestionsOff: goalSuggestionsAreOff, isReadOnly: isLogReadOnly)
    }

    private static var assistantLanguage: String { Bundle.main.preferredLocalizations.first ?? "en" }

    /// À l'ouverture du champ : les listes de mots se construisent pendant la frappe.
    static func prepareAssistant() {
        let language = assistantLanguage
        Task.detached(priority: .userInitiated) { Assistant.prepare(language: language) }
    }

    /// Ne pas appeler depuis un `body` : 14 jours du journal sont relus.
    func assistantFigures(now: Date = Date()) -> AssistantFigures {
        AssistantFigures(log: log, now: now, calendar: .current, goalMl: clampedGoal(plannedGoal(on: now)), streakDays: currentStreak,
                         unit: selectedUnit, locale: .current)
    }

    /// La carte confirmée, par les mêmes chemins qu'un ajout à la main : `undo()`
    /// l'annule, et `safetyNote` prévient si c'est trop vite.
    /// - Returns: la prise, pour la plaque « Annuler » ; nil si elle est refusée
    ///   (lecture seule, quantité corrigée hors des bornes).
    @discardableResult
    func addProposal(_ proposal: DrinkPhraseParser.Proposal, now: Date = Date(), askedAt: Date? = nil) -> IntakeEvent? {
        guard HydrationLimits.single.contains(proposal.ml) else { return nil }
        let drink = drink(withID: proposal.drinkID)
        return proposal.isNow(now, askedAt: askedAt, calendar: .current) ? addDrink(amount: proposal.ml, drink: drink)
            : addPastDrink(amount: proposal.ml, at: proposal.date, drink: drink)
    }
}

extension HydrationManager {
    /// Ce dont dépendent les suggestions, lu à l'ouverture.
    func assistantSituation(now: Date = Date()) -> AssistantSuggestion.Situation {
        let calendar = Calendar.current
        let yesterday = DayMath.day(-1, after: now, calendar: calendar).map { log.events(on: $0, calendar: calendar) } ?? []
        return AssistantSuggestion.Situation(hour: calendar.component(.hour, from: now), todayIsEmpty: todayEvents.isEmpty,
                                             hasYesterday: !yesterday.isEmpty, hasCaffeine: todayCaffeine != nil,
                                             goalIsReached: GoalReach.isReached(amountMl: currentMl, goalMl: targetMl),
                                             isFollowedUp: isMedicalProfile || goalSuggestionsAreOff, isReadOnly: isLogReadOnly)
    }
}

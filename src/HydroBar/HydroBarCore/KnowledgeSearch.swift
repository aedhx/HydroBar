//
//  KnowledgeSearch.swift
//  HydroBarCore
//
//  La recherche de « Comprendre », pendant la frappe : les fiches les plus
//  proches d'abord, et l'alerte quand le texte en évoque une. Des listes de
//  mots font tout. Le texte ne vit qu'ici : ni gardé, ni envoyé, ni journalisé.
//

import Foundation

struct KnowledgeSearch: Equatable {
    /// Au-delà, ce n'est plus une recherche.
    static let maxLength = 300
    /// Une pause dans la frappe : l'alerte se montre, l'absence de fiche aussi.
    static let settleDelay: Duration = .milliseconds(400)
    /// Une plus longue : l'alerte que le texte n'évoque plus s'en va.
    static let releaseDelay: Duration = .milliseconds(1_200)

    let language: String
    /// Propositions d'objectif coupées : la fiche sur leur calcul reste cachée, et ne compte pas comme trouvée.
    var goalSuggestionsOff: Bool { didSet { if goalSuggestionsOff != oldValue { search() } } }
    var text = "" {
        didSet {
            text = uncut.take(text, limit: Self.maxLength)
            if text != oldValue { search() }
        }
    }
    private var uncut = CutText()
    /// Les plus proches d'abord, parmi les fiches permises.
    private var found: [KnowledgeCard.ID] = []
    /// Montrée seulement après une pause : un mot à moitié tapé ne la fait pas clignoter.
    private(set) var alert: HealthAlert?
    /// Quand une alerte a été lue pour la dernière fois : elle revient à l'écran, même si c'est la même.
    private(set) var alertedAt: ContinuousClock.Instant?
    /// Aucune fiche : dit après une pause, puis toutes les fiches.
    private(set) var findsNothing = false

    init(language: String, goalSuggestionsOff: Bool = false) { (self.language, self.goalSuggestionsOff) = (language, goalSuggestionsOff) }

    var isBlank: Bool { text.allSatisfy(\.isWhitespace) }

    private var allowed: [KnowledgeCard] { KnowledgeCard.visible(goalSuggestionsOff: goalSuggestionsOff) }

    /// Champ vide ou rien trouvé : toutes les fiches permises, dans leur ordre.
    var cards: [KnowledgeCard] { found.isEmpty ? allowed : found.compactMap { id in allowed.first { $0.id == id } } }

    private mutating func search() {
        let ids = Set(allowed.map(\.id))
        found = isBlank ? [] : Self.cards(for: text, language: language).filter(ids.contains)
        if isBlank { alert = nil }
        if isBlank || !found.isEmpty { findsNothing = false }
    }

    /// La frappe s'est arrêtée.
    /// - Returns: vrai si une alerte vient d'apparaître, ou d'en remplacer une autre.
    @discardableResult
    mutating func settle(at now: ContinuousClock.Instant = .now) -> Bool {
        guard !isBlank else { return false }
        findsNothing = found.isEmpty
        guard let new = HealthAlert.shown(for: uncut.searched, language: language) else { return false }
        alertedAt = now
        guard new != alert else { return false }
        alert = new
        return true
    }

    /// La frappe est arrêtée depuis plus longtemps.
    mutating func release() {
        if HealthAlert.shown(for: uncut.searched, language: language) == nil { alert = nil }
    }

    // MARK: Les fiches

    static func cards(for raw: String, language: String) -> [KnowledgeCard.ID] {
        let text = AssistantText(raw, language: language)
        var cards = KnowledgeIndex.closest(to: text)
        // Enceinte, puis le danger de trop boire : devant les repères ordinaires.
        if cards.contains(.pregnancy) { cards = [.pregnancy] + cards.filter { $0 != .pregnancy } }
        if TooMuchQuestion.isAsked(in: text) { cards = [.tooMuch] + cards.filter { $0 != .tooMuch } }
        // Puis celles dont le titre porte les mêmes mots ; un mot seul, ou inconnu, se complète aussi.
        let others = KnowledgeIndex.titled(text) + (cards.isEmpty || text.words.count < 2 ? KnowledgeIndex.completing(text) : [])
        for card in others where !cards.contains(card) { cards.append(card) }
        return cards
    }

    /// Construit d'avance les listes de mots, gardées ensuite : la première
    /// lettre n'attend pas. À appeler hors du fil principal.
    static func prepare(language: String) {
        // Un mot inconnu : la langue de l'app, puis l'anglais, sont lus en entier.
        _ = cards(for: "hydrobar", language: language)
        HealthAlert.prepare(language: language)
    }
}

extension HealthAlert {
    /// Ce qui se dit au-dessus des fiches ou du formulaire. La grossesse n'a
    /// que sa fiche.
    static func shown(for raw: String, language: String) -> HealthAlert? {
        let alert = find(in: AssistantText(raw, language: language))
        return alert == .pregnancy ? nil : alert
    }

    static func prepare(language: String) { _ = find(in: AssistantText("hydrobar", language: language)) }
}

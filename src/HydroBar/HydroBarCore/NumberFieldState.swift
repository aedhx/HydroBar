//
//  NumberFieldState.swift
//  HydroBarCore
//
//  Ce que contient un champ numérique pendant la saisie, et ce que sa
//  validation doit en faire. Sans interface (ValidatedNumberField).
//

import Foundation

struct NumberFieldState: Equatable {
    /// Ce que la validation demande au champ.
    enum Entry: Equatable {
        /// Rien à écrire.
        case unchanged
        /// Vidé, dans un champ qui l'accepte.
        case cleared
        /// Illisible ou hors bornes.
        case refused
        case value(Double)
    }

    /// Le contenu du champ.
    var text = ""
    /// Dernier texte posé par le champ lui-même : le distingue d'une saisie.
    /// `nil` : plus aucun, tout ce qui sera tapé en est une.
    private(set) var shownText: String? = ""
    private(set) var draft: UnitDraft?

    mutating func show(_ newText: String) {
        text = newText
        shownText = newText
        draft = nil
    }

    /// L'unité change pendant que le champ est à l'écran.
    /// - Parameter current: la valeur enregistrée, mise en forme.
    mutating func follow(from old: AppUnit, to new: AppUnit, current: String, locale: Locale = .current) {
        // Rien de tapé : la valeur enregistrée, dans la nouvelle unité. Une
        // saisie convertie peut s'écrire comme le dernier texte posé
        // (2500 ml → « 250 » cl) : `draft` la distingue.
        guard draft != nil || text != shownText else { return show(current) }
        // Un champ vidé le reste : la validation en décidera.
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else {
            // La saisie d'avant est effacée : ce qui sera retapé ne la vaut pas.
            // L'ancien nombre non plus : retapé, il vaut dans la nouvelle unité.
            draft = nil
            if text != shownText { shownText = nil }
            return
        }
        guard let next = UnitDraft.following(draft, text: text, from: old, to: new, locale: locale) else {
            return show(current)
        }
        // Reste une saisie : bornée et écrite à la validation.
        draft = next
        text = next.shown
    }

    func entry(current: String, range: ClosedRange<Double>, unit: AppUnit?, clearable: Bool,
               locale: Locale = .current) -> Entry {
        // Rien de tapé : le champ peut montrer une valeur dépassée (reçue
        // d'iCloud pendant qu'il était sélectionné), il ne la réécrit pas.
        if draft == nil, text == shownText { return .unchanged }
        // Une saisie convertie vaut ce qui a été tapé, pas son arrondi affiché.
        var converted: Double?
        if let draft, let unit, draft.shown == text { converted = draft.value(in: unit, locale: locale) }
        if converted == nil {
            // Entrer puis sortir d'un champ sans le modifier ne doit rien
            // écrire : une valeur arrondie à l'affichage (6,76 oz) serait sinon
            // réécrite et dériverait un peu plus à chaque passage.
            guard text != current else { return .unchanged }
            if clearable, text.trimmingCharacters(in: .whitespaces).isEmpty { return .cleared }
        }
        guard let typed = converted ?? NumberInput.parse(text, locale: locale) else { return .refused }
        // Une borne convertie peut tomber à un cheveu à côté d'elle-même.
        let bounded = min(max(typed, range.lowerBound), range.upperBound)
        guard abs(typed - bounded) <= abs(bounded) * 1e-9 else { return .refused }
        return .value(bounded)
    }
}

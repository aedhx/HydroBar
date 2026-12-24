//
//  DrinkPhraseEntry.swift
//  HydroBar
//
//  La phrase en tête du formulaire d'une boisson oubliée : tapée ou dictée,
//  elle le remplit, et ne note jamais rien. Elle ne vit qu'ici : ni gardée, ni
//  envoyée, ni journalisée. Pur.
//

import Foundation

struct DrinkPhraseEntry: Equatable {
    /// Comme le parseur : au-delà, ce n'est plus une phrase de saisie.
    static let maxLength = 300
    /// La dictée n'a pas de touche Entrée : la phrase se lit après cette pause.
    static let readDelay: Duration = .milliseconds(900)
    /// Le formulaire vient de changer : le temps de le relire avant « Ajouter ».
    static let rereadDelay: Duration = .milliseconds(600)

    enum Note { case outOfRange, severalDrinks, otherDay, notUnderstood }

    /// Ce que montre le formulaire.
    struct Fields: Equatable {
        var drinkID: String
        /// Dans l'unité de la personne, comme dans le champ.
        var amount: String
        var date: Date
    }

    /// La dernière phrase qui a rempli le formulaire, les champs avant elle, et une fois remplis.
    private struct Filled: Equatable {
        /// `nil` : la phrase a été effacée, la suivante est neuve.
        var phrase: String?
        let before, after: Fields
    }

    var text = "" {
        didSet {
            // Avec un retour à la ligne, `takeReturn` d'abord : Entrée serait coupée.
            if !text.contains(where: \.isNewline) { text = uncut.take(text, limit: Self.maxLength) }
            if trimmed.isEmpty {
                (note, alert, read, refused) = (nil, nil, "", nil)
                filled?.phrase = nil
            }
        }
    }
    private(set) var note: Note?
    /// Une urgence tapée ici : le formulaire ne bouge pas.
    private(set) var alert: HealthAlert?
    /// La boisson dite, montrée en tête : hors champ, on la validerait sans la voir.
    private(set) var drinkID: String?
    /// Quand la phrase a changé le formulaire pour la dernière fois.
    private(set) var filledAt: ContinuousClock.Instant?
    private var uncut = CutText()
    /// La phrase déjà lue : la relire effacerait une correction faite à la main.
    private var read = ""
    private var filled: Filled?
    /// Les champs quand la phrase a été refusée ; `nil` : rien de refusé, ou un choix fait à la main depuis.
    private var refused: Fields?

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    /// Coupée au même endroit, une autre phrase collée est bien une autre phrase.
    private var searched: String { uncut.searched.trimmingCharacters(in: .whitespacesAndNewlines) }
    var isUnread: Bool { !trimmed.isEmpty && searched != read }

    /// Dans un champ de plusieurs lignes, Entrée arrive comme un retour à la
    /// ligne, là où est le curseur : retiré, la phrase redevient ce qu'elle était.
    /// - Returns: vrai si c'était Entrée, ou un texte collé de plusieurs lignes.
    mutating func takeReturn(before: String) -> Bool {
        guard text.contains(where: \.isNewline) else { return false }
        text = text.filter { !$0.isNewline } == before ? before : text.split(whereSeparator: \.isNewline).joined(separator: " ")
        return true
    }

    // MARK: Ajouter

    /// Non : le formulaire vient de changer, ou la phrase est refusée et rien n'a été choisi depuis.
    func allowsAdding(at now: ContinuousClock.Instant = .now) -> Bool {
        refused == nil && filledAt.map { now >= $0.advanced(by: Self.rereadDelay) } ?? true
    }

    /// Une boisson, une quantité ou une heure choisie à la main : le formulaire vaut de nouveau par lui-même.
    mutating func choose() { refused = nil }

    /// Pareil, si les champs ont changé depuis le refus.
    mutating func notice(_ fields: Fields) { if let refused, fields != refused { choose() } }

    // MARK: Lire

    /// Lit la phrase, une seule fois, et remplit `fields` de ce qu'elle dit.
    /// Complétée (« un café », puis « un café hier »), elle repart des valeurs
    /// d'avant elle. Une valeur corrigée à la main reste, sauf si ce que la
    /// phrase en dit a changé depuis.
    /// - Returns: vrai si la phrase est comprise.
    @discardableResult
    mutating func read(into fields: inout Fields, language: String, amountText: (Double) -> String, at now: ContinuousClock.Instant = .now,
                       filling: (String) -> DrinkPhraseFilling) -> Bool {
        guard isUnread else { return false }
        read = searched
        (note, refused) = (nil, nil)
        alert = HealthAlert.shown(for: uncut.searched, language: language).flatMap { $0.callsForHelp ? $0 : nil }
        if alert == nil {
            // Coupée, la phrase dit peut-être autre chose.
            switch uncut.isCut ? .notUnderstood : filling(read) {
            case .outOfRange: note = .outOfRange
            case .severalDrinks: note = .severalDrinks
            case .otherDay: note = .otherDay
            case .notUnderstood: note = .notUnderstood
            case .filled(let saidDrink, let ml, let date):
                let old = fields
                // Relue maintenant : « il y a 10 minutes » avance avec l'heure, sans que la phrase ait changé.
                fill(&fields, with: (saidDrink, ml.map(amountText), date), last: filled?.phrase.map(filling), amountText: amountText)
                drinkID = saidDrink
                if fields != old { filledAt = now }
                return true
            }
        }
        refused = fields
        return false
    }

    private mutating func fill(_ fields: inout Fields, with said: (drinkID: String?, amount: String?, date: Date?), last: DrinkPhraseFilling?,
                               amountText: (Double) -> String) {
        var known: (drinkID: String?, amount: String?, date: Date?) = (nil, nil, nil)
        if case .filled(let drinkID, let ml, let date)? = last { known = (drinkID, ml.map(amountText), date) }
        /// La valeur d'avant la phrase, celle que le champ montre, et celle que la phrase y a mise.
        func value<Value: Equatable>(_ field: KeyPath<Fields, Value>, said: Value?, known: Value?) -> (before: Value, now: Value, after: Value) {
            let current = fields[keyPath: field]
            guard let filled else { return (current, said ?? current, said ?? current) }
            let (before, after) = (filled.before[keyPath: field], filled.after[keyPath: field])
            if current == after { return (before, said ?? before, said ?? before) }
            // Corrigé à la main.
            guard let said, filled.phrase == nil || said != known else { return (current, current, after) }
            return (current, said, said)
        }
        let drink = value(\.drinkID, said: said.drinkID, known: known.drinkID)
        let amount = value(\.amount, said: said.amount, known: known.amount)
        let date = value(\.date, said: said.date, known: known.date)
        fields = Fields(drinkID: drink.now, amount: amount.now, date: date.now)
        filled = Filled(phrase: read, before: Fields(drinkID: drink.before, amount: amount.before, date: date.before),
                        after: Fields(drinkID: drink.after, amount: amount.after, date: date.after))
    }
}

enum DrinkPhraseText {
    /// `amount` : « 25 cl », dans l'unité de la personne.
    static func example(amount: String) -> String {
        String(format: String(localized: "E.g. a coffee, %@, this morning",
                              comment: "Past drink form: placeholder of the field that takes a sentence; the app must understand it; %@: 25 cl"),
               amount.replacingOccurrences(of: " ", with: "\u{00A0}"))
    }

    static var label: String {
        String(localized: "Describe Your Drink", comment: "Past drink form: VoiceOver label of the field that takes a sentence and fills in the form")
    }

    static func note(_ note: DrinkPhraseEntry.Note, unit: AppUnit) -> String {
        switch note {
        case .outOfRange:
            String(format: String(localized: "A drink is logged between %1$@ and %2$@.",
                                  comment: "Past drink form: the amount said is too small or too large; both are volumes"),
                   unit.format(ml: HydrationLimits.single.lowerBound), unit.format(ml: HydrationLimits.single.upperBound))
        case .severalDrinks:
            String(localized: "One drink at a time. The form hasn't changed.", comment: "Past drink form: the sentence names several drinks")
        case .otherDay:
            String(localized: "That's a different day. The form hasn't changed.",
                   comment: "Past drink form of a given day: the sentence names another day")
        case .notUnderstood:
            String(localized: "Sentence not understood. The form hasn't changed.", comment: "Past drink form: the sentence could not be read as a drink")
        }
    }

    /// Ce que VoiceOver entend quand le formulaire se remplit : « Café, 25 cl, aujourd'hui à 09:00 ».
    static func filled(drink: String, amount: String, date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true
        return [drink, amount, formatter.string(from: date)].joined(separator: ", ")
    }
}

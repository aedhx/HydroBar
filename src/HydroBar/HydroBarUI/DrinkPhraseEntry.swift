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

    /// Un champ rempli par la phrase : sa valeur d'avant elle, et celle qu'elle y a mise ; `nil` : corrigée à la main.
    private struct Mark<Value: Equatable>: Equatable {
        let before: Value
        let after: Value?
    }

    /// La dernière phrase qui a rempli le formulaire ; `nil` : effacée, la suivante est neuve.
    private struct Filled: Equatable {
        var phrase: String?
        let drink, amount: Mark<String>
        let date: Mark<Date>
    }

    /// Ce que disait la phrase, pas encore lue, quand on a touché chaque champ.
    private struct Touched: Equatable { var drink, amount, date: String? }

    var text = "" {
        didSet {
            // Avec un retour à la ligne, `takeReturn` d'abord : Entrée serait coupée.
            if !text.contains(where: \.isNewline) { text = uncut.take(text, limit: Self.maxLength) }
            if trimmed.isEmpty {
                (note, alert, read, refused) = (nil, nil, "", nil)
                filled?.phrase = nil
                touched = Touched()
            }
        }
    }
    private(set) var note: Note?
    /// Une urgence tapée ici : le formulaire ne bouge pas.
    private(set) var alert: HealthAlert?
    /// Quand une urgence a été lue pour la dernière fois : elle revient à l'écran, même si c'est la même.
    private(set) var alertedAt: ContinuousClock.Instant?
    /// La boisson dite, montrée en tête : hors champ, on la validerait sans la voir.
    private(set) var drinkID: String?
    /// Quand la phrase a changé le formulaire pour la dernière fois.
    private(set) var filledAt: ContinuousClock.Instant?
    private var uncut = CutText()
    /// La phrase déjà lue : la relire effacerait une correction faite à la main.
    private var read = ""
    private var filled: Filled?
    private var touched = Touched()
    /// Les champs quand la phrase a été refusée ; `nil` : rien de refusé, ou un choix fait à la main depuis.
    private var refused: Fields?

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    /// Coupée au même endroit, une autre phrase collée est bien une autre phrase.
    private var searched: String { uncut.searched.trimmingCharacters(in: .whitespacesAndNewlines) }
    /// Une phrase est là, ou a rempli le formulaire avant d'être effacée.
    var isUsed: Bool { !trimmed.isEmpty || filled != nil }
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

    /// Une boisson choisie à la main, même celle qui l'était déjà.
    mutating func chooseDrink() {
        refused = nil
        if isUnread { touched.drink = searched }
    }

    /// Les champs ont changé. Si la phrase n'est pas encore lue, c'est à la main : elle n'y touchera pas.
    mutating func notice(from old: Fields, to new: Fields) {
        if let refused, new != refused { self.refused = nil }
        guard isUnread else { return }
        if new.drinkID != old.drinkID { touched.drink = searched }
        if new.amount != old.amount { touched.amount = searched }
        if new.date != old.date { touched.date = searched }
    }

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
                fill(&fields, with: Said(drinkID: saidDrink, amount: ml.map(amountText), date: date)) {
                    // Relue maintenant : « il y a 10 minutes » avance avec l'heure, sans que la phrase ait changé.
                    guard case .filled(let drinkID, let ml, let date) = filling($0) else { return Said() }
                    return Said(drinkID: drinkID, amount: ml.map(amountText), date: date)
                }
                drinkID = saidDrink
                if fields != old { filledAt = now }
                return true
            }
        }
        if alert != nil { alertedAt = now }
        refused = fields
        return false
    }

    private struct Said { var drinkID, amount: String?, date: Date? }

    private mutating func fill(_ fields: inout Fields, with said: Said, reading: (String) -> Said) {
        let last = filled?.phrase.map(reading) ?? Said()
        /// Le champ une fois la phrase lue, et sa marque. `touched` : ce qu'elle en disait quand on l'a touché.
        func value<Value: Equatable>(_ current: Value, said: Value?, mark: Mark<Value>?, last: Value?, touched: Value??) -> (Value, Mark<Value>) {
            let isByHand = touched != nil || mark.map { $0.after != current } ?? false
            guard isByHand else {
                let before = mark?.before ?? current, value = said ?? before
                return (value, Mark(before: before, after: value))
            }
            guard let said, said != (touched ?? last) else { return (current, Mark(before: current, after: nil)) }
            return (said, Mark(before: current, after: said))
        }
        let drink = value(fields.drinkID, said: said.drinkID, mark: filled?.drink, last: last.drinkID, touched: touched.drink.map { reading($0).drinkID })
        let amount = value(fields.amount, said: said.amount, mark: filled?.amount, last: last.amount, touched: touched.amount.map { reading($0).amount })
        let date = value(fields.date, said: said.date, mark: filled?.date, last: last.date, touched: touched.date.map { reading($0).date })
        fields = Fields(drinkID: drink.0, amount: amount.0, date: date.0)
        filled = Filled(phrase: read, drink: drink.1, amount: amount.1, date: date.1)
        touched = Touched()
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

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

    enum Note { case outOfRange, severalDrinks, notUnderstood }

    /// Ce que montre le formulaire.
    struct Fields: Equatable {
        var drinkID: String
        /// Dans l'unité de la personne, comme dans le champ.
        var amount: String
        var date: Date
    }

    var text = "" {
        didSet {
            // Avec un retour à la ligne, `takeReturn` d'abord : Entrée serait coupée.
            if text.count > Self.maxLength, !text.contains(where: \.isNewline) { text = String(text.prefix(Self.maxLength)) }
            if trimmed.isEmpty { (note, alert, read) = (nil, nil, "") }
        }
    }
    private(set) var note: Note?
    /// Une urgence tapée ici : le formulaire ne bouge pas.
    private(set) var alert: HealthAlert?
    /// La boisson dite, montrée en tête : hors champ, on la validerait sans la voir.
    private(set) var drinkID: String?
    /// La phrase déjà lue : la relire effacerait une correction faite à la main.
    private var read = ""
    /// Les champs avant la phrase, et une fois remplis.
    private var filled: (before: Fields, after: Fields)?

    init() {}

    static func == (left: Self, right: Self) -> Bool {
        left.text == right.text && left.note == right.note && left.alert == right.alert && left.drinkID == right.drinkID && left.read == right.read
            && left.filled?.before == right.filled?.before && left.filled?.after == right.filled?.after
    }

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    var isUnread: Bool { !trimmed.isEmpty && trimmed != read }

    /// Dans un champ de plusieurs lignes, Entrée arrive comme un retour à la
    /// ligne, là où est le curseur : retiré, la phrase redevient ce qu'elle était.
    /// - Returns: vrai si c'était Entrée, ou un texte collé de plusieurs lignes.
    mutating func takeReturn(before: String) -> Bool {
        guard text.contains(where: \.isNewline) else { return false }
        text = text.filter { !$0.isNewline } == before ? before : text.split(whereSeparator: \.isNewline).joined(separator: " ")
        return true
    }

    /// Lit la phrase, une seule fois, et remplit `fields` de ce qu'elle dit.
    /// Complétée (« un café », puis « un café hier »), elle repart des valeurs
    /// d'avant elle, sauf celles corrigées depuis.
    /// - Returns: vrai si le formulaire est rempli.
    @discardableResult
    mutating func read(into fields: inout Fields, language: String, amountText: (Double) -> String, filling: (String) -> DrinkPhraseFilling) -> Bool {
        guard isUnread else { return false }
        read = trimmed
        note = nil
        alert = HealthAlert.shown(for: read, language: language).flatMap { $0.callsForHelp ? $0 : nil }
        guard alert == nil else { return false }
        switch filling(read) {
        case .outOfRange: note = .outOfRange
        case .severalDrinks: note = .severalDrinks
        case .notUnderstood: note = .notUnderstood
        case .filled(let saidDrink, let ml, let date):
            var before = fields
            if let filled {
                if fields.drinkID == filled.after.drinkID { before.drinkID = filled.before.drinkID }
                if fields.amount == filled.after.amount { before.amount = filled.before.amount }
                if fields.date == filled.after.date { before.date = filled.before.date }
            }
            fields = Fields(drinkID: saidDrink ?? before.drinkID, amount: ml.map(amountText) ?? before.amount, date: date ?? before.date)
            filled = (before, fields)
            drinkID = saidDrink
            return true
        }
        return false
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

//
//  DrinkPhraseFilling.swift
//  HydroBarCore
//
//  « Un café de 25 cl ce matin » remplit le formulaire d'une boisson oubliée.
//  Seul ce qui est dit change ; dans le doute, rien.
//

import Foundation

enum DrinkPhraseFilling: Equatable {
    /// `nil` : pas dit, la valeur en place reste.
    case filled(drinkID: String?, ml: Double?, date: Date?)
    case outOfRange, severalDrinks, otherDay, notUnderstood
}

extension DrinkPhraseParser {
    /// - Parameter allowedDates: celles du formulaire. Une autre date dite est refusée, jamais ramenée dans ce jour.
    func filling(from raw: String, allowedDates: ClosedRange<Date>) -> DrinkPhraseFilling {
        let phrase: Understood
        do { phrase = try understood(raw, isForm: true) } catch {
            switch error as? Refusal {
            case .severalDrinks: return .severalDrinks
            case .otherDay: return .otherDay
            default: return .notUnderstood
            }
        }
        func filled(_ drinkID: String, ml: Double?, date: Date) -> DrinkPhraseFilling {
            guard !phrase.saysMoment || allowedDates.contains(date) else { return .notUnderstood }
            // Dans le détail d'hier, « hier » seul ne touche pas à l'heure.
            let saysDate = shownDay == nil ? phrase.saysMoment : phrase.saysHour
            return .filled(drinkID: phrase.namesDrink ? drinkID : nil, ml: ml, date: saysDate ? date : nil)
        }
        switch phrase.result {
        case .proposal(let proposal): return filled(proposal.drinkID, ml: proposal.ml, date: proposal.date)
        case .missingAmount(let drinkID, let date): return filled(drinkID, ml: nil, date: date)
        case .outOfRange: return .outOfRange
        case .notAnIntake: return .notUnderstood
        }
    }

    /// Construit d'avance les listes de mots. À appeler hors du fil principal.
    static func prepare(language: String) {
        _ = DrinkPhraseParser(language: language, customDrinks: [], presets: [], now: .distantPast, calendar: .current, locale: .current)
            .parse("hydrobar")
    }
}

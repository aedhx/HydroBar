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
    case outOfRange, severalDrinks, notUnderstood
}

extension DrinkPhraseParser {
    /// L'instant d'où la phrase se lit : « ce matin », dans le détail d'un jour
    /// passé, est le matin de ce jour.
    static func readingTime(day: Date?, now: Date, calendar: Calendar) -> Date {
        guard let day, let end = calendar.dateInterval(of: .day, for: day)?.end else { return now }
        return min(end.addingTimeInterval(-1), now)
    }

    /// - Parameter allowedDates: celles du formulaire. Une autre date dite est refusée, jamais ramenée dans ce jour.
    func filling(from raw: String, allowedDates: ClosedRange<Date>) -> DrinkPhraseFilling {
        let phrase: Understood
        do { phrase = try understood(raw, isForm: true) } catch {
            return error as? Refusal == .severalDrinks ? .severalDrinks : .notUnderstood
        }
        func filled(_ drinkID: String, ml: Double?, date: Date) -> DrinkPhraseFilling {
            guard !phrase.saysMoment || allowedDates.contains(date) else { return .notUnderstood }
            return .filled(drinkID: phrase.namesDrink ? drinkID : nil, ml: ml, date: phrase.saysMoment ? date : nil)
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

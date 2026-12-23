//
//  AssistantSuggestion.swift
//  HydroBarCore
//
//  Les trois questions proposées sous le champ de « Demander », tirées de la
//  situation. Pur ; les phrases sont dans `AssistantAnswerText`.
//

import Foundation

enum AssistantSuggestion: Hashable {
    /// « J'ai bu un verre d'eau » : montre qu'une phrase suffit pour noter.
    case drink
    case figure(FigureQuestion)
    /// Le titre de la fiche sert de question.
    case card(KnowledgeCard.ID)

    static let count = 3

    struct Situation: Equatable {
        /// Heure de la journée, de 0 à 23.
        var hour: Int
        var todayIsEmpty = false
        var hasYesterday = true
        var hasCaffeine = false
        var goalIsReached = false
        /// Avis médical ou propositions d'objectif coupées : ni reste à boire ni fiche.
        var isFollowedUp = false
        var isReadOnly = false
    }

    static func list(for situation: Situation) -> [AssistantSuggestion] {
        var list: [AssistantSuggestion] = []
        if situation.todayIsEmpty, !situation.isReadOnly { list.append(.drink) }
        if situation.hasCaffeine {
            // Le matin, la dose de la journée ; ensuite, la nuit qui vient.
            list.append(situation.isFollowedUp ? .figure(.caffeine) : .card(situation.hour < 12 ? .caffeineLimit : .coffeeSleep))
        }
        // L'après-midi seulement : le soir, un reste à boire pousserait à se rattraper.
        if (14..<20).contains(situation.hour), !situation.todayIsEmpty, !situation.goalIsReached, !situation.isFollowedUp {
            list.append(.figure(.remaining))
        }
        if situation.hour >= 20, !situation.isFollowedUp { list.append(.card(.beforeBed)) }
        if !situation.todayIsEmpty, !situation.isReadOnly { list.append(.drink) }
        if situation.hasYesterday { list.append(.figure(.yesterday)) }
        list += situation.isFollowedUp ? [.figure(.week), .figure(.today), .figure(.goal)] : [.card(.needs), .card(.thirst), .card(.tooMuch)]
        return list.reduce(into: []) { if !$0.contains($1) { $0.append($1) } }.prefix(count).map { $0 }
    }
}

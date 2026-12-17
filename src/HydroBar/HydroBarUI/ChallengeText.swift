//
//  ChallengeText.swift
//  HydroBar
//
//  Les textes des défis calmes (spec Santé § 6), communs à l'iPhone et au
//  Mac. Le bilan ne dit jamais « échec » ; les nombres qui changent
//  l'accord (jours, fois) passent par les variations de pluriel du catalogue.
//

import Foundation

enum ChallengeText {
    static func name(_ id: ChallengeID) -> String {
        switch id {
        case .wakeGlass: String(localized: "A Glass When You Wake Up", comment: "Challenge name")
        case .waterFirst: String(localized: "Water First", comment: "Challenge name")
        case .spread: String(localized: "Spread It Over the Day", comment: "Challenge name")
        case .noEveningCatchUp: String(localized: "No Evening Catch-Up", comment: "Challenge name")
        case .regularDays: String(localized: "5 Steady Days", comment: "Challenge name")
        case .lessAfternoonCoffee: String(localized: "Less Afternoon Coffee", comment: "Challenge name")
        case .coffeeCap: String(localized: "Capped Coffee", comment: "Challenge name")
        case .noSoda: String(localized: "No Soda", comment: "Challenge name")
        case .lessSugar: String(localized: "Less Sugar", comment: "Challenge name")
        case .noAlcohol: String(localized: "No Alcohol", comment: "Challenge name")
        }
    }

    /// Ce qui valide un jour.
    static func rule(_ id: ChallengeID) -> String {
        switch id {
        case .wakeGlass:
            String(localized: "A drink within an hour of the start of your active hours.", comment: "Challenge rule")
        case .waterFirst:
            String(localized: "Your first drink of the day is water or sparkling water.", comment: "Challenge rule")
        case .spread:
            String(localized: "At least one drink in each third of your active hours.", comment: "Challenge rule")
        case .noEveningCatchUp:
            String(format: String(localized: "Less than %1$@ of the day's volume after %2$@, with at least one drink during the day.",
                                  comment: "Challenge rule; %1$@ is a percentage (40%), %2$@ an hour (6 PM)"),
                   Challenge.eveningShareLimit.formatted(.percent), hourText(Challenge.eveningHour))
        case .regularDays:
            String(localized: "At least half of the day's goal.", comment: "Challenge rule")
        case .lessAfternoonCoffee:
            String(format: String(localized: "No coffee, tea or other caffeinated drink after %@, with at least one drink during the day.",
                                  comment: "Challenge rule; %@ is an hour (2 PM)"),
                   hourText(Challenge.afternoonHour))
        case .coffeeCap:
            String(localized: "At most \(Challenge.caffeineCap) coffees, teas or other caffeinated drinks, with at least one drink during the day.",
                   comment: "Challenge rule; the number is the daily cap (2)")
        case .noSoda:
            String(localized: "No Soda from the drinks list, with at least one drink during the day. For your own sugary drinks, see Less Sugar.",
                   comment: "Challenge rule")
        case .lessSugar:
            String(localized: "No soda, juice or other sugary drink, with at least one drink during the day.", comment: "Challenge rule")
        case .noAlcohol:
            String(localized: "No alcoholic drink, with at least one drink during the day.", comment: "Challenge rule")
        }
    }

    /// Titres des deux groupes des listes (`ChallengeID.rhythm`, `.drinks`).
    static var rhythmGroup: String {
        String(localized: "Your Rhythm", comment: "Challenges list: group of the challenges about when you drink")
    }

    static var drinksGroup: String {
        String(localized: "What You Drink", comment: "Challenges list: group of the challenges about what you drink")
    }

    /// Sous « Sans alcool » tant qu'aucune boisson perso proposée n'est
    /// marquée « Alcool » (`Challenge.needsDrinkTagHint`).
    static var alcoholTagHint: String {
        String(localized: "No drink contains alcohol yet: turn on “Alcohol” when you create or edit a drink.",
               comment: "Challenges list: hint under No Alcohol while no custom drink is marked as containing alcohol")
    }

    /// Le bilan doux du lendemain du 7e jour.
    static func summary(validated: Int) -> String {
        switch validated {
        case Challenge.successDays...:
            String(localized: "Challenge completed · \(validated) days out of 7",
                   comment: "Challenge summary, 5 days or more; the number is the days completed")
        case 1...:
            String(localized: "\(validated) days out of 7 · another week?",
                   comment: "Challenge summary, 1 to 4 days; the number is the days completed")
        default:
            String(localized: "Another week?", comment: "Challenge summary, no day")
        }
    }

    /// Un défi lancé trop tard pour le jour même (`Challenge.startDay`).
    static var startsTomorrow: String {
        String(localized: "Starts tomorrow", comment: "Challenge card: the challenge was started too late for today")
    }

    /// Sous les pastilles : « Commence demain », « Jour 4 sur 7 », ou le bilan.
    static func status(_ progress: ChallengeProgress) -> String {
        if progress.phase == .scheduled { return startsTomorrow }
        guard let day = progress.dayNumber else { return summary(validated: progress.validated) }
        return String(localized: "Day \(day) of 7", comment: "Challenge card: current day; the number is 1 to 7")
    }

    /// Confirmation de la page Défis : « Arrêter « Sans soda » et commencer « Sans alcool » ? ».
    static func switchTitle(from current: ChallengeID, to next: ChallengeID) -> String {
        String(format: String(localized: "Stop “%1$@” and start “%2$@”?",
                              comment: "Confirmation title: replace the running challenge (first name) by another (second name)"),
               name(current), name(next))
    }

    /// Pendant la semaine : « Encore 2 jours de marge », « Plus de marge :
    /// chaque jour compte », ou « 5 jours hors de portée cette semaine ».
    static func margin(_ progress: ChallengeProgress) -> String? {
        guard progress.dayNumber != nil else { return nil }
        let spare = progress.spareDays
        switch spare {
        case 1...:
            return String(localized: "\(spare) days of margin left",
                          comment: "Challenge: days that can still be skipped while staying at 5 out of 7 (1 reads 1 day)")
        case 0:
            return String(localized: "No margin left: every day counts",
                          comment: "Challenge: no day can be skipped anymore to reach 5 out of 7")
        default:
            return String(localized: "5 days out of reach this week",
                          comment: "Challenge: the week can no longer reach 5 days out of 7; calm, never a failure")
        }
    }

    /// « Défi Un verre au réveil, jours validés : 3 sur 7, jour 4 en cours ».
    /// Avant le départ : « Défi Un verre au réveil, commence demain ».
    static func accessibility(_ progress: ChallengeProgress) -> String {
        guard let day = progress.dayNumber else {
            return String(format: String(localized: "Challenge %@, %@",
                                         comment: "VoiceOver: challenge not running (starts tomorrow, or summary); first %@ is the name, second the status"),
                          name(progress.id), status(progress))
        }
        return String(format: String(localized: "Challenge %@, days completed: %lld of 7, day %lld in progress",
                                     comment: "VoiceOver: challenge card; %@ is the name, then completed days, then current day"),
                      name(progress.id), progress.validated, day)
    }

    static func dayState(_ state: ChallengeDayState) -> String {
        switch state {
        case .done: String(localized: "Completed", comment: "Challenge day state")
        case .open: String(localized: "In progress", comment: "Challenge day state, or the challenge being followed")
        case .future: String(localized: "Upcoming", comment: "Challenge day state")
        case .missed: String(localized: "Not counted", comment: "Challenge day state: a past day not completed, shown neutral")
        }
    }

    /// « Réussi 2 fois » dans Réglages › Défis ; rien avant la première réussite.
    static func successCount(_ count: Int) -> String? {
        count > 0 ? String(localized: "Completed \(count) times", comment: "Challenge completed; the number is how many times (1 reads once)") : nil
    }

    /// « 18 h », « 6 PM » : l'heure dans le format de l'appareil.
    private static func hourText(_ hour: Int) -> String {
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
        return date.formatted(.dateTime.hour())
    }
}

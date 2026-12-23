//
//  CoachText.swift
//  HydroBar
//
//  Les phrases du coach, du déclic et de la caféine (spec Coach § A2 à A4),
//  communes à l'iPhone et au Mac. Ni retard, ni quantité manquante, ni jour
//  manqué : le coach ne reproche rien.
//

import Foundation

enum CoachText {

    // MARK: - La plaque

    static func symbol(_ kind: CoachAdviceKind) -> String {
        switch kind {
        case .dip: "drop.fill"
        case .coffee: "cup.and.saucer.fill"
        case .weakDay: "sunrise.fill"
        }
    }

    static func title(_ advice: CoachAdvice) -> String {
        switch advice.kind {
        case .dip: String(localized: "Time for a break", comment: "Coach plate title: quiet stretch of the day")
        case .coffee: String(localized: "Coffee time", comment: "Coach plate title: a good time for coffee")
        case .weakDay: String(localized: "An early start", comment: "Coach plate title: a weekday when the user drinks less")
        }
    }

    static func message(_ advice: CoachAdvice, calendar: Calendar = .current, locale: Locale = .current) -> String {
        switch advice.detail {
        case .dip(let start, let end):
            String(format: String(localized: "Your quiet stretch is %1$@ – %2$@. A glass now, and the evening will be easy.",
                                  comment: "Coach plate; %1$@ and %2$@ are times of day. Never say late, missing or catch up"),
                   clock(start * 60, calendar: calendar, locale: locale), clock(end * 60, calendar: calendar, locale: locale))
                // La plage reste sur une ligne.
                .replacing(" – ", with: "\u{00A0}–\u{2060}\u{00A0}")
        case .weakDay(let weekday):
            String(format: String(localized: "On %@s, you often drink less. Starting early helps.",
                                  comment: "Coach plate; %@ is a weekday (Wednesday), today"),
                   weekdayName(weekday, calendar: calendar, locale: locale))
        case .coffee:
            String(localized: "Fancy a coffee? Now is a good time: later, it can disturb your sleep.", comment: "Coach plate")
        }
    }

    /// « Boire 25 cl », ou « Compris » quand il n'y a rien à noter.
    static func action(_ advice: CoachAdvice, format: (Double) -> String) -> String {
        guard let amount = advice.amountMl else {
            return String(localized: "Got it", comment: "Coach plate button: closes the coffee advice, nothing is logged")
        }
        return String(format: String(localized: "Drink %@", comment: "Coach plate button: logs this amount of water; %@ is an amount"),
                      format(amount))
    }

    static var cueOfferTitle: String {
        String(localized: "Make it a habit?", comment: "Coach plate title, after a glass was logged from the coach")
    }

    static var cueOfferMessage: String {
        String(localized: "Tie this glass to a moment that comes back every day.", comment: "Coach plate, after a glass was logged from the coach")
    }

    static var chooseMoment: String {
        String(localized: "Choose a Moment", comment: "Button: opens the editor of the moment tied to a glass")
    }

    // MARK: - Les réglages

    /// Le conseil, dans la liste des conseils arrêtés.
    static func name(_ kind: CoachAdviceKind) -> String {
        switch kind {
        case .dip: String(localized: "The quiet stretch of your day", comment: "Coach settings: name of an advice")
        case .coffee: String(localized: "Coffee, not too late", comment: "Coach settings: name of an advice")
        case .weakDay: String(localized: "The day you drink less", comment: "Coach settings: name of an advice")
        }
    }

    // MARK: - La caféine

    /// Une seule phrase, la même au-dessus du repère : un ordre de grandeur, pas un reproche.
    static func caffeine(_ estimate: Caffeine.DayEstimate) -> String {
        let format = estimate.includesTea
            ? String(localized: "Up to about %1$@ mg of caffeine · reference %2$@ mg",
                     comment: "Today's log, tea included: estimated caffeine at most, then the daily reference for adults")
            : String(localized: "About %1$@ mg of caffeine · reference %2$@ mg",
                     comment: "Today's log: estimated caffeine, then the daily reference for adults")
        return String(format: format, whole(estimate.mg), whole(Caffeine.adultReferenceMg))
    }

    private static func whole(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(0))) }

    /// Ce que VoiceOver dit de la ligne de caféine.
    static var caffeineHint: String {
        String(localized: "Opens the card about caffeine.", comment: "VoiceOver hint of the caffeine line in today's log")
    }

    // MARK: - Le déclic

    /// « Quand je me lève, je bois un verre. ». Sans son texte (« Autre » venu
    /// d'un autre appareil), l'heure seule.
    static func cueSentence(_ cue: HabitCue, calendar: Calendar = .current, locale: Locale = .current) -> String {
        switch cue.moment {
        case .wakeUp: return String(localized: "When I get up, I drink a glass of water.", comment: "Habit cue")
        case .breakfast: return String(localized: "When I have breakfast, I drink a glass of water.", comment: "Habit cue")
        case .arriveWork: return String(localized: "When I get to work, I drink a glass of water.", comment: "Habit cue")
        case .afterLunch: return String(localized: "When I get back from lunch, I drink a glass of water.", comment: "Habit cue")
        case .coffeeBreak: return String(localized: "When I take my coffee break, I drink a glass of water.", comment: "Habit cue")
        case .beforeMeeting: return String(localized: "When I head to a meeting, I drink a glass of water.", comment: "Habit cue")
        case .backHome: return String(localized: "When I get home, I drink a glass of water.", comment: "Habit cue")
        case .dinner: return String(localized: "When I have dinner, I drink a glass of water.", comment: "Habit cue")
        case .brushTeeth: return String(localized: "When I brush my teeth, I drink a glass of water.", comment: "Habit cue")
        case .afterSport: return String(localized: "When I finish exercising, I drink a glass of water.", comment: "Habit cue")
        case .custom:
            guard let text = HabitCue.cleanedText(cue.text) else {
                return String(format: String(localized: "Around %@, I drink a glass of water.", comment: "Habit cue; %@ is a time of day"),
                              clock(cue.minuteOfDay, calendar: calendar, locale: locale))
            }
            return String(format: String(localized: "When %@, I drink a glass of water.",
                                         comment: "Habit cue; %@ is written by the user, like “I feed the cat”"),
                          text)
        }
    }

    /// Le moment, sur sa pastille.
    static func momentName(_ moment: HabitCue.Moment) -> String {
        switch moment {
        case .wakeUp: String(localized: "Waking up", comment: "Habit cue: moment")
        case .breakfast: String(localized: "Breakfast", comment: "Habit cue: moment")
        case .arriveWork: String(localized: "Getting to work", comment: "Habit cue: moment")
        case .afterLunch: String(localized: "After lunch", comment: "Habit cue: moment")
        case .coffeeBreak: String(localized: "Coffee break", comment: "Habit cue: moment")
        case .beforeMeeting: String(localized: "Before a meeting", comment: "Habit cue: moment")
        case .backHome: String(localized: "Back home", comment: "Habit cue: moment")
        case .dinner: String(localized: "Dinner", comment: "Habit cue: moment")
        case .brushTeeth: String(localized: "Brushing teeth", comment: "Habit cue: moment")
        case .afterSport: String(localized: "After exercise", comment: "Habit cue: moment")
        case .custom: String(localized: "Another moment", comment: "Habit cue: a moment the user writes")
        }
    }

    /// « 4 jours sur 5 ».
    static func cueProgress(_ progress: HabitCue.Progress) -> String {
        String(localized: "\(progress.kept) days out of \(progress.of)",
               comment: "Habit cue: days it was kept, out of the last days that count (7 at most)")
    }

    // MARK: - Heures et jours

    /// L'heure de l'horloge, au format de `locale` ; minuit pour 24 h.
    static func clock(_ minuteOfDay: Int, calendar: Calendar = .current, locale: Locale = .current) -> String {
        let minute = minuteOfDay % 1440
        let date = calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date()) ?? Date()
        // `.shortened` avec une langue explicite perd le zéro (« 8:05 », pas « 08:05 »).
        return date.formatted(Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone).hour().minute())
    }

    private static func weekdayName(_ weekday: Int, calendar: Calendar, locale: Locale) -> String {
        var calendar = calendar
        calendar.locale = locale
        let names = calendar.weekdaySymbols
        return names.indices.contains(weekday - 1) ? names[weekday - 1] : ""
    }
}

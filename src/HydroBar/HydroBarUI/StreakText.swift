//
//  StreakText.swift
//  HydroBar
//
//  Les textes de la série calme, partagés par l'iPhone, le Mac et les
//  statistiques. Jamais de « série perdue » : un écart s'efface sans bruit.
//

import Foundation

enum StreakText {
    /// « 12 jours réguliers », « En pause jusqu'au 20 déc. » ou l'invitation du premier jour.
    static func summary(_ status: StreakStatus) -> String {
        if status.today == .paused {
            if let pause = status.activePause { return pausedUntil(pause) }
            return String(localized: "Streak paused", comment: "Streak chip during days off")
        }
        if status.current == 0 {
            return String(localized: "First regular day at 50%",
                          comment: "Streak chip when no streak is running yet")
        }
        return String(localized: "\(status.current) regular days",
                      comment: "Streak length; a regular day reaches half of the goal")
    }

    static func pausedUntil(_ pause: StreakPause) -> String {
        let end = StreakPauses.date(fromDayKey: pause.endDay, calendar: .current) ?? Date()
        return String(localized: "Streak paused until \(end.formatted(.dateTime.day().month(.abbreviated)))",
                      comment: "Streak chip during a declared pause; the argument is a short date")
    }

    /// Libellé VoiceOver de la puce : la série, puis l'état du jour.
    static func accessibility(_ status: StreakStatus) -> String {
        let today: String
        switch status.today {
        case .regular:
            today = String(localized: "Today is a regular day.", comment: "VoiceOver streak state")
        case .inProgress:
            today = String(localized: "Today is in progress.", comment: "VoiceOver streak state")
        case .paused:
            today = String(localized: "Streak paused.", comment: "VoiceOver streak state")
        }
        return String(localized: "Streak: \(summary(status)). \(today)",
                      comment: "VoiceOver label of the streak chip")
    }
}

extension Milestone {
    var badgeText: String {
        switch self {
        case .firstRing: return "1"
        case .days7: return "7"
        case .days30: return "30"
        case .days100: return "100"
        case .days365: return "365"
        }
    }

    var title: String {
        guard let days = requiredDays else {
            return String(localized: "First closed ring", comment: "Milestone title")
        }
        return String(localized: "\(days) regular days",
                      comment: "Streak length; a regular day reaches half of the goal")
    }

    var subtitle: String {
        switch self {
        case .firstRing:
            return String(localized: "The first time your ring closes.", comment: "Milestone subtitle")
        case .days7:
            return String(localized: "A week of water.", comment: "Milestone subtitle, 7 days")
        case .days30:
            return String(localized: "A month of regularity.", comment: "Milestone subtitle, 30 days")
        case .days100:
            return String(localized: "A hundred days, without forcing it.", comment: "Milestone subtitle, 100 days")
        case .days365:
            return String(localized: "A year of water.", comment: "Milestone subtitle, 365 days")
        }
    }
}

extension SafetyNote {
    var title: String {
        switch self {
        case .fastIntake:
            return String(localized: "Take it easy", comment: "Safety note title after drinking fast")
        case .wellAboveGoal:
            return String(localized: "Goal well passed", comment: "Safety note title above 150% of the goal")
        }
    }

    var message: String {
        switch self {
        case .fastIntake:
            return String(localized: "Over a litre in an hour. No need to rush: drink as thirst guides you, spread over the day.",
                          comment: "Safety note after more than 1 L in 60 minutes")
        case .wellAboveGoal:
            return String(localized: "You're past one and a half times your goal. No need to go further today unless you're thirsty.",
                          comment: "Safety note above 150% of the daily goal")
        }
    }
}

extension StreakPause.Reason {
    var title: String {
        switch self {
        case .sick: return String(localized: "Sick", comment: "Streak pause reason")
        case .travel: return String(localized: "Travelling", comment: "Streak pause reason")
        case .rest: return String(localized: "Rest", comment: "Streak pause reason")
        }
    }
}

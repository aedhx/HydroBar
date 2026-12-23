//
//  HabitCueEditorText.swift
//  HydroBar
//
//  Les textes et les icônes de l'éditeur du déclic (spec Coach § A3),
//  communs à la feuille de l'iPhone et au popover du Mac.
//

import Foundation

enum HabitCueEditorText {
    static var title: String {
        String(localized: "Your Cue", comment: "Title of the habit cue editor: the moment that triggers a glass of water")
    }

    /// La phrase telle qu'elle s'affichera.
    static func sentence(_ draft: HabitCueDraft) -> String {
        CoachText.cueSentence(HabitCue(moment: draft.moment, text: draft.text, minuteOfDay: draft.minuteOfDay, startDay: ""))
    }

    static var when: String {
        String(localized: "When…", comment: "Habit cue editor: label above the text field that completes “When …, I drink a glass of water.”")
    }

    static var example: String {
        String(localized: "I feed the cat", comment: "Habit cue editor: example in the text field; completes “When …, I drink a glass of water.”")
    }

    /// Sous le champ ; reçu sans son texte, pourquoi « Enregistrer » attend.
    static func wordsNote(_ draft: HabitCueDraft) -> String {
        draft.lacksReceivedWords
            ? String(localized: "Write your moment: the text stays on the device where you wrote it.",
                     comment: "Habit cue editor: under the empty text field of a moment received from another device; Save is disabled until it is filled")
            : String(localized: "Your words stay on this device. Only the time syncs.", comment: "Habit cue editor: under the free text field")
    }

    static var timeLabel: String {
        String(localized: "Around what time?", comment: "Habit cue editor: label of the time picker")
    }

    static var timeNote: String {
        String(localized: "A drink logged within an hour of this time counts. No notification.",
               comment: "Habit cue editor: under the time picker")
    }

    static var remove: String {
        String(localized: "Remove This Moment", comment: "Habit cue editor: button that deletes the habit cue")
    }

    static func symbol(_ moment: HabitCue.Moment) -> String {
        switch moment {
        case .wakeUp: "sunrise.fill"
        case .breakfast: "fork.knife"
        case .arriveWork: "briefcase.fill"
        case .afterLunch: "takeoutbag.and.cup.and.straw.fill"
        case .coffeeBreak: "cup.and.saucer.fill"
        case .beforeMeeting: "person.2.fill"
        case .backHome: "house.fill"
        case .dinner: "moon.fill"
        case .brushTeeth: "sparkles"
        case .afterSport: "figure.run"
        case .custom: "pencil"
        }
    }
}

//
//  HabitCueDraft.swift
//  HydroBar
//
//  Le brouillon de l'éditeur du déclic : le moment, son heure proposée selon
//  la plage active, le texte libre d'« Autre », et le jour où le compte
//  commence. Pur.
//

import Foundation

struct HabitCueDraft: Identifiable {
    let id = UUID()
    /// Le déclic qu'on modifie, `nil` pour un premier.
    let original: HabitCue?
    private(set) var moment: HabitCue.Moment
    var text: String
    var minuteOfDay: Int
    private let startHour: Int
    private let endHour: Int

    /// - Parameter near: sans déclic, le moment dont l'heure en est la plus proche ; sinon le réveil.
    init(original: HabitCue?, near: Date? = nil, startHour: Int, endHour: Int, calendar: Calendar) {
        func suggested(_ moment: HabitCue.Moment) -> Int {
            Self.suggestedMinute(for: moment, startHour: startHour, endHour: endHour)
        }
        let nearest = near.flatMap { date -> HabitCue.Moment? in
            let clock = calendar.dateComponents([.hour, .minute], from: date)
            let minute = (clock.hour ?? 0) * 60 + (clock.minute ?? 0)
            return HabitCue.Moment.allCases.filter { $0 != .custom }.min { abs(suggested($0) - minute) < abs(suggested($1) - minute) }
        }
        let moment = original?.moment ?? nearest ?? .wakeUp
        self.original = original
        self.moment = moment
        text = original?.text ?? ""
        minuteOfDay = original?.minuteOfDay ?? suggested(moment)
        self.startHour = startHour
        self.endHour = endHour
    }

    /// Choisir un autre moment propose son heure.
    mutating func choose(_ moment: HabitCue.Moment) {
        guard moment != self.moment else { return }
        self.moment = moment
        minuteOfDay = Self.suggestedMinute(for: moment, startHour: startHour, endHour: endHour)
    }

    /// Une heure plausible, dans les heures actives et jamais dans les deux
    /// dernières, comme les conseils du coach : le brossage de dents est donc
    /// celui du matin.
    static func suggestedMinute(for moment: HabitCue.Moment, startHour: Int, endHour: Int) -> Int {
        let start = startHour * 60
        let latest = max(start, (endHour - Coach.silentLastHours) * 60)
        let minute = switch moment {
        case .wakeUp: start
        case .breakfast: start + 30
        case .brushTeeth: start + 45
        case .arriveWork: start + 60
        case .beforeMeeting: 10 * 60
        case .coffeeBreak: 10 * 60 + 30
        case .afterLunch: 13 * 60 + 30
        case .custom: 15 * 60
        case .afterSport: 18 * 60
        case .backHome: 18 * 60 + 30
        case .dinner: 19 * 60 + 30
        }
        return min(max(minute, start), latest)
    }

    /// Le déclic à enregistrer ; `nil` tant qu'« Autre » n'a pas de texte. Le
    /// compte continue si ni le moment ni l'heure ne changent ; sinon il part
    /// d'aujourd'hui, ou de demain une fois l'heure et sa tolérance passées :
    /// un jour déjà perdu ne s'affiche pas.
    func cue(now: Date, calendar: Calendar) -> HabitCue? {
        var cue = HabitCue(moment: moment, text: text, minuteOfDay: minuteOfDay, startDay: DayKey.string(for: now, calendar: calendar))
        if let original, original.moment == moment, original.minuteOfDay == minuteOfDay {
            cue.startDay = original.startDay
        } else if let target = calendar.date(bySettingHour: minuteOfDay / 60, minute: minuteOfDay % 60, second: 0, of: now),
                  now >= target.addingTimeInterval(TimeInterval(HabitCue.toleranceMinutes * 60)),
                  let tomorrow = DayMath.day(1, after: now, calendar: calendar) {
            cue.startDay = DayKey.string(for: tomorrow, calendar: calendar)
        }
        return cue.validated
    }
}

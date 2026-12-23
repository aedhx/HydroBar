//
//  HabitCueDraft.swift
//  HydroBar
//
//  Le brouillon de l'éditeur du déclic : le moment, son heure proposée selon
//  la plage active, le texte libre d'« Autre », et le jour où le compte
//  commence. Pur.
//

import Foundation

struct HabitCueDraft: Identifiable, Equatable {
    /// Jusqu'à cet écart, changer l'heure ne change pas de déclic.
    private static let sameCueMinutes = 30

    let id = UUID()
    /// Le déclic qu'on modifie, `nil` pour un premier.
    let original: HabitCue?
    private(set) var moment: HabitCue.Moment
    var text: String
    var minuteOfDay: Int
    /// Ouvert après un verre accepté : son heure reste, quel que soit le moment.
    private let keepsMinute: Bool
    private let startHour: Int
    private let endHour: Int

    /// - Parameter near: le verre accepté depuis la plaque du coach. Sans déclic, son
    ///   heure au quart d'heure, et le moment dont l'heure habituelle en est la plus proche.
    init(original: HabitCue?, near: Date? = nil, startHour: Int, endHour: Int, calendar: Calendar) {
        func suggested(_ moment: HabitCue.Moment) -> Int {
            Self.suggestedMinute(for: moment, startHour: startHour, endHour: endHour)
        }
        let glass = original != nil ? nil : near.map { date in
            let clock = calendar.dateComponents([.hour, .minute], from: date)
            let quarters = (Double((clock.hour ?? 0) * 60 + (clock.minute ?? 0)) / 15).rounded()
            return min(Int(quarters) * 15, 1440 - 15)
        }
        let nearest = glass.flatMap { minute in
            HabitCue.Moment.allCases.filter { $0 != .custom }.min { abs(suggested($0) - minute) < abs(suggested($1) - minute) }
        }
        let moment = original?.moment ?? nearest ?? .wakeUp
        self.original = original
        self.moment = moment
        text = original?.text ?? ""
        minuteOfDay = original?.minuteOfDay ?? glass ?? suggested(moment)
        keepsMinute = glass != nil
        self.startHour = startHour
        self.endHour = endHour
    }

    /// Choisir un autre moment propose son heure, sauf après un verre accepté.
    mutating func choose(_ moment: HabitCue.Moment) {
        guard moment != self.moment else { return }
        self.moment = moment
        guard !keepsMinute else { return }
        minuteOfDay = Self.suggestedMinute(for: moment, startHour: startHour, endHour: endHour)
    }

    /// L'heure pour un sélecteur : un jour fixe, sans changement d'heure.
    func clockTime(calendar: Calendar) -> Date {
        let day = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        return calendar.date(bySettingHour: minuteOfDay / 60, minute: minuteOfDay % 60, second: 0, of: day) ?? day
    }

    mutating func setClockTime(_ date: Date, calendar: Calendar) {
        let clock = calendar.dateComponents([.hour, .minute], from: date)
        minuteOfDay = (clock.hour ?? 0) * 60 + (clock.minute ?? 0)
    }

    /// « Autre moment » reçu d'un autre appareil : son texte est resté là-bas,
    /// et rien ne s'enregistre sans texte.
    var lacksReceivedWords: Bool {
        moment == .custom && original?.moment == .custom && original?.text == nil && HabitCue.cleanedText(text) == nil
    }

    /// Le texte libre s'arrête à la limite pendant la saisie.
    mutating func limitText() {
        if text.count > HabitCue.maxTextLength { text = String(text.prefix(HabitCue.maxTextLength)) }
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
    /// compte continue si le moment reste et que l'heure bouge d'une demi-heure
    /// au plus ; sinon il part d'aujourd'hui, ou de demain une fois l'heure et
    /// sa tolérance passées : un jour déjà perdu ne s'affiche pas.
    func cue(now: Date, calendar: Calendar) -> HabitCue? {
        var cue = HabitCue(moment: moment, text: text, minuteOfDay: minuteOfDay, startDay: DayKey.string(for: now, calendar: calendar))
        if let original, original.moment == moment, abs(original.minuteOfDay - minuteOfDay) <= Self.sameCueMinutes {
            cue.startDay = original.startDay
        } else if let target = calendar.date(bySettingHour: minuteOfDay / 60, minute: minuteOfDay % 60, second: 0, of: now),
                  now >= target.addingTimeInterval(TimeInterval(HabitCue.toleranceMinutes * 60)),
                  let tomorrow = DayMath.day(1, after: now, calendar: calendar) {
            cue.startDay = DayKey.string(for: tomorrow, calendar: calendar)
        }
        return cue.validated
    }
}

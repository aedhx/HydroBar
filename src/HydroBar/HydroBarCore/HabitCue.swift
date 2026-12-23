//
//  HabitCue.swift
//  HydroBar
//
//  Le déclic : « Quand je …, je bois un verre » (spec Coach § A3). Un moment
//  de la journée, une heure approximative, un seul à la fois. Le compte dit
//  les jours tenus, jamais les jours manqués. Réglage synchronisé `habitCue`.
//  Pur.
//

import Foundation

struct HabitCue: Codable, Equatable {
    static let key = "habitCue"
    static let maxTextLength = 60
    /// Un jour est tenu si une prise tombe à moins de ce nombre de minutes de l'heure choisie.
    static let toleranceMinutes = 60
    static let shownDays = 7

    enum Moment: String, CaseIterable, Codable {
        case wakeUp, breakfast, arriveWork, afterLunch, coffeeBreak, beforeMeeting, backHome, dinner, brushTeeth, afterSport, custom
    }

    var moment: Moment
    /// Seulement pour `custom`.
    var text: String?
    /// 0..<1440, à l'heure de l'horloge.
    var minuteOfDay: Int
    /// `yyyy-MM-dd` (`DayKey`).
    var startDay: String

    struct Progress: Equatable {
        let kept: Int
        let of: Int
    }

    // MARK: Jours tenus

    func isKept(on day: Date, events: [IntakeEvent], calendar: Calendar) -> Bool {
        guard let target = target(on: day, calendar: calendar) else { return false }
        return events.contains { !$0.isAggregate && abs($0.date.timeIntervalSince(target)) < Self.tolerance }
    }

    /// Les sept derniers jours qui comptent, au plus, depuis `startDay`. Un
    /// jour compte dès qu'il est tenu, sinon une fois l'heure et la tolérance
    /// passées : aujourd'hui, ou hier pour une heure proche de minuit.
    func progress(now: Date, events: [IntakeEvent], calendar: Calendar) -> Progress {
        let past = events.filter { $0.date <= now }
        var kept = 0, counted = 0, back = 0
        while counted < Self.shownDays, let day = DayMath.day(-back, after: now, calendar: calendar),
              IntakeLog.dayKey(for: day, calendar: calendar) >= startDay,
              let target = target(on: day, calendar: calendar) {
            if isKept(on: day, events: past, calendar: calendar) {
                kept += 1
                counted += 1
            } else if now >= target.addingTimeInterval(Self.tolerance) {
                counted += 1
            }
            back += 1
        }
        return Progress(kept: kept, of: counted)
    }

    private static var tolerance: TimeInterval { TimeInterval(toleranceMinutes * 60) }

    /// L'heure choisie à l'horloge de `day`. Une heure que ce jour n'a pas
    /// (minuit sauté) devient son début.
    private func target(on day: Date, calendar: Calendar) -> Date? {
        let start = calendar.startOfDay(for: day)
        guard let date = calendar.date(bySettingHour: minuteOfDay / 60, minute: minuteOfDay % 60, second: 0, of: start) else { return nil }
        return calendar.isDate(date, inSameDayAs: start) ? date : start
    }

    // MARK: Stockage

    /// Texte libre sur une ligne, sans espaces autour, coupé à 60 caractères ;
    /// `nil` s'il ne reste rien.
    static func cleanedText(_ raw: String?) -> String? {
        let line = (raw ?? "").components(separatedBy: .newlines).joined(separator: " ").trimmingCharacters(in: .whitespaces)
        let text = String(line.prefix(maxTextLength)).trimmingCharacters(in: .whitespaces)
        return text.isEmpty ? nil : text
    }

    /// Le déclic prêt à enregistrer ; `nil` s'il ne veut rien dire : moment
    /// libre sans texte, heure hors de la journée, jour de départ illisible.
    var validated: HabitCue? {
        guard (0..<1440).contains(minuteOfDay),
              DayKey.date(from: startDay, calendar: Calendar(identifier: .gregorian)) != nil else { return nil }
        var cue = self
        cue.text = moment == .custom ? Self.cleanedText(text) : nil
        return moment == .custom && cue.text == nil ? nil : cue
    }

    /// Illisible, ou d'un moment inconnu ici : aucun déclic.
    static func decode(_ raw: String) -> HabitCue? {
        (try? JSONDecoder().decode(HabitCue.self, from: Data(raw.utf8)))?.validated
    }

    /// Clés triées : la synchro compare des valeurs JSON. Vide si le déclic
    /// n'est pas valide : il ne s'enregistre pas.
    func encoded() -> String {
        guard let validated else { return "" }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(validated)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }
}

extension HabitCue {
    /// Un texte mal formé ne fait pas perdre un moment proposé.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(moment: try container.decode(Moment.self, forKey: .moment),
                  text: try? container.decodeIfPresent(String.self, forKey: .text),
                  minuteOfDay: try container.decode(Int.self, forKey: .minuteOfDay),
                  startDay: try container.decode(String.self, forKey: .startDay))
    }
}

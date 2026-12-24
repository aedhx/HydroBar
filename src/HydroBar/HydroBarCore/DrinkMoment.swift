//
//  DrinkMoment.swift
//  HydroBarCore
//
//  Quand une prise a eu lieu, d'après la phrase : jamais dans le futur, au
//  plus sept jours en arrière.
//

import Foundation

struct DrinkMoment {
    let reading: DrinkPhraseReading
    let now: Date
    let calendar: Calendar
    /// Le jour passé dont le détail est ouvert ; `nil` : aujourd'hui.
    var shownDay: Date?

    static let maxDays = 7
    /// « À 16 h » dit à 15 h 55 : maintenant. Plus loin, c'est un projet.
    private static let tolerance: TimeInterval = 10 * 60

    private typealias Refusal = DrinkPhraseParser.Refusal

    /// Les repères de temps de la phrase.
    private struct Marks {
        var days: [Int] = []
        var parts: [DayPart] = []
        /// « Hier », « aujourd'hui » : un jour compté depuis aujourd'hui. « Ce matin » n'en est pas un.
        var namesDay = false
        var isAnchored = false

        init(_ items: [DrinkPhraseItem]) {
            for item in items {
                switch item.tag {
                case .day(let offset):
                    days.append(offset)
                    namesDay = true
                case .part(let part): parts.append(part)
                case .meal(let part):
                    parts.append(part)
                    isAnchored = true
                case .dayPart(let offset, let part):
                    days.append(offset)
                    parts.append(part)
                    namesDay = namesDay || offset > 0
                default: break
                }
            }
            isAnchored = isAnchored || !days.isEmpty
        }
    }

    func date() throws -> Date {
        var marks = Marks(reading.items)
        var clock = reading.clocks.first
        // « Hier soir à 2 h du matin »
        if let hour = clock?.hour, hour < 6, marks.parts.contains(.morning), marks.parts.contains(where: \.isNight) {
            marks.parts.removeAll { $0 == .morning }
            clock?.half = .morning
        }
        guard Set(marks.days).count <= 1, Set(marks.parts).count <= 1, reading.clocks.count <= 1 else { throw Refusal.unclear }
        let (day, part) = (marks.days.first ?? 0, marks.parts.first)
        // « Je bois un café le matin » est une habitude, « un café le soir » un sujet.
        if reading.has(.drinking), day != 0 || part != nil || clock != nil || reading.saysAgo { throw Refusal.unclear }
        if part != nil, clock == nil, !marks.isAnchored, !reading.saysPast { throw Refusal.unclear }

        if let shownDay, !marks.namesDay, !reading.saysAgo { return try date(on: shownDay, clock: clock, part: part) }
        if reading.saysAgo {
            guard marks.days.isEmpty, part == nil else { throw Refusal.unclear }
            // « Il y a 2 heures » se compte depuis maintenant, jamais dans un jour passé.
            if shownDay != nil, reading.elapsed != nil { throw Refusal.otherDay }
            return try shown(try elapsedDate())
        }
        guard day <= Self.maxDays else { throw Refusal.tooOld }
        if let clock { return try shown(try clockDate(clock, part: part, daysAgo: day)) }
        if let part {
            // « Gestern Nacht » finit ce matin.
            let days = part == .smallHours ? max(day - 1, 0) : day
            return try shown(min(try at(daysAgo: days, part.clock.hour, part.clock.minute), now))
        }
        return try shown(day == 0 ? now : try at(daysAgo: day, 12, 0))
    }

    /// Un jour passé : l'heure dite, telle quelle. Rien n'y est « la plus récente ».
    private func date(on day: Date, clock: DrinkPhraseReading.Clock?, part: DayPart?) throws -> Date {
        var time = (hour: 12, minute: 0)
        if let clock {
            guard clock.hour <= 24 else { throw Refusal.unclear }
            guard let hour = try hours(clock, part: part, isToday: false).first else { throw Refusal.unclear }
            time = (hour % 24, clock.minute)
        } else if let part { time = part.clock }
        guard let date = calendar.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: calendar.startOfDay(for: day)) else { throw Refusal.unclear }
        return date
    }

    /// Un jour dit, compté depuis aujourd'hui, doit être celui du détail ouvert.
    private func shown(_ date: Date) throws -> Date {
        guard let shownDay, !calendar.isDate(date, inSameDayAs: shownDay) else { return date }
        throw Refusal.otherDay
    }

    private func elapsedDate() throws -> Date {
        switch (reading.elapsed, reading.elapsedDays) {
        case (let seconds?, nil):
            let date = now.addingTimeInterval(-seconds)
            guard date >= (try at(daysAgo: Self.maxDays, 0, 0)) else { throw Refusal.tooOld }
            return date
        case (nil, let days?):
            guard days <= Double(Self.maxDays) else { throw Refusal.tooOld }
            return days < 1 ? now : try at(daysAgo: Int(days), 12, 0)
        default:
            // « Il y a 25 cl dans mon verre »
            throw Refusal.unclear
        }
    }

    private func clockDate(_ clock: DrinkPhraseReading.Clock, part: DayPart?, daysAgo: Int) throws -> Date {
        guard clock.hour < 24 else { throw Refusal.unclear }
        let isNight = part?.isNight == true
        var (hours, days) = (try hours(clock, part: part, isToday: daysAgo == 0), daysAgo)
        // « Last night at 1 » : la nuit qui suit hier soir.
        if isNight, hours[0] < 9 {
            // « Ce soir à 1 h » est à venir, sauf dit après minuit.
            guard days > 0 || part != .evening || isAfterMidnight else { throw Refusal.unclear }
            days = max(days - 1, 0)
        }
        let dates = try hours.map { try at(daysAgo: days, $0, clock.minute) }
        if let date = dates.last(where: { $0 <= now.addingTimeInterval(Self.tolerance) }) { return min(date, now) }
        // À 0 h 20, « à 23 h » est hier ; « I drank it at 11 at night » le dit aussi l'après-midi.
        let isYesterday = isAfterMidnight && (part == nil || isNight) || isNight && part != .evening && reading.saysPast
        guard days == 0, isYesterday, let hour = hours.last else { throw Refusal.unclear }
        return try at(daysAgo: 1, hour, clock.minute)
    }

    /// Les heures possibles, de la plus tôt à la plus tard.
    private func hours(_ clock: DrinkPhraseReading.Clock, part: DayPart?, isToday: Bool) throws -> [Int] {
        let hour = clock.hour
        let afternoon = hour < 12 ? hour + 12 : hour
        switch (clock.half, part) {
        case (.afternoon?, _), (nil, .afternoon?): return [afternoon]
        case (.morning?, _):
            guard hour <= 12 else { throw Refusal.unclear }
            return [hour % 12]
        case (nil, .noon?): return [hour < 4 ? afternoon : hour]
        case (nil, .morning?), (nil, .dawn?): return [hour]
        case (nil, .evening?), (nil, .night?), (nil, .smallHours?):
            return hour == 12 || hour < (part == .smallHours ? 9 : 5) ? [hour % 12] : [afternoon]
        case (nil, nil):
            // Aujourd'hui, de 1 à 12 sans précision, la plus récente des deux heures passées ; « hier à 8 h » se lit tel quel.
            guard isToday, !clock.isExact else { return [hour] }
            if hour == 12, isAfterMidnight { return [0, 12] }
            return (1...11).contains(hour) ? [hour, afternoon] : [hour]
        }
    }

    private var isAfterMidnight: Bool { calendar.component(.hour, from: now) < 5 }

    private func at(daysAgo: Int, _ hour: Int, _ minute: Int) throws -> Date {
        guard let day = calendar.date(byAdding: .day, value: -daysAgo, to: calendar.startOfDay(for: now)),
              let date = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) else { throw Refusal.unclear }
        return date
    }
}

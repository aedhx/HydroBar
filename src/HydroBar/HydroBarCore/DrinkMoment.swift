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

    static let maxDays = 7
    /// « À 16 h » dit à 15 h 55 : maintenant. Plus loin, c'est un projet.
    private static let tolerance: TimeInterval = 10 * 60

    private typealias Refusal = DrinkPhraseParser.Refusal

    func date() throws -> Date {
        var days: [Int] = [], parts: [DayPart] = [], isAnchored = !reading.clocks.isEmpty
        for item in reading.items {
            switch item.tag {
            case .day(let offset): days.append(offset)
            case .part(let part): parts.append(part)
            case .meal(let part):
                parts.append(part)
                isAnchored = true
            case .dayPart(let offset, let part):
                days.append(offset)
                parts.append(part)
            default: break
            }
        }
        isAnchored = isAnchored || !days.isEmpty
        guard Set(days).count <= 1, Set(parts).count <= 1, reading.clocks.count <= 1 else { throw Refusal.unclear }
        // « Je bois un café le matin » est une habitude, « un café le soir » un sujet.
        let isToday = days.first ?? 0 == 0 && parts.isEmpty && reading.clocks.isEmpty
        if reading.has(.drinking), !isToday || reading.saysAgo { throw Refusal.unclear }
        if !parts.isEmpty, !isAnchored, !reading.saysPast { throw Refusal.unclear }

        if reading.saysAgo {
            guard days.isEmpty, parts.isEmpty else { throw Refusal.unclear }
            return try elapsedDate()
        }
        let day = days.first ?? 0
        guard day <= Self.maxDays else { throw Refusal.tooOld }
        if let clock = reading.clocks.first { return try clockDate(clock, part: parts.first, daysAgo: day) }
        if let part = parts.first { return min(try at(daysAgo: day, part.clock.hour, part.clock.minute), now) }
        return day == 0 ? now : try at(daysAgo: day, 12, 0)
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
        var hour = clock.hour
        guard hour < 24 else { throw Refusal.unclear }
        switch (clock.half, part) {
        case (.afternoon?, _): hour = hour < 12 ? hour + 12 : hour
        case (.morning?, _):
            guard hour <= 12 else { throw Refusal.unclear }
            hour %= 12
        case (nil, .afternoon?): hour = hour < 12 ? hour + 12 : hour
        case (nil, .evening?):
            guard hour != 12 else { throw Refusal.unclear }
            hour = hour < 12 ? hour + 12 : hour
        case (nil, .noon?): hour = hour < 4 ? hour + 12 : hour
        case (nil, .morning?): break
        case (nil, nil):
            // « At 4 » : 16 h, si 16 h est passé. « At 9 » reste 9 h.
            if reading.lexicon.usesTwelveHours || clock.isTwelveHour, (1...6).contains(hour),
               try at(daysAgo: daysAgo, hour + 12, clock.minute) <= now { hour += 12 }
        }
        let date = try at(daysAgo: daysAgo, hour, clock.minute)
        guard date > now else { return date }
        guard date <= now.addingTimeInterval(Self.tolerance) else { throw Refusal.unclear }
        return now
    }

    private func at(daysAgo: Int, _ hour: Int, _ minute: Int) throws -> Date {
        guard let day = calendar.date(byAdding: .day, value: -daysAgo, to: calendar.startOfDay(for: now)),
              let date = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) else { throw Refusal.unclear }
        return date
    }
}

extension DrinkLexicon {
    /// « At 4 », « a las 4 », « 4点 » : l'heure se dit souvent sur douze.
    var usesTwelveHours: Bool { ["en", "es", "ja", "nl", "zh-Hans"].contains(language) }
}

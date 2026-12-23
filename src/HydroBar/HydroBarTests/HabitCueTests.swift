//
//  HabitCueTests.swift
//  HydroBarTests
//
//  Le déclic « Quand je …, je bois un verre » (spec Coach § A3).
//

import Foundation
import Testing
@testable import HydroBar

private func paris(_ identifier: Calendar.Identifier = .gregorian) -> Calendar {
    var calendar = Calendar(identifier: identifier)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}

/// Décembre 2026, sauf mention contraire.
private func at(_ day: Int, _ hour: Int, _ minute: Int = 0, _ second: Int = 0, month: Int = 12) -> Date {
    paris().date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute, second: second))!
}

private func glass(_ date: Date, aggregate: Bool = false) -> IntakeEvent {
    IntakeEvent(date: date, amountMl: 200, isAggregate: aggregate)
}

private func cue(_ hour: Int, _ minute: Int = 0, since startDay: String = "2026-12-01") -> HabitCue {
    HabitCue(moment: .breakfast, text: nil, minuteOfDay: hour * 60 + minute, startDay: startDay)
}

@Suite struct HabitCueTests {
    private func kept(_ cue: HabitCue, on day: Date, _ events: [IntakeEvent], _ calendar: Calendar = paris()) -> Bool {
        cue.isKept(on: day, events: events, calendar: calendar)
    }

    // MARK: Tenu

    @Test func aDrinkLessThanAnHourAwayKeepsTheDay() {
        let morning = cue(8, 30)
        for (date, expected) in [(at(16, 7, 30), false), (at(16, 7, 30, 1), true), (at(16, 8, 30), true),
                                 (at(16, 9, 29, 59), true), (at(16, 9, 30), false), (at(15, 8, 30), false)] {
            #expect(kept(morning, on: at(16, 12), [glass(date)]) == expected, "\(date)")
        }
        #expect(!kept(morning, on: at(16, 12), []))
        #expect(!kept(morning, on: at(16, 12), [glass(at(16, 8, 30), aggregate: true)]))
    }

    /// Minuit ne coupe pas la tolérance.
    @Test func aCueNearMidnight() {
        #expect(kept(cue(23, 45), on: at(16, 12), [glass(at(17, 0, 20))]))
        #expect(kept(cue(0, 10), on: at(16, 12), [glass(at(15, 23, 50))]))
    }

    @Test(arguments: [(10, 25), (3, 29)])
    func theHourIsTheOneOnTheClock(_ month: Int, _ day: Int) {
        let noon = at(day, 12, month: month)
        #expect(kept(cue(8), on: noon, [glass(at(day, 8, 59, month: month))]))
        #expect(!kept(cue(8), on: noon, [glass(at(day, 9, 1, month: month))]))
        #expect(!kept(cue(8), on: noon, [glass(at(day, 6, 59, month: month))]))
    }

    /// Le Caire : le 30 avril 2027 commence à 1 h, « 0 h 05 » n'existe pas.
    @Test func aDayWithoutMidnightStaysThatDay() {
        var cairo = Calendar(identifier: .gregorian)
        cairo.timeZone = TimeZone(identifier: "Africa/Cairo")!
        let start = cairo.startOfDay(for: cairo.date(from: DateComponents(year: 2027, month: 4, day: 30, hour: 12))!)
        #expect(kept(cue(0, 5), on: start, [glass(start.addingTimeInterval(600))], cairo))
        #expect(!kept(cue(0, 5), on: start, [glass(start.addingTimeInterval(86_400))], cairo))
    }

    // MARK: Compte

    private func progress(_ cue: HabitCue, now: Date, drinks: [Date], _ calendar: Calendar = paris()) -> HabitCue.Progress {
        cue.progress(now: now, events: drinks.map { glass($0) }, calendar: calendar)
    }

    @Test func daysCountSinceTheStart() {
        let started = cue(8, since: "2026-12-12")
        let drinks = [at(11, 8), at(12, 8), at(13, 8, 30), at(15, 7, 45), at(16, 8, 10)]
        #expect(progress(started, now: at(16, 12), drinks: drinks) == .init(kept: 4, of: 5))
        #expect(progress(started, now: at(16, 12), drinks: drinks, paris(.buddhist)) == .init(kept: 4, of: 5))
    }

    @Test func atMostSevenDays() {
        #expect(HabitCue.shownDays == 7)
        let drinks = (1...16).map { at($0, 8) }
        #expect(progress(cue(8), now: at(16, 12), drinks: drinks) == .init(kept: 7, of: 7))
        // Le 9 est sorti de la fenêtre, le 10 y est.
        #expect(progress(cue(8), now: at(16, 12), drinks: [at(9, 8)]) == .init(kept: 0, of: 7))
        #expect(progress(cue(8), now: at(16, 12), drinks: [at(10, 8)]) == .init(kept: 1, of: 7))
    }

    /// Aujourd'hui n'entre dans le compte qu'une fois tenu, ou sa fenêtre passée.
    @Test func todayCountsOnceKeptOrOver() {
        let started = cue(8, since: "2026-12-14")
        let before = [at(14, 8), at(15, 8)]
        #expect(progress(started, now: at(16, 7), drinks: before) == .init(kept: 2, of: 2))
        #expect(progress(started, now: at(16, 8, 59, 59), drinks: before) == .init(kept: 2, of: 2))
        #expect(progress(started, now: at(16, 9), drinks: before) == .init(kept: 2, of: 3))
        #expect(progress(started, now: at(16, 7, 40), drinks: before + [at(16, 7, 30)]) == .init(kept: 3, of: 3))
        // Une prise à venir (horloge en avance) ne tient pas le jour.
        #expect(progress(started, now: at(16, 7, 40), drinks: before + [at(16, 8)]) == .init(kept: 2, of: 2))
    }

    /// En attendant aujourd'hui, la semaine montrée garde sept jours.
    @Test func aPendingTodayDoesNotShrinkTheWeek() {
        #expect(progress(cue(8), now: at(16, 7), drinks: [at(9, 8)]) == .init(kept: 1, of: 7))
    }

    /// 23 h 45 : à 0 h 20, hier peut encore être tenu.
    @Test func yesterdayStaysOpenAcrossMidnight() {
        let late = cue(23, 45, since: "2026-12-15")
        #expect(progress(late, now: at(16, 0, 20), drinks: []) == .init(kept: 0, of: 0))
        #expect(progress(late, now: at(16, 0, 45), drinks: []) == .init(kept: 0, of: 1))
        #expect(progress(late, now: at(16, 0, 20), drinks: [at(16, 0, 10)]) == .init(kept: 1, of: 1))
    }

    @Test func aStartToComeCountsNothing() {
        #expect(progress(cue(8, since: "2026-12-20"), now: at(16, 12), drinks: [at(16, 8)]) == .init(kept: 0, of: 0))
    }

    @Test(arguments: [(10, 27), (3, 31)])
    func theCountCrossesAClockChange(_ month: Int, _ day: Int) {
        let drinks = (0..<7).map { at(day - $0, 8, month: month) }
        let started = cue(8, since: "2026-01-01")
        #expect(progress(started, now: at(day, 12, month: month), drinks: drinks) == .init(kept: 7, of: 7))
    }

    // MARK: Stockage

    @Test func itSurvivesStorage() {
        #expect(HabitCue.key == "habitCue")
        #expect(HabitCue.Moment.allCases.count == 11)
        for moment in HabitCue.Moment.allCases where moment != .custom {
            let saved = HabitCue(moment: moment, text: nil, minuteOfDay: 510, startDay: "2026-12-16")
            #expect(HabitCue.decode(saved.encoded()) == saved)
        }
        #expect(cue(8, 30).encoded() == #"{"minuteOfDay":510,"moment":"breakfast","startDay":"2026-12-01"}"#)
    }

    /// Le texte libre est peut-être médical : il ne part jamais dans iCloud.
    @Test func freeTextStaysOutOfTheSyncedValue() throws {
        let cue = HabitCue(moment: .custom, text: "je prends mes médicaments", minuteOfDay: 600, startDay: "2026-12-16")
        let synced = #"{"minuteOfDay":600,"moment":"custom","startDay":"2026-12-16"}"#
        #expect(cue.encoded() == synced)
        let direct = try #require(String(data: JSONEncoder().encode(cue), encoding: .utf8))
        #expect(!direct.contains("médicaments") && !direct.contains("text"))
        // Ici, le texte revient ; sur l'autre appareil, l'heure seule.
        #expect(HabitCue.decode(synced, localText: cue.encodedText()) == cue)
        let elsewhere = try #require(HabitCue.decode(synced))
        #expect(elsewhere.moment == .custom && elsewhere.text == nil && elsewhere.minuteOfDay == 600)
        // Un texte trouvé dans la valeur synchronisée est ignoré.
        #expect(HabitCue.decode(#"{"minuteOfDay":600,"moment":"custom","startDay":"2026-12-16","text":"x"}"#) == elsewhere)
    }

    /// Le déclic changé sur l'autre appareil ne reprend pas le texte de l'ancien.
    @Test func theTextBelongsToOneCue() {
        let cue = HabitCue(moment: .custom, text: "je sors le chien", minuteOfDay: 600, startDay: "2026-12-16")
        let local = cue.encodedText()
        for synced in [#"{"minuteOfDay":660,"moment":"custom","startDay":"2026-12-16"}"#,
                       #"{"minuteOfDay":600,"moment":"custom","startDay":"2026-12-17"}"#,
                       #"{"minuteOfDay":600,"moment":"dinner","startDay":"2026-12-16"}"#] {
            let read = HabitCue.decode(synced, localText: local)
            #expect(read != nil && read?.text == nil, "\(synced)")
        }
        for bad in ["", "x", "{}", "null", #"{"minuteOfDay":600,"startDay":"2026-12-16","text":"  "}"#] {
            let read = HabitCue.decode(cue.encoded(), localText: bad)
            #expect(read != nil && read?.text == nil, "\(bad)")
        }
        // Rien à garder pour un moment proposé : l'ancien texte s'efface.
        #expect(HabitCue(moment: .dinner, text: "reste", minuteOfDay: 600, startDay: "2026-12-16").encodedText().isEmpty)
    }

    /// La phrase met déjà sa ponctuation.
    @Test func theFinalPeriodIsDropped() {
        #expect(HabitCue.cleanedText(" je nourris le chat . ") == "je nourris le chat")
        #expect(HabitCue.cleanedText("je prends le n° 4.5.") == "je prends le n° 4.5")
        #expect(HabitCue.cleanedText("猫にごはんをあげる。") == "猫にごはんをあげる")
        #expect(HabitCue.cleanedText(" . ") == nil)
    }

    @Test func freeTextIsTrimmedAndNeverEmpty() {
        func saved(_ text: String?, _ moment: HabitCue.Moment = .custom) -> HabitCue? {
            let cue = HabitCue(moment: moment, text: text, minuteOfDay: 600, startDay: "2026-12-16")
            return HabitCue.decode(cue.encoded(), localText: cue.encodedText())
        }
        #expect(saved("  je sors le chien \n")?.text == "je sors le chien")
        #expect(saved("je sors\nle chien")?.text == "je sors le chien")
        #expect(saved(String(repeating: "é", count: 80))?.text == String(repeating: "é", count: 60))
        #expect(saved(String(repeating: "a", count: 59) + " bc")?.text == String(repeating: "a", count: 59))
        // Un moment libre sans texte ne s'enregistre pas.
        for empty in [nil, "", "  \n "] { #expect(saved(empty) == nil) }
        let blank = HabitCue(moment: .custom, text: " ", minuteOfDay: 600, startDay: "2026-12-16")
        #expect(blank.encoded().isEmpty && blank.encodedText().isEmpty)
        // Le texte n'appartient qu'au moment libre.
        #expect(saved("reste", .dinner) == HabitCue(moment: .dinner, text: nil, minuteOfDay: 600, startDay: "2026-12-16"))
    }

    @Test func aNewerCueIsReadAndABadOneIsNot() {
        let newer = #"{"minuteOfDay":510,"moment":"breakfast","place":"cuisine","startDay":"2026-12-01","text":4}"#
        #expect(HabitCue.decode(newer) == cue(8, 30))
        for bad in ["", "x", "{}", "null",
                    #"{"minuteOfDay":510,"moment":"moonrise","startDay":"2026-12-01"}"#,
                    #"{"minuteOfDay":1440,"moment":"dinner","startDay":"2026-12-01"}"#,
                    #"{"minuteOfDay":-1,"moment":"dinner","startDay":"2026-12-01"}"#,
                    #"{"minuteOfDay":510,"moment":"dinner","startDay":"hier"}"#] {
            #expect(HabitCue.decode(bad) == nil, "\(bad)")
        }
        #expect(HabitCue.decode(#"{"minuteOfDay":1439,"moment":"dinner","startDay":"2026-12-01"}"#) != nil)
    }
}

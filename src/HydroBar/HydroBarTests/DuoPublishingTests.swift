//
//  DuoPublishingTests.swift
//  HydroBarTests
//
//  « À deux » : quels jours publier, lesquels retirer, et lesquels ne
//  partent jamais.
//

import Foundation
import Testing
@testable import HydroBar

private func calendar(_ zone: String, _ identifier: Calendar.Identifier = .gregorian) -> Calendar {
    var calendar = Calendar(identifier: identifier)
    calendar.timeZone = TimeZone(identifier: zone)!
    return calendar
}

private let paris = calendar("Europe/Paris")
private let newYork = calendar("America/New_York")

/// 2026, à l'heure de Paris.
private func at(_ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
    paris.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
}

private func today(_ date: Date, _ amountMl: Double = 0) -> HydrationStats.Today {
    HydrationStats.Today(date: date, amountMl: amountMl, targetMl: 2000)
}

private func entry(_ date: Date, _ amountMl: Double, of targetMl: Double = 2000) -> HistoryEntry {
    HistoryEntry(date: date, amountMl: amountMl, targetMl: targetMl)
}

@Suite struct DuoPublishingTests {
    // MARK: - Ma bonne journée

    /// La moitié de l'objectif du jour, comme la série calme.
    @Test func halfTheGoalOfTheDayIsAGoodDay() {
        let history = [entry(at(12, 20), 1000), entry(at(12, 21), 900), entry(at(12, 22), 900, of: 1800), entry(at(12, 23), 0, of: 0)]
        #expect(DuoPublishing.goodDays(history: history, today: today(at(12, 24), 1000), calendar: paris)
                == ["2026-12-20", "2026-12-22", "2026-12-24"])
    }

    @Test func theSameDaysAsTheCalmStreak() {
        let history = (1...23).map { entry(paris.startOfDay(for: at(12, $0)), Double($0 % 4) * 500) }
        let good = DuoPublishing.goodDays(history: history, today: today(at(12, 24), 1500), calendar: paris)
        let streak = StreakEngine.status(entries: history, pauses: [], leave: nil, today: at(12, 24),
                                         todayAmountMl: 1500, todayGoalMl: 2000, calendar: paris)
        #expect(good.count == streak.totalRegularDays)
        #expect(Set(streak.recentDays.filter { $0.mark == .regular }.map(\.dayKey)) == good.filter { $0 >= "2026-12-18" })
    }

    /// Le total en cours fait foi : l'historique peut avoir un temps de retard.
    @Test func todayWinsOverItsHistoryEntry() {
        let history = [entry(at(12, 24, 0), 1500)]
        #expect(DuoPublishing.goodDays(history: history, today: today(at(12, 24), 200), calendar: paris).isEmpty)
    }

    /// Une prise datée de demain (horloge reculée) ne fait pas une bonne journée.
    @Test func aDayToComeIsNotAGoodDay() {
        #expect(DuoPublishing.goodDays(history: [entry(at(12, 25), 2000), entry(at(12, 23), 2000)], today: today(at(12, 24)), calendar: paris)
                == ["2026-12-23"])
    }

    @Test func keysAreGregorianInMyZone() {
        let now = at(12, 25, 2)
        #expect(DuoPublishing.goodDays(history: [], today: today(now, 2000), calendar: calendar("Europe/Paris", .buddhist)) == ["2026-12-25"])
        #expect(DuoPublishing.goodDays(history: [], today: today(now, 2000), calendar: newYork) == ["2026-12-24"])
    }

    // MARK: - Rapprochement

    private func snapshot(published: Set<String> = [], linkedAt: Date? = at(11, 1), role: DuoRole = .owner) -> DuoSnapshot {
        let me = DuoSnapshot.Person(goodDays: published)
        let them = DuoSnapshot.Person(goodDays: ["2026-10-01", "2026-12-02"])
        return DuoSnapshot(role: role, owner: role == .owner ? me : them, guest: role == .owner ? them : me,
                           guestIn: true, linkedAt: linkedAt)
    }

    private func changes(_ good: Set<String>, _ snapshot: DuoSnapshot, here: Set<String> = [], now: Date = at(12, 24),
                         calendar: Calendar = paris) -> DuoPublishing.Changes {
        DuoPublishing.changes(goodDays: good, snapshot: snapshot, publishedHere: here, now: now, calendar: calendar)
    }

    @Test(arguments: DuoRole.allCases)
    func onlyMissingDaysAreWritten(_ role: DuoRole) {
        let result = changes(["2026-12-22", "2026-12-23", "2026-12-24"], snapshot(published: ["2026-12-22"], role: role), here: ["2026-12-22"])
        #expect(result == DuoPublishing.Changes(write: ["2026-12-23", "2026-12-24"], remove: []))
    }

    @Test func nothingBeforeTheLinkIsWritten() {
        let good: Set<String> = ["2026-12-21", "2026-12-22", "2026-12-23"]
        #expect(changes(good, snapshot(linkedAt: at(12, 22, 23))).write == ["2026-12-22", "2026-12-23"])
        #expect(changes(good, snapshot(linkedAt: nil)) == DuoPublishing.Changes())
        #expect(changes(good, snapshot(linkedAt: at(12, 30))) == DuoPublishing.Changes())
    }

    /// Place encore libre, ou l'un des deux parti : rien ne part.
    @Test func nothingIsPublishedUnlessTogether() {
        var data = snapshot(published: ["2026-12-20"])
        data.guestIn = false
        #expect(changes(["2026-12-24"], data, here: ["2026-12-20"]) == DuoPublishing.Changes())
        for leaver in DuoRole.allCases {
            var data = snapshot(published: ["2026-12-20"])
            if leaver == .owner { data.owner.left = true } else { data.guest.left = true }
            #expect(changes(["2026-12-24"], data, here: ["2026-12-20"]) == DuoPublishing.Changes())
        }
    }

    /// Une prise retirée après coup : seul l'appareil qui a publié le jour le
    /// retire. L'autre n'a peut-être pas encore reçu tout le journal.
    @Test func aDayNoLongerGoodIsRemovedByItsDeviceOnly() {
        let data = snapshot(published: ["2026-12-22", "2026-12-23"])
        #expect(changes(["2026-12-23"], data, here: ["2026-12-22", "2026-12-23"]) == DuoPublishing.Changes(write: [], remove: ["2026-12-22"]))
        #expect(changes([], data, here: ["2026-12-23"]) == DuoPublishing.Changes(write: [], remove: ["2026-12-23"]))
        #expect(changes([], data) == DuoPublishing.Changes())
    }

    /// Une prise ajoutée après coup rend le jour bon : il part.
    @Test func aDayCorrectedLaterIsWritten() {
        #expect(changes(["2026-12-05"], snapshot()).write == ["2026-12-05"])
    }

    /// Déjà retiré du serveur : rien à retirer deux fois.
    @Test func onlyPublishedDaysAreRemoved() {
        #expect(changes([], snapshot(), here: ["2026-12-22"]) == DuoPublishing.Changes())
    }

    /// 35 jours avant le 24 décembre : le 19 novembre. Au-delà, l'auteur
    /// retire, quel que soit l'appareil, et ne réécrit pas.
    @Test func daysOlderThanThirtyFiveAreRemovedByTheirAuthor() {
        let days: Set<String> = ["2026-11-18", "2026-11-19"]
        #expect(changes(days, snapshot(published: days)) == DuoPublishing.Changes(write: [], remove: ["2026-11-18"]))
        #expect(changes(days, snapshot()) == DuoPublishing.Changes(write: ["2026-11-19"], remove: []))
    }

    /// Les jours de l'autre, même vieux, ne sont pas à nous.
    @Test func theOthersDaysAreNeverTouched() {
        #expect(changes([], snapshot(), here: ["2026-12-02", "2026-10-01"]).remove.isEmpty)
    }

    /// Une clé à venir, d'où qu'elle vienne, ne part pas ; publiée ici depuis
    /// un fuseau en avance, elle est retirée et reviendra demain.
    @Test func aFutureDayIsNeitherWrittenNorKept() {
        #expect(changes(["2026-12-24", "2026-12-25"], snapshot()).write == ["2026-12-24"])
        let now = at(12, 25, 2)
        let good = DuoPublishing.goodDays(history: [], today: today(now, 2000), calendar: newYork)
        #expect(changes(good, snapshot(published: ["2026-12-25"]), here: ["2026-12-25"], now: now, calendar: newYork)
                == DuoPublishing.Changes(write: ["2026-12-24"], remove: ["2026-12-25"]))
    }

    /// Vol vers l'est le soir du lien : le jour du lien change de date, mais
    /// une journée déjà publiée et toujours bonne reste.
    @Test func aPublishedDayStaysWhenTheLinkDayShifts() {
        let linkedAt = at(12, 23, 2)
        let good: Set<String> = ["2026-12-22"]
        #expect(changes(good, snapshot(linkedAt: linkedAt), calendar: newYork).write == good)
        #expect(changes(good, snapshot(published: good, linkedAt: linkedAt), here: good) == DuoPublishing.Changes())
    }

    @Test func anotherCalendarPublishesTheSameDays() {
        let thai = calendar("Europe/Paris", .buddhist)
        #expect(changes(["2026-11-18", "2026-12-24"], snapshot(published: ["2026-11-10"]), calendar: thai)
                == DuoPublishing.Changes(write: ["2026-12-24"], remove: ["2026-11-10"]))
    }

    /// Ce qu'on écrit se relit : les deux moitiés s'accordent.
    @Test func whatIsPublishedIsWhatIsCounted() {
        let good = DuoPublishing.goodDays(history: (1...23).map { entry(at(12, $0), 2000) }, today: today(at(12, 24), 2000), calendar: paris)
        var data = snapshot(linkedAt: at(12, 10))
        data.owner.goodDays = changes(good, data).write
        data.guest.goodDays = good
        guard case .together(let duo) = DuoReducer.state(of: .live(data), now: at(12, 24), calendar: paris) else {
            Issue.record("à deux")
            return
        }
        #expect(duo.goodDaysThisMonth == 15)
        #expect(changes(good, data, here: data.owner.goodDays) == DuoPublishing.Changes())
    }
}

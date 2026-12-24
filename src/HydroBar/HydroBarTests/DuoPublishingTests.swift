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
private let tokyo = calendar("Asia/Tokyo")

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

private func live(_ snapshot: DuoSnapshot, _ calendar: Calendar) -> DuoLink {
    .live(snapshot, since: snapshot.linkedAt.map { DuoLink.Start(linkedAt: $0, dayKey: DayKey.string(for: $0, calendar: calendar)) })
}

/// Un appareil qui a déjà publié `days` dans ce fuseau.
private func ledger(_ days: Set<String>, _ calendar: Calendar) -> DuoPublishing.Ledger {
    var ledger = DuoPublishing.Ledger()
    var data = DuoSnapshot(role: .owner, guestIn: true)
    data.linkedAt = at(1, 1)
    _ = DuoPublishing.changes(goodDays: [], link: live(data, calendar), ledger: &ledger, now: at(1, 2), calendar: calendar)
    ledger.record(DuoPublishing.Changes(write: days))
    return ledger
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
        var ledger = ledger(here, calendar)
        return DuoPublishing.changes(goodDays: good, link: live(snapshot, calendar), ledger: &ledger, now: now, calendar: calendar)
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

    /// La fiche de l'invité manque un instant : le lien connu s'affiche
    /// encore, mais la zone est peut-être neuve. Rien ne part avant de savoir
    /// depuis quand on est à deux avec cette personne.
    @Test func nothingIsPublishedWhileTheStartIsMissing() {
        let known = live(snapshot(), paris)
        let blink = DuoReducer.link(after: .success(snapshot(published: ["2026-12-20"], linkedAt: nil)), known: known, calendar: paris)
        var ledger = ledger(["2026-12-20"], paris)
        let before = ledger
        #expect(DuoPublishing.changes(goodDays: ["2026-12-24"], link: blink, ledger: &ledger, now: at(12, 24), calendar: tokyo)
                == DuoPublishing.Changes())
        #expect(ledger == before)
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

    /// Une clé à venir, d'où qu'elle vienne, ne part pas ; publiée ici avec
    /// une horloge en avance, elle est retirée et reviendra demain.
    @Test func aFutureDayIsNeitherWrittenNorKept() {
        #expect(changes(["2026-12-24", "2026-12-25"], snapshot()).write == ["2026-12-24"])
        let now = at(12, 25, 2)
        let good = DuoPublishing.goodDays(history: [], today: today(now, 2000), calendar: newYork)
        #expect(changes(good, snapshot(published: ["2026-12-25"]), here: ["2026-12-25"], now: now, calendar: newYork)
                == DuoPublishing.Changes(write: ["2026-12-24"], remove: ["2026-12-25"]))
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
        guard case .together(let duo) = DuoReducer.state(of: live(data, paris), now: at(12, 24), calendar: paris) else {
            Issue.record("à deux")
            return
        }
        #expect(duo.goodDaysThisMonth == 15)
        #expect(changes(good, data, here: data.owner.goodDays) == DuoPublishing.Changes())
    }
}

// MARK: - Voyages

/// Un de mes appareils : son registre, et le journal synchronisé entre tous.
private struct Device {
    var ledger = DuoPublishing.Ledger()

    /// Ouvre l'app : calcule, publie, et note ce qui est parti.
    @discardableResult
    mutating func open(_ drinks: [Date], _ zone: inout DuoSnapshot, now: Date, _ calendar: Calendar) -> DuoPublishing.Changes {
        let log = IntakeLog(events: drinks.filter { $0 <= now }.map { IntakeEvent(date: $0, amountMl: 1500) })
        let good = DuoPublishing.goodDays(history: log.dailyEntries(calendar: calendar, defaultGoal: 2000),
                                          today: today(now, log.total(on: now, calendar: calendar)), calendar: calendar)
        let changes = DuoPublishing.changes(goodDays: good, link: live(zone, paris), ledger: &ledger, now: now, calendar: calendar)
        zone.owner.goodDays = zone.owner.goodDays.union(changes.write).subtracting(changes.remove)
        ledger.record(changes)
        return changes
    }
}

@Suite struct DuoTravelTests {
    private static let none = DuoPublishing.Changes()

    /// 1 500 ml à 20 h à Paris, un jour sur deux : déjà le lendemain à Tokyo.
    private let evenings = stride(from: 2, through: 20, by: 2).map { at(12, $0, 20) }
    private let evenDays = Set(stride(from: 2, through: 20, by: 2).map { String(format: "2026-12-%02d", $0) })
    private var zone: DuoSnapshot { DuoSnapshot(role: .owner, guestIn: true, linkedAt: at(12, 1)) }

    @Test func aFlightDoesNotRewriteThePast() {
        var zone = zone
        var phone = Device()
        phone.open(evenings, &zone, now: at(12, 21), paris)
        #expect(zone.owner.goodDays == evenDays)
        #expect(phone.open(evenings, &zone, now: at(12, 22), tokyo) == Self.none)
        // Le 23 à 9 h à Tokyo : la vie reprend, dans le nouveau fuseau.
        #expect(phone.open(evenings + [at(12, 23, 1)], &zone, now: at(12, 23, 2), tokyo).write == ["2026-12-23"])
        #expect(zone.owner.goodDays == evenDays.union(["2026-12-23"]))
    }

    /// Le second appareil n'a rien publié lui-même : il ne double pas le chiffre.
    @Test func aSecondDeviceDoesNotDoubleTheFigure() {
        var zone = zone
        var phone = Device()
        var mac = Device()
        phone.open(evenings, &zone, now: at(12, 21), paris)
        mac.open(evenings, &zone, now: at(12, 21), paris)
        #expect(mac.open(evenings, &zone, now: at(12, 22), tokyo) == Self.none)
        #expect(phone.open(evenings, &zone, now: at(12, 22), tokyo) == Self.none)
        #expect(zone.owner.goodDays == evenDays)
    }

    /// Réinstallé ou tout neuf, ouvert pour la première fois à Tokyo.
    @Test func aNewDeviceAbroadDoesNotDoubleTheFigure() {
        var zone = zone
        var phone = Device()
        phone.open(evenings, &zone, now: at(12, 21), paris)
        var new = Device()
        #expect(new.open(evenings, &zone, now: at(12, 22), tokyo) == Self.none)
        #expect(new.open(evenings + [at(12, 23, 1)], &zone, now: at(12, 23, 2), tokyo).write == ["2026-12-23"])
    }

    /// Ouvert deux jours après le lien : rien n'est publié, tout part.
    @Test func aFirstOpeningPublishesSinceTheLink() {
        var zone = zone
        var phone = Device()
        #expect(phone.open(evenings, &zone, now: at(12, 5), paris).write == ["2026-12-02", "2026-12-04"])
    }

    /// À Tokyo, chaque matin à 7 h du 22 au 24 : la veille à 23 h à Paris.
    @Test func aRoundTripKeepsBothHalves() {
        let mornings = (21...23).map { at(12, $0, 23) }
        let abroad: Set<String> = ["2026-12-22", "2026-12-23", "2026-12-24"]
        var zone = zone
        var phone = Device()
        phone.open(evenings, &zone, now: at(12, 21), paris)
        for day in 22...24 { phone.open(evenings + mornings, &zone, now: at(12, day, 0), tokyo) }
        #expect(zone.owner.goodDays == evenDays.union(abroad))
        #expect(phone.open(evenings + mornings, &zone, now: at(12, 25), paris) == Self.none)
        #expect(phone.open(evenings + mornings + [at(12, 26, 9)], &zone, now: at(12, 26, 10), paris).write == ["2026-12-26"])
        #expect(zone.owner.goodDays == evenDays.union(abroad).union(["2026-12-26"]))
    }

    /// Un verre à 1 h le 25 à Paris, puis New York, où il est encore 20 h
    /// le 24. Rien n'est retiré : le 25, déjà publié, ne se verra que demain.
    @Test func aFlightWestMayBringTodayBack() {
        let drinks = [at(12, 23, 1), at(12, 25, 1)]
        var zone = zone
        var phone = Device()
        phone.open(drinks, &zone, now: at(12, 25, 1), paris)
        #expect(zone.owner.goodDays == ["2026-12-23", "2026-12-25"])
        #expect(phone.open(drinks, &zone, now: at(12, 25, 2), newYork)
                == DuoPublishing.Changes(write: ["2026-12-24"], remove: []))
        #expect(phone.open(drinks, &zone, now: at(12, 25, 19), newYork) == Self.none)
        #expect(zone.owner.goodDays == ["2026-12-23", "2026-12-24", "2026-12-25"])
    }

    /// Le 24 bu et publié à Tokyo ; à Los Angeles, c'est de nouveau le 24 au
    /// matin, et ce verre tombe la veille. La journée finie reste.
    @Test func aFinishedDayLivedTwiceStays() {
        let losAngeles = calendar("America/Los_Angeles")
        var zone = zone
        var phone = Device()
        phone.open([at(12, 24, 0)], &zone, now: at(12, 24, 1), tokyo)
        #expect(zone.owner.goodDays == ["2026-12-24"])
        #expect(phone.open([at(12, 24, 0)], &zone, now: at(12, 24, 16), losAngeles) == Self.none)
        #expect(phone.open([at(12, 24, 0)], &zone, now: at(12, 25, 16), losAngeles) == Self.none)
    }

    /// Après le vol, ce qui est publié sur place se corrige de nouveau.
    @Test func daysPublishedAfterTheFlightAreCorrected() {
        var zone = zone
        var phone = Device()
        phone.open(evenings, &zone, now: at(12, 21), paris)
        phone.open(evenings + [at(12, 23, 1)], &zone, now: at(12, 23, 2), tokyo)
        #expect(phone.open(evenings, &zone, now: at(12, 23, 3), tokyo) == DuoPublishing.Changes(write: [], remove: ["2026-12-23"]))
        #expect(zone.owner.goodDays == evenDays)
    }

    /// Bruxelles a l'heure de Paris : trois jours notés sans ouvrir l'app
    /// partent, et une journée de Paris se corrige encore.
    @Test func aZoneWithTheSameTimeIsNotAJourney() {
        let brussels = calendar("Europe/Brussels")
        let away = (21...23).map { at(12, $0) }
        var zone = zone
        var phone = Device()
        phone.open(evenings, &zone, now: at(12, 20, 21), paris)
        #expect(phone.open(evenings.dropLast() + away, &zone, now: at(12, 24), brussels)
                == DuoPublishing.Changes(write: ["2026-12-21", "2026-12-22", "2026-12-23"], remove: ["2026-12-20"]))
        #expect(phone.ledger.timeZone == "Europe/Brussels")
    }

    /// Alger a l'heure de Paris l'hiver seulement. Le 10 novembre, les jours
    /// d'avant le 25 octobre se découpent encore autrement ; en décembre, non.
    @Test(arguments: [(at(11, 10), true), (at(12, 20), false)])
    func aZoneIsComparedOverTheKeptDays(_ now: Date, _ isJourney: Bool) {
        var zone = zone
        zone.linkedAt = at(10, 1)
        var phone = Device()
        phone.open([], &zone, now: now, paris)
        phone.open([], &zone, now: now, calendar("Africa/Algiers"))
        #expect((phone.ledger.frozenBefore != nil) == isJourney)
    }

    /// Aller-retour dans la même journée : aujourd'hui recule, et reste à nous.
    @Test func aSameDayReturnLeavesTodayOpen() {
        var zone = zone
        var phone = Device()
        phone.open(evenings, &zone, now: at(12, 24, 10), paris)
        phone.open(evenings, &zone, now: at(12, 24, 17), tokyo)
        #expect(phone.open(evenings + [at(12, 24, 20)], &zone, now: at(12, 24, 21), paris).write == ["2026-12-24"])
    }

    /// Le passage à l'heure d'hiver (25 octobre) n'est pas un voyage : une
    /// journée d'avant se corrige toujours.
    @Test func daylightSavingFreezesNothing() {
        var zone = zone
        zone.linkedAt = at(10, 1)
        var phone = Device()
        phone.open([at(10, 20), at(10, 22)], &zone, now: at(10, 24), paris)
        #expect(phone.open([at(10, 20), at(10, 21)], &zone, now: at(10, 26), paris)
                == DuoPublishing.Changes(write: ["2026-10-21"], remove: ["2026-10-22"]))
        #expect(phone.ledger.frozenBefore == nil)
    }

    /// L'élagage à 35 jours continue après un voyage.
    @Test func frozenDaysAreStillPruned() {
        var zone = zone
        zone.linkedAt = at(11, 1)
        var phone = Device()
        phone.open([at(11, 18), at(11, 19)], &zone, now: at(12, 20), paris)
        #expect(phone.open([at(11, 18), at(11, 19)], &zone, now: at(12, 24), tokyo)
                == DuoPublishing.Changes(write: [], remove: ["2026-11-18"]))
    }

    /// Voyage noté avec une horloge en avance d'un an, puis remise à l'heure :
    /// la publication reprend, et le jour impossible s'en va.
    @Test func aClockSetAheadDoesNotFreezeForAYear() {
        var zone = zone
        var phone = Device()
        phone.open([], &zone, now: at(12, 20), paris)
        let nextYear = at(12, 21).addingTimeInterval(365 * 86_400)
        phone.open([nextYear], &zone, now: nextYear, tokyo)
        #expect(phone.open([at(12, 22)], &zone, now: at(12, 22, 13), tokyo)
                == DuoPublishing.Changes(write: ["2026-12-22"], remove: ["2027-12-21"]))
    }

    /// Un envoi raté : le voyage est retenu, pas les jours.
    @Test func aFailedSendingStillRemembersTheFlight() {
        var ledger = ledger([], paris)
        let good: Set<String> = ["2026-12-20", "2026-12-24"]
        let link = live(zone, paris)
        let first = DuoPublishing.changes(goodDays: good, link: link, ledger: &ledger, now: at(12, 24), calendar: tokyo)
        #expect(first.write == ["2026-12-24"])
        #expect(ledger.days.isEmpty)
        #expect(ledger.frozenBefore == "2026-12-24")
        #expect(DuoPublishing.changes(goodDays: good, link: link, ledger: &ledger, now: at(12, 25), calendar: tokyo) == first)
    }
}

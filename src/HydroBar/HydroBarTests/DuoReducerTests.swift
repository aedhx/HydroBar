//
//  DuoReducerTests.swift
//  HydroBarTests
//
//  « À deux » : les fiches de la zone deviennent un état. Les fuseaux, les
//  départs, les invitations croisées et ce qu'une fiche hostile ne peut pas faire.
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
private func at(_ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0) -> Date {
    paris.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
}

private func snapshot(_ role: DuoRole = .owner, mine: Set<String> = [], theirs: Set<String> = [],
                      linkedAt: Date? = at(11, 1)) -> DuoSnapshot {
    let me = DuoSnapshot.Person(goodDays: mine, name: "Ana")
    let them = DuoSnapshot.Person(goodDays: theirs, name: "Léo")
    return DuoSnapshot(role: role, owner: role == .owner ? me : them, guest: role == .owner ? them : me,
                       guestIn: true, linkedAt: linkedAt)
}

private func live(_ snapshot: DuoSnapshot, _ calendar: Calendar = paris) -> DuoLink {
    .live(snapshot, since: snapshot.linkedAt.map { DuoLink.Start(linkedAt: $0, dayKey: DayKey.string(for: $0, calendar: calendar)) })
}

private func link(after snapshot: DuoSnapshot?, known: DuoLink, _ calendar: Calendar = paris) -> DuoLink {
    DuoReducer.link(after: .success(snapshot), known: known, calendar: calendar)
}

private func together(_ snapshot: DuoSnapshot, _ now: Date, _ calendar: Calendar = paris) -> DuoTogether? {
    together(live(snapshot, calendar), now, calendar)
}

private func together(_ link: DuoLink, _ now: Date, _ calendar: Calendar = paris) -> DuoTogether? {
    guard case .together(let result) = DuoReducer.state(of: link, now: now, calendar: calendar) else { return nil }
    return result
}

private func keys(_ month: String, _ days: ClosedRange<Int>) -> Set<String> {
    Set(days.map { "2026-\(month)-" + String(format: "%02d", $0) })
}

// MARK: - Le chiffre et les sept jours

@Suite struct DuoReducerTests {
    @Test func onlyDaysGoodForBothCountTodayIncluded() throws {
        let duo = try #require(together(snapshot(mine: keys("12", 10...24), theirs: keys("12", 20...24)), at(12, 24)))
        #expect(duo.goodDaysThisMonth == 5)
        #expect(duo.myName == "Ana")
        #expect(duo.theirName == "Léo")
    }

    @Test(arguments: DuoRole.allCases)
    func eachRoleSeesItsOwnRowFirst(_ role: DuoRole) throws {
        let duo = try #require(together(snapshot(role, mine: ["2026-12-23"], theirs: ["2026-12-24"]), at(12, 24)))
        #expect(duo.recentDays.map(\.dayKey) == keys("12", 18...24).sorted())
        #expect(duo.recentDays.map(\.mine) == [false, false, false, false, false, true, false])
        #expect(duo.recentDays.map(\.theirs) == [false, false, false, false, false, false, true])
        #expect(duo.goodDaysThisMonth == 0)
    }

    @Test func aMissedDayTakesNothingAway() throws {
        let days = keys("12", 1...10).union(keys("12", 15...20))
        #expect(try #require(together(snapshot(mine: days, theirs: days), at(12, 24))).goodDaysThisMonth == 16)
    }

    @Test func aDayTakenBackLowersTheFigure() throws {
        let days = keys("12", 1...10)
        let corrected = snapshot(mine: days, theirs: days.subtracting(["2026-12-04"]))
        #expect(try #require(together(corrected, at(12, 24))).goodDaysThisMonth == 9)
    }

    @Test func nothingCountsBeforeTheLink() throws {
        let days = keys("12", 1...24)
        let duo = try #require(together(snapshot(mine: days, theirs: days, linkedAt: at(12, 22, 18)), at(12, 24)))
        #expect(duo.goodDaysThisMonth == 3)
        #expect(duo.recentDays.map(\.mine) == [false, false, false, false, true, true, true])
        #expect(duo.recentDays.map(\.theirs) == duo.recentDays.map(\.mine))
    }

    /// Date du lien absente, ou dans le futur (horloge en retard) : zéro.
    @Test(arguments: [nil, at(12, 26)])
    func anUnknownOrFutureLinkCountsNothing(_ linkedAt: Date?) throws {
        let days = keys("12", 1...24)
        let duo = try #require(together(snapshot(mine: days, theirs: days, linkedAt: linkedAt), at(12, 24)))
        #expect(duo.goodDaysThisMonth == 0)
        #expect(duo.recentDays.count == 7)
        #expect(!duo.recentDays.contains { $0.mine || $0.theirs })
    }

    /// Un mois de 31 jours, tous bons, compte 31 ; le chiffre repart le 1er,
    /// les sept jours passent d'un mois à l'autre.
    @Test func theFigureRestartsWithTheMonth() throws {
        let days = keys("12", 1...31).union(keys("11", 1...30))
        #expect(try #require(together(snapshot(mine: days, theirs: days), at(12, 31, 23, 59))).goodDaysThisMonth == 31)
        let first = try #require(together(snapshot(mine: days, theirs: days), at(12, 1, 0, 1)))
        #expect(first.goodDaysThisMonth == 1)
        #expect(first.recentDays.map(\.dayKey) == keys("11", 25...30).sorted() + ["2026-12-01"])
        #expect(first.recentDays.allSatisfy { $0.mine && $0.theirs })
    }

    /// Le changement d'heure ne saute ni ne double un jour.
    @Test func daylightSavingKeepsEveryDay() throws {
        let duo = try #require(together(snapshot(mine: keys("10", 1...31), theirs: keys("10", 1...31), linkedAt: at(9, 1)),
                                        at(10, 31, 23, 30)))
        #expect(duo.goodDaysThisMonth == 31)
        #expect(duo.recentDays.map(\.dayKey) == keys("10", 25...31).sorted())
    }

    // MARK: - Fuseaux

    /// 24 décembre, 20 h à New York ; 25 décembre, 2 h à Paris.
    @Test func aPartnerAlreadyTomorrowChangesNothingYet() throws {
        let now = at(12, 25, 2)
        let duo = try #require(together(snapshot(mine: keys("12", 23...24), theirs: keys("12", 23...25)), now, newYork))
        #expect(duo.goodDaysThisMonth == 2)
        #expect(duo.recentDays.last == DuoTogether.Day(dayKey: "2026-12-24", mine: true, theirs: true))
    }

    /// Le même instant, vu de Paris : aujourd'hui est encore vide en face.
    @Test func aPartnerStillYesterdayLeavesTodayEmpty() throws {
        let now = at(12, 25, 2)
        let duo = try #require(together(snapshot(mine: keys("12", 23...25), theirs: keys("12", 23...24)), now, paris))
        #expect(duo.goodDaysThisMonth == 2)
        #expect(duo.recentDays.last == DuoTogether.Day(dayKey: "2026-12-25", mine: true, theirs: false))
    }

    /// 30 novembre, 20 h à New York ; 1er décembre, 2 h à Paris. Chacun a son mois.
    @Test func eachSideKeepsItsOwnMonth() throws {
        let now = at(12, 1, 2)
        let american = keys("11", 28...30)
        let french = keys("11", 28...30).union(["2026-12-01"])
        #expect(try #require(together(snapshot(mine: american, theirs: french), now, newYork)).goodDaysThisMonth == 3)
        #expect(try #require(together(snapshot(mine: french, theirs: american), now, paris)).goodDaysThisMonth == 0)
    }

    /// Revenu vers l'ouest : ma propre fiche de demain ne compte pas encore.
    @Test func myOwnDayFromAFurtherZoneWaits() throws {
        let days = keys("12", 24...25)
        #expect(try #require(together(snapshot(mine: days, theirs: days), at(12, 25, 2), newYork)).goodDaysThisMonth == 1)
    }

    @Test(arguments: [Calendar.Identifier.buddhist, .japanese, .persian, .hebrew, .islamicUmmAlQura, .chinese])
    func anotherCalendarReadsTheSameMonth(_ identifier: Calendar.Identifier) throws {
        let days = keys("12", 1...24)
        let duo = try #require(together(snapshot(mine: days, theirs: days, linkedAt: at(12, 3)), at(12, 24),
                                        calendar("Europe/Paris", identifier)))
        #expect(duo.goodDaysThisMonth == 22)
        #expect(duo.recentDays.map(\.dayKey) == keys("12", 18...24).sorted())
    }

    // MARK: - Fiches hostiles

    @Test func impossibleAndFutureDaysNeverCount() throws {
        let junk: Set<String> = ["2026-12-00", "2026-12-32", "2026-12-1x", "2026-12-1", "2026-12-", "", "2026-12-25", "2026-12-31",
                                 "2569-12-24", "2026-12-24\n", "2026-12-２４"]
        let duo = try #require(together(snapshot(mine: junk, theirs: junk), at(12, 24)))
        #expect(duo.goodDaysThisMonth == 0)
        #expect(!duo.recentDays.contains { $0.mine || $0.theirs })
    }

    @Test func aHostileNameIsCleaned() throws {
        var data = snapshot()
        data.guest.name = "  L\u{202E}éo\n" + String(repeating: "!", count: 100)
        let name = try #require(together(data, at(12, 24))?.theirName)
        #expect(name.count == 30)
        #expect(name.hasPrefix("Léo !!"))
        data.guest.name = "\u{200B} "
        #expect(together(data, at(12, 24))?.theirName == nil)
    }

    // MARK: - « Santé ! »

    @Test(arguments: DuoRole.allCases)
    func oneCheersADayEach(_ role: DuoRole) throws {
        var data = snapshot(role)
        let before = try #require(together(data, at(12, 24)))
        #expect(!before.cheersSentToday && !before.cheersReceivedToday)
        if role == .owner { data.owner.cheersAt = at(12, 24, 0, 1) } else { data.guest.cheersAt = at(12, 24, 0, 1) }
        let sent = try #require(together(data, at(12, 24, 23, 59)))
        #expect(sent.cheersSentToday && !sent.cheersReceivedToday)
        // Passé minuit, on peut trinquer de nouveau.
        #expect(try #require(together(data, at(12, 25, 0, 0))).cheersSentToday == false)
    }

    @Test func theirCheersShowsOnMyDay() throws {
        var data = snapshot()
        // 25 décembre, 2 h à Paris : encore le 24 à New York.
        data.guest.cheersAt = at(12, 25, 2)
        #expect(try #require(together(data, at(12, 25, 3), newYork)).cheersReceivedToday)
        #expect(try #require(together(data, at(12, 25, 3), newYork)).cheersSentToday == false)
        #expect(try #require(together(data, at(12, 26, 3), newYork)).cheersReceivedToday == false)
    }

    /// Envoyé le 24 depuis un appareil qui se croit le 25 : le serveur date
    /// du 24. Remis à l'heure, il le voit envoyé ; le vrai 25, rien ne bloque.
    @Test func aClockSetAheadBlocksNothing() throws {
        var data = snapshot()
        data.owner.cheersAt = at(12, 24)
        data.guest.cheersAt = at(12, 24)
        let ahead = try #require(together(data, at(12, 25, 12, 1)))
        #expect(!ahead.cheersSentToday && !ahead.cheersReceivedToday)
        let corrected = try #require(together(data, at(12, 24, 12, 1)))
        #expect(corrected.cheersSentToday && corrected.cheersReceivedToday)
        let nextDay = try #require(together(data, at(12, 25, 9)))
        #expect(!nextDay.cheersSentToday && !nextDay.cheersReceivedToday)
    }

    /// Quelques minutes d'avance sur l'autre appareil : c'est bien aujourd'hui.
    @Test func aSlightlyFastClockIsStillToday() throws {
        var data = snapshot()
        data.owner.cheersAt = at(12, 24, 12, 5)
        #expect(try #require(together(data, at(12, 24, 12, 0))).cheersSentToday)
    }
}

// MARK: - Lien, départ, invitations

private struct Offline: Error {}

@Suite struct DuoLinkTests {
    private static var waiting: DuoSnapshot { DuoSnapshot(role: .owner) }

    private func state(_ link: DuoLink) -> DuoState { DuoReducer.state(of: link, now: at(12, 24), calendar: paris) }

    private func left(_ leaver: DuoRole, seenBy role: DuoRole) -> DuoSnapshot {
        var data = snapshot(role)
        if leaver == .owner { data.owner.left = true } else { data.guest.left = true }
        return data
    }

    @Test func aFirstReadingGivesTheState() {
        #expect(state(link(after: nil, known: .none)) == .none)
        #expect(state(link(after: Self.waiting, known: .none)) == .waiting)
        #expect(link(after: snapshot(), known: live(Self.waiting)) == live(snapshot()))
        #expect(together(snapshot(), at(12, 24)) != nil)
    }

    @Test(arguments: [DuoLink.none, live(DuoSnapshot(role: .owner)), live(snapshot()), .ended])
    func anErrorKeepsWhatWasKnown(_ known: DuoLink) {
        #expect(DuoReducer.link(after: .failure(Offline()), known: known, calendar: newYork) == known)
    }

    /// Hors ligne depuis hier : le dernier état connu se lit au jour d'aujourd'hui.
    @Test func anOldReadingMovesWithTheDays() throws {
        let known = live(snapshot(mine: ["2026-12-31"], theirs: ["2026-12-31"]))
        let nextYear = at(12, 31).addingTimeInterval(86_400)
        let duo = try #require(together(DuoReducer.link(after: .failure(Offline()), known: known, calendar: paris), nextYear))
        #expect(duo.goodDaysThisMonth == 0)
        #expect(duo.recentDays.last?.dayKey == "2027-01-01")
        #expect(duo.recentDays.dropLast().last?.mine == true)
    }

    @Test func aMissingZoneEndsOnlyARealLink() {
        #expect(link(after: nil, known: live(snapshot())) == .ended)
        #expect(link(after: nil, known: .ended) == .ended)
        // Une invitation restée sans réponse et retirée d'un autre appareil :
        // personne n'est parti.
        #expect(link(after: nil, known: live(Self.waiting)) == .none)
        #expect(state(.ended) == .ended)
    }

    @Test(arguments: DuoRole.allCases)
    func theOtherLeavingEndsIt(_ role: DuoRole) {
        #expect(link(after: left(role.other, seenBy: role), known: live(snapshot(role))) == .ended)
        #expect(link(after: left(role.other, seenBy: role), known: .none) == .ended)
    }

    /// Parti depuis mon autre appareil : je le sais, on ne me l'annonce pas.
    @Test(arguments: DuoRole.allCases)
    func myOwnDepartureIsNotAnnounced(_ role: DuoRole) {
        let mine = link(after: left(role, seenBy: role), known: live(snapshot(role)))
        #expect(mine == .none)
        #expect(state(mine) == .none)
    }

    @Test func aNewInvitationReplacesAnEndedLink() {
        #expect(link(after: Self.waiting, known: .ended) == live(Self.waiting))
    }

    /// L'invité est sorti du partage, depuis les réglages d'Apple par exemple :
    /// `left` n'est pas écrit, sa fiche reste. C'est une fin, et elle le reste
    /// à la lecture suivante, tant que la zone n'est pas supprimée.
    @Test func aGuestGoneWithoutAWordEndsIt() {
        var gone = snapshot()
        gone.guestIn = false
        #expect(link(after: gone, known: live(snapshot())) == .ended)
        #expect(link(after: gone, known: .ended) == .ended)
        // Jamais vu à deux : rien à annoncer.
        #expect(link(after: gone, known: live(Self.waiting)) == live(gone))
    }

    /// « Ce n'est pas la bonne personne » sur l'iPhone, qui réinvite : le Mac
    /// connaissait l'ancien lien et lit une zone neuve. Rien n'a pris fin.
    @Test func aFreshInvitationIsNotAnEnd() {
        let old = live(snapshot())
        #expect(link(after: Self.waiting, known: old) == live(Self.waiting))
        // La nouvelle personne a écrit sa fiche ; le partage est lu trop tôt.
        var entering = snapshot(linkedAt: at(12, 20))
        entering.guestIn = false
        #expect(link(after: entering, known: old) == live(entering))
        // Entrée de date inconnue des deux côtés : rien ne dit que c'est la même.
        #expect(link(after: Self.waiting, known: live(snapshot(linkedAt: nil))) == live(Self.waiting))
    }

    /// L'invité lit la zone : il y est, quoi que dise le partage.
    @Test func aGuestReadingTheZoneIsIn() {
        var data = snapshot(.guest)
        data.guestIn = false
        for known in [DuoLink.none, live(snapshot(.guest))] {
            let result = link(after: data, known: known)
            #expect(result == live(data))
            #expect(together(result, at(12, 24)) != nil)
        }
        #expect(DuoReducer.acceptance(isOwnInvitation: false, snapshot: data) == .refusedAlreadyTogether)
    }

    /// Le profil de l'invité manque un instant : le début du lien reste connu,
    /// avec son jour, et la fin se reconnaît encore après.
    @Test(arguments: DuoRole.allCases)
    func aMissingProfileKeepsTheStart(_ role: DuoRole) throws {
        let days: Set<String> = ["2026-12-22", "2026-12-23"]
        let known = live(snapshot(role, mine: days, theirs: days, linkedAt: at(12, 23, 2)))
        let blink = link(after: snapshot(role, mine: days, theirs: days, linkedAt: nil), known: known, newYork)
        #expect(try #require(together(blink, at(12, 24))).goodDaysThisMonth == 1)
        let back = snapshot(role, mine: days, theirs: days, linkedAt: at(12, 23, 2))
        #expect(link(after: back, known: blink, newYork) == known)
        guard role == .owner else { return }
        var gone = back
        gone.guestIn = false
        #expect(link(after: gone, known: blink) == .ended)
    }

    // MARK: - Jour du lien

    /// Lié le 23 décembre à 2 h à Paris, soit le 22 à New York : le jour du
    /// lien reste celui du fuseau où l'appareil l'a appris.
    @Test func theLinkDayDoesNotTravel() throws {
        let data = snapshot(mine: ["2026-12-22", "2026-12-23"], theirs: ["2026-12-22", "2026-12-23"], linkedAt: at(12, 23, 2))
        let inParis = link(after: data, known: live(Self.waiting))
        #expect(inParis == .live(data, since: DuoLink.Start(linkedAt: at(12, 23, 2), dayKey: "2026-12-23")))
        #expect(link(after: data, known: inParis, newYork) == inParis)
        #expect(try #require(together(inParis, at(12, 24), newYork)).goodDaysThisMonth == 1)
        let inNewYork = link(after: data, known: .none, newYork)
        #expect(link(after: data, known: inNewYork, paris) == .live(data, since: DuoLink.Start(linkedAt: at(12, 23, 2), dayKey: "2026-12-22")))
    }

    /// Un autre lien, appris sans avoir vu la fin du premier, a son propre jour.
    @Test func aNewLinkHasItsOwnDay() {
        let second = snapshot(linkedAt: at(12, 20))
        #expect(link(after: second, known: live(snapshot())) == live(second))
    }

    // MARK: - Accepter

    @Test func myOwnInvitationIsRefused() {
        #expect(DuoReducer.acceptance(isOwnInvitation: true, snapshot: Self.waiting) == .refusedOwnInvitation)
        #expect(DuoReducer.acceptance(isOwnInvitation: true, snapshot: nil) == .refusedOwnInvitation)
    }

    @Test(arguments: DuoRole.allCases)
    func alreadyTogetherIsRefused(_ role: DuoRole) {
        #expect(DuoReducer.acceptance(isOwnInvitation: false, snapshot: snapshot(role)) == .refusedAlreadyTogether)
    }

    @Test func aPendingInvitationIsDroppedOnlyIfEmpty() {
        #expect(DuoReducer.acceptance(isOwnInvitation: false, snapshot: nil) == .accept)
        #expect(DuoReducer.acceptance(isOwnInvitation: false, snapshot: Self.waiting) == .acceptAfterDroppingOwn)
        // Quelqu'un vient d'entrer, sans avoir encore rien écrit.
        var entered = Self.waiting
        entered.guestIn = true
        #expect(DuoReducer.acceptance(isOwnInvitation: false, snapshot: entered) == .refusedAlreadyTogether)
    }

    /// Après un départ, la place est libre pour une autre invitation. Seule
    /// notre zone se supprime : celle de l'autre n'est pas à nous.
    @Test func aFinishedLinkDoesNotBlockTheNext() {
        #expect(DuoReducer.acceptance(isOwnInvitation: false, snapshot: left(.guest, seenBy: .owner)) == .acceptAfterDroppingOwn)
        #expect(DuoReducer.acceptance(isOwnInvitation: false, snapshot: left(.guest, seenBy: .guest)) == .accept)
    }
}

// MARK: - Prénom

@Suite struct DuoNameTests {
    @Test func spacesAroundAreTrimmed() {
        #expect(DuoName.cleaned("  Ana \n") == "Ana")
        #expect(DuoName.cleaned("Ana\nMaria") == "Ana Maria")
        #expect(DuoName.cleaned("Jean Marc") == "Jean Marc")
    }

    @Test(arguments: [nil, "", "   ", "\n\t", "\u{200B}", "\u{200D}\u{FE0F}", "\u{202E}\u{2066}", "\u{0301}",
                      "\u{3164}", "\u{115F}", "\u{FFA0}", "\u{2800}", "\u{3164} \u{2800}\u{115F}"])
    func nothingToSeeIsRefused(_ raw: String?) {
        #expect(DuoName.cleaned(raw) == nil)
    }

    @Test func thirtyVisibleCharactersAtMost() {
        #expect(DuoName.cleaned(String(repeating: "é", count: 31)) == String(repeating: "é", count: 30))
        #expect(DuoName.cleaned(String(repeating: "a", count: 29) + " b") == String(repeating: "a", count: 29))
    }

    /// Un émoji compte pour un, et n'est jamais coupé en deux.
    @Test(arguments: ["👨‍👩‍👧‍👦", "👩🏽‍❤️‍💋‍👨🏿", "🇫🇷", "🏴󠁧󠁢󠁥󠁮󠁧󠁿", "❤️"])
    func anEmojiCountsForOne(_ emoji: String) {
        #expect(DuoName.cleaned(emoji) == emoji)
        #expect(DuoName.cleaned(String(repeating: emoji, count: 40)) == String(repeating: emoji, count: 30))
    }

    /// Les marques qui retournent le texte autour sont ôtées ; celles que
    /// le persan écrit restent.
    @Test func directionMarksGoJoinersStay() {
        #expect(DuoName.cleaned("L\u{202E}é\u{2067}o\u{7}") == "Léo")
        #expect(DuoName.cleaned("نازنین\u{200C}زهرا") == "نازنین\u{200C}زهرا")
    }

    /// Un seul caractère peut porter des milliers d'accents.
    @Test func piledUpAccentsAreCut() throws {
        let name = try #require(DuoName.cleaned("a" + String(repeating: "\u{0301}", count: 10_000)))
        #expect(name.unicodeScalars.count <= 500)
    }
}

//
//  LandscapeTests.swift
//  HydroBarTests
//
//  Les règles du paysage (spec 2026-12-23-paysage-feutrine-design.md § 2, 3 et
//  8) : quel lieu chaque mois, quelle journée coud quelle pièce, et un ordre
//  qui ne bouge plus.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct LandscapeTests {
    private static func calendar(_ zone: String = "Europe/Paris") -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        return calendar
    }

    private let paris = Self.calendar()

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0, _ calendar: Calendar? = nil) -> Date {
        (calendar ?? paris).date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    /// Des journées à la moitié de l'objectif, sauf mention contraire.
    private func days(_ year: Int, _ month: Int, _ days: some Sequence<Int>, amount: Double = 1000, goal: Double = 2000) -> [HistoryEntry] {
        days.map { HistoryEntry(date: date(year, month, $0, 0), amountMl: amount, targetMl: goal) }
    }

    private func today(_ date: Date, _ amount: Double = 0, goal: Double = 2000) -> HydrationStats.Today {
        .init(date: date, amountMl: amount, targetMl: goal)
    }

    /// Décembre 2026 : la montagne, le soir.
    private func december(_ history: [HistoryEntry], _ today: HydrationStats.Today) throws -> LandscapeState {
        try #require(Landscape.state(month: date(2026, 12, 10), history: history, today: today, calendar: paris))
    }

    // MARK: - Lieu et lumière du mois

    @Test func twelveMonthsShowTwelveScenesAndNeverTheSamePlaceTwiceInARow() {
        let scenes = (1...12).map { Landscape.scene(for: date(2027, $0, 15), calendar: paris) }
        #expect(Set(scenes).count == 12)
        for (month, scene) in scenes.enumerated() {
            // Après décembre, janvier.
            let next = scenes[(month + 1) % 12]
            #expect(scene.place != next.place, "mois \(month + 1)")
            #expect(scene.light != next.light, "mois \(month + 1)")
        }
    }

    /// Publié, ce tableau ne change plus.
    @Test func theYearIsFrozen() {
        let year = (1...12).map { month -> String in
            let scene = Landscape.scene(for: date(2027, month, 1, 0), calendar: paris)
            return "\(scene.place.rawValue) \(scene.light.rawValue)"
        }
        #expect(year == ["garden morning", "river day", "sea evening", "mountain morning", "garden day", "river evening",
                         "sea morning", "mountain day", "garden evening", "river morning", "sea day", "mountain evening"])
    }

    /// Un calendrier bouddhiste ou hébraïque ne déplace pas les mois.
    @Test func theSceneFollowsTheGregorianMonth() {
        for identifier in [Calendar.Identifier.buddhist, .hebrew, .islamicUmmAlQura] {
            var other = Calendar(identifier: identifier)
            other.timeZone = paris.timeZone
            for month in 1...12 {
                #expect(Landscape.scene(for: date(2027, month, 28), calendar: other) == Landscape.scene(for: date(2027, month, 28), calendar: paris))
            }
        }
    }

    // MARK: - Ordre des pièces

    /// La liste écrite en entier : la changer changerait les mois passés.
    @Test func theOrderOfTheMountainIsFrozen() throws {
        #expect(LandscapePlace.mountain.pieceIDs == [
            "summit", "lake", "forest", "hut", "tent", "path", "cloud", "tallFir", "ridge", "campfire",
            "stream", "bridge", "waterfall", "larch", "glacier", "balloon", "rowboat", "ibex", "boulder", "signpost",
            "eagle", "cow", "gentian", "backpack", "cableCar", "fence", "marmot", "edelweiss", "lantern", "butterfly", "flag"
        ])
    }

    @Test(arguments: LandscapePlace.allCases)
    func aDrawnPlaceHasThirtyOneDifferentPieces(place: LandscapePlace) {
        guard let pieces = place.pieceIDs else { return }
        #expect(pieces.count == 31)
        #expect(Set(pieces).count == 31)
    }

    /// Janvier est au jardin, pas encore dessiné : rien, pas une scène vide.
    @Test func aPlaceNotDrawnYetShowsNothing() {
        let state = Landscape.state(month: date(2027, 1, 5), history: days(2027, 1, 1...4), today: today(date(2027, 1, 5)), calendar: paris)
        #expect(state == nil)
    }

    // MARK: - Une journée régulière, une pièce

    @Test func eachRegularDaySewsTheNextPiece() throws {
        // Trois journées, dont une sous la moitié, et un trou.
        let history = days(2026, 12, [1, 5, 9]) + days(2026, 12, [3], amount: 999)
        let state = try december(history, today(date(2026, 12, 10)))
        #expect(state.scene == Landscape(place: .mountain, light: .evening))
        #expect(state.sewn == ["summit", "lake", "forest"])
        #expect(state.today == nil)
        #expect(state.next == "hut")
    }

    @Test func todaySewsItsPieceAtHalfTheGoalThenShowsTomorrow() throws {
        let history = days(2026, 12, 1...3)
        let before = try december(history, today(date(2026, 12, 10), 999))
        #expect(before.today == nil)
        #expect(before.next == "hut")
        let after = try december(history, today(date(2026, 12, 10), 1000))
        #expect(after.sewn.last == "hut")
        #expect(after.today == "hut")
        #expect(after.next == "tent")
    }

    /// L'entrée d'historique du jour peut être en retard : elle ne compte pas.
    @Test func todayIsNotCountedTwiceNorFromItsHistoryEntry() throws {
        let history = days(2026, 12, [1, 10])
        #expect(try december(history, today(date(2026, 12, 10), 1500)).sewn.count == 2)
        #expect(try december(history, today(date(2026, 12, 10), 0)).sewn.count == 1)
    }

    /// Une horloge avancée puis remise à l'heure laisse des journées à venir.
    @Test func daysAfterTodayAreIgnored() throws {
        #expect(try december(days(2026, 12, [1, 20]), today(date(2026, 12, 10))).sewn.count == 1)
    }

    @Test func otherMonthsDoNotCount() throws {
        let history = days(2026, 11, 20...30) + days(2025, 12, 1...20) + days(2026, 12, [1])
        #expect(try december(history, today(date(2026, 12, 10))).sewn == ["summit"])
    }

    /// Une prise ajoutée après coup coud sa pièce, une prise supprimée la retire.
    @Test func aLateDrinkSewsAndADeletedOneUnpicks() throws {
        let start = try december(days(2026, 12, [1, 2]), today(date(2026, 12, 10)))
        let added = try december(days(2026, 12, [1, 2, 4]), today(date(2026, 12, 10)))
        let removed = try december(days(2026, 12, [1]) + days(2026, 12, [2], amount: 300), today(date(2026, 12, 10)))
        #expect(added.sewn == start.sewn + ["forest"])
        #expect(removed.sewn == ["summit"])
    }

    /// Chaque jour garde l'objectif qu'il avait.
    @Test func theGoalOfEachDayDecides() throws {
        let history = days(2026, 12, 1...4, amount: 1000, goal: 2000) + days(2026, 12, 5...8, amount: 1000, goal: 3000)
        #expect(try december(history, today(date(2026, 12, 10), 1400, goal: 3000)).sewn.count == 4)
        #expect(try december(history, today(date(2026, 12, 10), 1500, goal: 3000)).sewn.count == 5)
    }

    // MARK: - Longueur du mois, fin du mois

    /// Avril 2027 a 30 jours, août et décembre 31 : jamais plus d'une pièce par jour.
    @Test(arguments: [(2027, 4, 30), (2027, 8, 31), (2026, 12, 31)])
    func aFullMonthSewsAsManyPiecesAsDays(year: Int, month: Int, count: Int) throws {
        let after = date(year, month, count).addingTimeInterval(5 * 86_400)
        let state = try #require(Landscape.state(month: date(year, month, 1), history: days(year, month, 1...count),
                                                 today: today(after, 2000), calendar: paris))
        #expect(state.sewn.count == count)
        // Un mois passé n'a ni pièce du jour ni pièce à venir.
        #expect(state.today == nil)
        #expect(state.next == nil)
    }

    @Test func theLastDayOfTheMonthPromisesNothingForTomorrow() throws {
        let history = days(2026, 12, 1...10)
        let morning = try december(history, today(date(2026, 12, 31)))
        #expect(morning.next == "stream")
        let evening = try december(history, today(date(2026, 12, 31), 1000))
        #expect(evening.today == "stream")
        #expect(evening.next == nil)
    }

    @Test func aFullDecemberHasNoPieceLeft() throws {
        let state = try december(days(2026, 12, 1...30), today(date(2026, 12, 31), 2000))
        #expect(state.sewn.count == 31)
        #expect(state.today == "flag")
        #expect(state.next == nil)
    }

    @Test func theAppInstalledMidMonthStartsWithTheFirstPiece() throws {
        #expect(try december([], today(date(2026, 12, 18))).sewn.isEmpty)
        #expect(try december([], today(date(2026, 12, 18), 1200)).sewn == ["summit"])
    }

    // MARK: - Minuit et fuseaux

    @Test func theMonthTurnsAtMidnight() throws {
        let history = days(2026, 11, [30]) + days(2026, 12, [1])
        // 30 novembre, 23 h 59 : le paysage de décembre n'a rien.
        let before = try december(history, today(date(2026, 11, 30, 23, 59), 1500))
        #expect(before.sewn.isEmpty)
        #expect(before.next == nil)
        let after = try december(history, today(date(2026, 12, 1, 0, 0), 1500))
        #expect(after.sewn == ["summit"])
        #expect(after.today == "summit")
    }

    /// Même instant, deux fuseaux : le mois est celui de l'appareil.
    @Test func theTimeZoneOfTheDeviceDecidesTheMonth() throws {
        let tokyo = Self.calendar("Asia/Tokyo")
        // 31 décembre, 18 h à Paris : déjà janvier à Tokyo.
        let instant = date(2026, 12, 31, 18)
        #expect(Landscape.scene(for: instant, calendar: paris).place == .mountain)
        #expect(Landscape.scene(for: instant, calendar: tokyo).place == .garden)
        // Le journal, relu à Tokyo, a ses journées à minuit de Tokyo.
        let history = (1...5).map { HistoryEntry(date: date(2026, 12, $0, 0, 0, tokyo), amountMl: 1000, targetMl: 2000) }
        let state = try #require(Landscape.state(month: date(2026, 12, 10, 12, 0, tokyo), history: history,
                                                 today: today(date(2026, 12, 10, 1, 0, tokyo)), calendar: tokyo))
        #expect(state.sewn.count == 5)
    }

    // MARK: - Lecture d'un dessin

    @Test func aPathIsReadInAbsolutePoints() {
        typealias Point = LandscapeArt.Point
        let path = LandscapeArt.Segment.parse("M10 20l5-3.5c1 2 3 4 5 6ZM1-2l3 4")
        #expect(path == [.move(Point(x: 10, y: 20)), .line(Point(x: 15, y: 16.5)),
                         .curve(Point(x: 16, y: 18.5), Point(x: 18, y: 20.5), Point(x: 20, y: 22.5)), .close,
                         .move(Point(x: 1, y: -2)), .line(Point(x: 4, y: 2))])
    }

    @Test(arguments: ["", "l3 4", "M10", "M1 2l3", "M1 2c1 2 3 4 5", "M1 2a3 4", "M1 2l3 4Zl1 1", "M1 2 3 4"])
    func aDoubtfulPathIsRefused(text: String) {
        #expect(LandscapeArt.Segment.parse(text) == nil)
    }

    @Test func aSceneIsReadFromItsJSON() throws {
        let json = """
        {"place":"mountain","order":["hut"],"colors":{"wood":{"morning":"b9764f","day":null,"evening":"3e2f4c80"}},
         "layers":[{"shapes":[{"k":"sheet","c":"wood","d":"M0 0l4 0"}]},{"drop":{"x":1,"y":2,"width":3,"height":4}},
                   {"piece":"hut","shapes":[{"k":"stitch","c":"wood","w":4,"d":"M0 0l4 0"}]}]}
        """
        let art = try JSONDecoder().decode(LandscapeArt.self, from: Data(json.utf8))
        #expect(art.layers.map(\.piece) == [nil, nil, "hut"])
        #expect(art.layers[1].drop?.rect == CardRect(x: 1, y: 2, width: 3, height: 4))
        #expect(art.layers[2].shapes[0].width == 4)
        #expect(art.colors["wood"]?[.day] == nil)
        #expect(art.colors["wood"]?[.evening] == "3e2f4c80")
        let broken = json.replacingOccurrences(of: "M0 0l4 0", with: "M0 0l4")
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(LandscapeArt.self, from: Data(broken.utf8)) }
    }
}

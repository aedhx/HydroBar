//
//  FeltWavesTests.swift
//  HydroBarTests
//
//  Les vagues et la scène d'une carte de jalon (spec Cartes en feutrine
//  § 1.2 et 1.3) : parts des sept jours, même entrée même dessin, chiffre et
//  sourire jamais masqués.
//

import Foundation
import Testing
@testable import HydroBar

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0) -> Date {
    paris.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

@Suite struct FeltWavesTests {
    @Test func aShareStaysBetweenZeroAndOne() {
        #expect(FeltWaves.share(amountMl: 0, targetMl: 2000) == 0)
        #expect(FeltWaves.share(amountMl: 1000, targetMl: 2000) == 0.5)
        #expect(FeltWaves.share(amountMl: 2000, targetMl: 2000) == 1)
        #expect(FeltWaves.share(amountMl: 5000, targetMl: 2000) == 1)
        #expect(FeltWaves.share(amountMl: -10, targetMl: 2000) == 0)
        // Objectif nul : ni division par zéro, ni jour plein.
        #expect(FeltWaves.share(amountMl: 1000, targetMl: 0) == 0)
    }

    @Test func sharesCoverTheLastSevenDaysOldestFirst() {
        let history = [HistoryEntry(date: date(2026, 12, 15), amountMl: 2000, targetMl: 2000),
                       HistoryEntry(date: date(2026, 12, 16), amountMl: 500, targetMl: 2000),
                       HistoryEntry(date: date(2026, 12, 21), amountMl: 3000, targetMl: 2000),
                       // L'entrée du jour a un temps de retard : `today` fait foi.
                       HistoryEntry(date: date(2026, 12, 22), amountMl: 100, targetMl: 2000)]
        let today = HydrationStats.Today(date: date(2026, 12, 22, 15), amountMl: 1500, targetMl: 2000)
        #expect(FeltWaves.shares(history: history, today: today, calendar: paris) == [0.25, 0, 0, 0, 0, 1, 0.75])
        #expect(FeltWaves.shares(history: [], today: today, calendar: paris) == [0, 0, 0, 0, 0, 0, 0.75])
    }

    /// Le 25 octobre 2026 dure 25 heures à Paris : aucun jour sauté ni doublé.
    @Test func sharesCrossAClockChange() {
        let history = (19...24).map { HistoryEntry(date: date(2026, 10, $0), amountMl: Double($0) * 10, targetMl: 1000) }
        let today = HydrationStats.Today(date: date(2026, 10, 25, 23), amountMl: 250, targetMl: 1000)
        #expect(FeltWaves.shares(history: history, today: today, calendar: paris)
                == [0.19, 0.2, 0.21, 0.22, 0.23, 0.24, 0.25])
    }

    @Test func sevenWavesWhateverTheInput() {
        #expect(FeltWaves.waves(shares: []).count == 7)
        #expect(FeltWaves.waves(shares: [1]).last == FeltWaves.waves(shares: [0, 0, 0, 0, 0, 0, 1]).last)
        #expect(FeltWaves.waves(shares: Array(repeating: 1, count: 9)) == FeltWaves.waves(shares: Array(repeating: 1, count: 7)))
        #expect(FeltWaves.waves(shares: [4]) == FeltWaves.waves(shares: [1]))
    }

    @Test func theWaveFollowsTheShareAndNeverVanishes() {
        let empty = FeltWaves.waves(shares: Array(repeating: 0, count: 7))
        let half = FeltWaves.waves(shares: Array(repeating: 0.5, count: 7))
        let full = FeltWaves.waves(shares: Array(repeating: 1, count: 7))
        for index in 0..<7 {
            #expect(empty[index].amplitude > 0)
            #expect(empty[index].amplitude < 10)
            #expect(empty[index].amplitude < half[index].amplitude)
            #expect(half[index].amplitude < full[index].amplitude)
            // Une part plus grande donne aussi une ligne d'eau plus haute.
            #expect(full[index].baseline < half[index].baseline)
            #expect(half[index].baseline < empty[index].baseline)
        }
    }

    @Test func theSameWeekDrawsTheSameWaves() {
        let shares = [0.72, 1, 0.61, 0.88, 1, 0.55, 0.93]
        let first = FeltWaves.waves(shares: shares)
        let second = FeltWaves.waves(shares: shares)
        #expect(first == second)
        for x in stride(from: 0.0, through: 1080, by: 20) {
            #expect(first.map { $0.y(at: x) } == second.map { $0.y(at: x) })
        }
    }

    /// Valeurs figées : un aléa tiré à chaque lancement passerait le test
    /// précédent, pas celui-ci.
    @Test func theDrawingNeverChangesBetweenLaunches() {
        let waves = FeltWaves.waves(shares: [0.72, 1, 0.61, 0.88, 1, 0.55, 0.93])
        let expected: [(index: Int, x: Double, y: Double)] = [
            (0, 0, 700.7518), (0, 540, 682.6793), (3, 300, 876.4007),
            (3, 900, 854.2593), (6, 120, 1034.9078), (6, 1080, 990.0423),
        ]
        for value in expected {
            #expect(abs(waves[value.index].y(at: value.x) - value.y) < 0.001, "\(value)")
        }
    }

    /// `highestCrest` est bien une borne : aucune vague ne passe au-dessus.
    @Test(arguments: [0.0, 0.3, 0.7, 1.0])
    func noWaveRisesAboveItsHighestCrest(share: Double) {
        for (index, wave) in FeltWaves.waves(shares: Array(repeating: share, count: 7)).enumerated() {
            for x in stride(from: 0.0, through: 1080, by: 5) {
                #expect(wave.y(at: x) >= FeltWaves.highestCrest(index) - 0.001)
            }
        }
    }
}

@Suite struct MilestoneSceneTests {
    /// Contour de la goutte (`src/marketing/assets/drop.png`), en parts de la
    /// largeur et de la hauteur : le bord gauche, ligne par ligne.
    private static let leftEdge: [(y: Double, x: Double)] = [
        (0.0, 0.5), (0.05, 0.36), (0.1, 0.31), (0.15, 0.269), (0.2, 0.231), (0.25, 0.195), (0.3, 0.16), (0.35, 0.127),
        (0.4, 0.096), (0.45, 0.066), (0.5, 0.038), (0.55, 0.018), (0.6, 0.008), (0.65, 0.008), (0.7, 0.015),
    ]

    /// Un point de l'image de la goutte, penchée autour de son centre.
    private func place(_ x: Double, _ y: Double, in frame: CardRect) -> (x: Double, y: Double) {
        let angle = MilestoneScene.mascotTilt * .pi / 180
        let dx = (x - 0.5) * frame.width
        let dy = (y - 0.5) * frame.height
        return (frame.midX + dx * cos(angle) - dy * sin(angle), frame.midY + dx * sin(angle) + dy * cos(angle))
    }

    @Test(arguments: Milestone.allCases)
    func theNumeralIsNeverHidden(milestone: Milestone) {
        let scene = milestone.scene
        #expect(scene.numeral.x >= 0 && scene.numeral.y >= 0)
        #expect(scene.numeral.maxY < FeltWaves.highestCrest(0))
        for edge in Self.leftEdge {
            let point = place(edge.x, edge.y, in: scene.mascot)
            // Un chiffre finit par une rondeur : le cadre suffit, à 12 px près.
            let isBeside = point.x > scene.numeral.maxX - 12 || point.y > scene.numeral.maxY || point.y < scene.numeral.y
            #expect(isBeside, "\(milestone) \(edge.y)")
        }
    }

    @Test(arguments: Milestone.allCases)
    func theStarCoversNeitherTheNumeralNorTheDrop(milestone: Milestone) {
        let scene = milestone.scene
        guard let star = scene.star else { return }
        let frame = CardRect(x: star.x - star.radius, y: star.y - star.radius, width: star.radius * 2, height: star.radius * 2)
        #expect(!frame.intersects(scene.numeral))
        #expect(!frame.intersects(scene.mascot))
    }

    @Test(arguments: Milestone.allCases)
    func theSmileIsNeverHidden(milestone: Milestone) {
        // Le sourire va de 20 à 52 % de la largeur et de 71 à 87 % de la hauteur.
        for x in [0.2, 0.52] {
            let point = place(x, 0.871, in: milestone.scene.mascot)
            #expect(point.y < FeltWaves.highestCrest(FeltWaves.firstInFront), "\(milestone) \(x)")
        }
    }

    @Test func onlyTheFirstRingHasNoStarAndOnlyTheYearIsNight() {
        #expect(Milestone.allCases.filter { $0.scene.star == nil } == [.firstRing])
        #expect(Milestone.allCases.filter(\.scene.isNight) == [.days365])
        #expect(Milestone.allCases.map(\.numeralAsset)
                == ["FeltNumeral1", "FeltNumeral7", "FeltNumeral30", "FeltNumeral100", "FeltNumeral365"])
    }
}

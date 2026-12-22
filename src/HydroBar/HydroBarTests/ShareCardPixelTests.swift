//
//  ShareCardPixelTests.swift
//  HydroBarTests
//
//  Ce que montrent les cartes de partage, pixel par pixel (spec Cartes en
//  feutrine § 1.2 à 1.4) : le ciel, le chiffre et l'eau à leur place, le
//  sourire jamais assombri, et sur le bilan du mois des textes entiers, sous
//  la couture, dans les 9 langues.
//

import AppKit
import SwiftUI
import Testing
@testable import HydroBar

/// Une image relue en sRVB, 8 bits par canal.
struct CardPixels {
    let width: Int
    let height: Int
    private let bytes: [UInt8]

    @MainActor init(_ card: some View, png: String? = nil) throws {
        let image = try #require(FeltCardRenderer.image(card))
        if let png { try CardPNG.write(image, png) }
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = CGContext(data: &bytes, width: image.width, height: image.height, bitsPerComponent: 8,
                                bytesPerRow: image.width * 4, space: space,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        try #require(context).draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        width = image.width
        height = image.height
        self.bytes = bytes
    }

    /// Rouge, vert, bleu, de 0 à 255.
    func color(_ x: Int, _ y: Int) -> SIMD3<Int> {
        let start = (y * width + x) * 4
        return SIMD3(Int(bytes[start]), Int(bytes[start + 1]), Int(bytes[start + 2]))
    }

    /// La couleur moyenne d'une zone : la trame de la feutrine s'y efface.
    func average(_ xs: Range<Int>, _ ys: Range<Int>) -> SIMD3<Int> {
        var sum = SIMD3<Int>()
        for y in ys { for x in xs { sum = sum &+ color(x, y) } }
        return sum / SIMD3(repeating: xs.count * ys.count)
    }

    /// Le plus grand écart d'un canal entre deux couleurs.
    static func gap(_ one: SIMD3<Int>, _ other: SIMD3<Int>) -> Int {
        max(abs(one.x - other.x), abs(one.y - other.y), abs(one.z - other.z))
    }
}

@Suite @MainActor struct ShareCardPixelTests {
    /// La trame assombrit un aplat de 35 niveaux au plus (mesuré : 34).
    private static let weave = 45
    private static let cream = SIMD3(0xFB, 0xF3, 0xE1)
    private static let navy = SIMD3(0x14, 0x3A, 0x8C)
    private static let fullWeek = Array(repeating: 1.0, count: 7)

    private static func sky(_ milestone: Milestone) -> SIMD3<Int> {
        switch milestone {
        case .firstRing: SIMD3(0xF9, 0xB9, 0xA6)
        case .days7: SIMD3(0xF7, 0x9A, 0x63)
        case .days30: SIMD3(0x8F, 0xD3, 0xB6)
        case .days100: SIMD3(0xFF, 0xCF, 0x5C)
        case .days365: SIMD3(0x27, 0x30, 0x6F)
        }
    }

    @Test(arguments: Milestone.allCases)
    func theSkyTheNumeralAndTheSeaAreInPlace(milestone: Milestone) throws {
        let card = try CardPixels(MilestoneCard(milestone: milestone, shares: Self.fullWeek))
        #expect(CardPixels.gap(card.average(10..<50, 10..<50), Self.sky(milestone)) < Self.weave)
        #expect(CardPixels.gap(card.average(500..<560, 1300..<1340), Self.navy) < Self.weave)

        // Un chiffre crème : au moins un cinquième de son cadre.
        let frame = milestone.scene.numeral
        var creamy = 0, total = 0
        for y in stride(from: Int(frame.y), to: Int(frame.maxY), by: 4) {
            for x in stride(from: Int(frame.x), to: Int(frame.maxX), by: 4) {
                total += 1
                if CardPixels.gap(card.average(x..<x + 4, y..<y + 4), Self.cream) < 50 { creamy += 1 }
            }
        }
        #expect(creamy * 5 > total, "\(milestone.rawValue) : \(creamy) sur \(total)")
    }

    @Test(arguments: Milestone.allCases)
    func anEmptyWeekAndAFullWeekDiffer(milestone: Milestone) throws {
        let empty = try CardPixels(MilestoneCard(milestone: milestone, shares: []))
        let full = try CardPixels(MilestoneCard(milestone: milestone, shares: Self.fullWeek))
        var changed = 0, total = 0
        for y in stride(from: 640, to: 1100, by: 5) {
            for x in stride(from: 0, to: full.width, by: 5) {
                total += 1
                if CardPixels.gap(empty.color(x, y), full.color(x, y)) > 20 { changed += 1 }
            }
        }
        #expect(changed * 10 > total, "\(changed) sur \(total)")
    }

    /// La carte 7 d'une semaine pleine est la plus serrée : six pixels entre le
    /// sourire et la vague de devant, dont l'ombre ne doit pas le ternir.
    @Test func theSmileStaysBright() throws {
        let card = try CardPixels(MilestoneCard(milestone: .days7, shares: Self.fullWeek))
        let alone = try CardPixels(FeltMascot(frame: Milestone.days7.scene.mascot))
        var smile = 0, darkest = 0
        for y in 690..<815 {
            for x in 640..<775 where alone.color(x, y)[0] > 170 {
                smile += 1
                darkest = max(darkest, CardPixels.gap(card.color(x, y), alone.color(x, y)))
            }
        }
        #expect(smile > 1000, "sourire introuvable : \(smile) pixels")
        #expect(darkest <= 4, "terni de \(darkest) niveaux")
    }
}

// MARK: - Textes du bilan du mois

/// Les plus longs textes que la carte du mois puisse porter, dans une langue.
private struct LongestRecap {
    let language: String
    private let bundle: Bundle

    init(_ language: String) throws {
        self.language = language
        bundle = try #require(Bundle.main.path(forResource: language, ofType: "lproj").flatMap(Bundle.init(path:)))
    }

    private var locale: Locale { Locale(identifier: language) }
    private func text(_ key: String) -> String { bundle.localizedString(forKey: key, value: key, table: nil) }

    var caption: String { text("a day on average") }
    var goalLine: String { String(format: text("Goal reached %lld of %lld days"), locale: locale, 31, 31) }
    var streakLine: String { String(format: text("Current streak: %lld days."), locale: locale, 1000) }

    /// Les trois boissons intégrées au nom le plus long, et « Autres ».
    var drinksLine: String {
        let names = ["Water", "Sparkling Water", "Tea / Herbal Tea", "Coffee", "Milk", "Juice", "Soda", "Soup / Broth"]
            .map(text).sorted { $0.count > $1.count }.prefix(3)
        return (names + [text("Others")]).map { $0 + " " + 25.formatted(.percent.locale(locale)) }.joined(separator: " · ")
    }

    /// Un mois à près de dix litres par jour, dans chaque unité ; « fl oz » en
    /// plus, si le symbole de l'once s'allonge un jour.
    var averages: [String] {
        AppUnit.allCases.map { $0.format(ml: 9876, locale: locale) } + ["333,9 fl oz"]
    }

    func recap(average: String, month: MonthlyRecap) -> MonthlyRecap {
        // 1er décembre 2026, minuit UTC.
        let december = MonthlyRecap.monthName(Date(timeIntervalSince1970: 1_796_083_200), locale: locale, timeZone: .gmt)
        return MonthlyRecap(monthName: december, drops: month.drops, average: average, averageCaption: caption, goalLine: goalLine,
                            drinksLine: drinksLine, streakLine: streakLine)
    }
}

@Suite @MainActor struct MonthlyRecapTextTests {
    private static let languages = ["en"] + SourceCatalog.languages

    /// La même carte sans ses textes du bas : l'écart entre les deux, ce sont eux.
    private static let blank = ShareCardTests.recap(month: 12, name: " ")
    private static let empty = Result {
        try CardPixels(MonthlyRecapCard(recap: MonthlyRecap(
            monthName: " ", drops: blank.drops, average: " ", averageCaption: " ", goalLine: " ", drinksLine: " ", streakLine: " ")))
    }

    /// La goutte de l'icône disparaît derrière la vague : un texte qui reste
    /// sous la couture ne peut pas passer sur elle. La place des textes ne
    /// dépend pas du nombre de semaines.
    @Test(arguments: languages)
    func everyTextStaysUnderTheSeam(language: String) throws {
        let longest = try LongestRecap(language)
        let empty = try Self.empty.get()
        #expect(Self.blank.drops.mascotFrame != nil)
        for (unit, average) in [("ml", longest.averages[0]), ("oz", longest.averages[3]), ("floz", longest.averages[5])] {
            let card = try CardPixels(MonthlyRecapCard(recap: longest.recap(average: average, month: Self.blank)),
                                      png: "month-text-\(language)-\(unit)")
            // La couture : 24 sous la crête, épaisse de 5.
            let seam = 24 + 2.5
            var gapToSeam = Double.infinity, left = card.width, right = 0
            for x in 0..<card.width {
                // Sous le titre, qui n'est pas sur la carte vide.
                for y in 230..<card.height where CardPixels.gap(card.color(x, y), empty.color(x, y)) > 40 {
                    gapToSeam = min(gapToSeam, Double(y) - MonthlyRecapCard.sea.y(at: Double(x)) - seam)
                    left = min(left, x)
                    right = max(right, x)
                }
            }
            #expect(gapToSeam >= 6, "\(average) : \(gapToSeam) px sous la couture")
            #expect(left >= 66, "\(average)")
            #expect(right <= 1014, "\(average)")
        }
    }

    /// Aucun texte n'est coupé : chacun tient à la plus petite échelle permise.
    @Test(arguments: languages)
    func everyTextFitsAtItsSmallestSize(language: String) throws {
        let longest = try LongestRecap(language)
        let display = try #require(NSFont(name: MacCardFonts.display, size: 100))
        let text = try #require(NSFont(name: MacCardFonts.text, size: 35))
        func width(_ string: String, _ font: NSFont) -> CGFloat {
            NSAttributedString(string: string, attributes: [.font: font]).size().width
        }
        let room = FeltCard.width - 140
        for average in longest.averages {
            #expect(width(average, display) * 0.84 + 16 + width(longest.caption, display) * 0.34 < room, "\(average)")
        }
        #expect(width(longest.goalLine, text) < room)
        for month in 1...12 {
            let name = MonthlyRecap.monthName(try #require(Calendar.current.date(from: DateComponents(year: 2026, month: month, day: 15))),
                                              locale: Locale(identifier: language))
            #expect(width(name, display) * 1.5 < FeltCard.width - 132, "\(name)")
        }
        #expect(width(longest.drinksLine, text) * 0.6 < room, "\(longest.drinksLine)")
        #expect(width(longest.streakLine, text) < room - 24 - width("HydroBar", display) * 0.36, "\(longest.streakLine)")
    }
}

//
//  CardFontTests.swift
//  HydroBarTests
//
//  Les polices des cartes sur Mac : celles du site, comme sur iPhone, et la
//  police du système pour le japonais et le chinois.
//

import AppKit
import SwiftUI
import Testing
@testable import HydroBar

@Suite @MainActor struct CardFontTests {
    /// AppKit rend la police demandée ou rien : le repli de SwiftUI, lui, se tait.
    private func font(_ name: String, _ size: CGFloat) throws -> NSFont {
        try #require(NSFont(name: name, size: size), "\(name) n'est pas enregistrée")
    }

    @Test func thePostScriptNamesResolve() throws {
        let display = try font(MacCardFonts.display, 100)
        #expect(display.fontName == "BricolageGrotesque-96ptExtraBold_ExtraBold")
        #expect(display.familyName?.hasPrefix("Bricolage Grotesque") == true)
        let text = try font(MacCardFonts.text, 35)
        #expect(text.fontName == "InstrumentSans-Regular_SemiBold")
        #expect(text.familyName?.hasPrefix("Instrument Sans") == true)
    }

    /// Le texte rendu a la largeur de la police nommée, pas celle du repli.
    @Test func theCardsAreRenderedWithTheSiteFonts() throws {
        let sample = "Objectif atteint 11 jours sur 31"
        for (used, name) in [(CardFont.display(100), MacCardFonts.display), (CardFont.text(100), MacCardFonts.text)] {
            let expected = NSAttributedString(string: sample, attributes: [.font: try font(name, 100)]).size().width
            let fallback = NSAttributedString(string: sample, attributes: [.font: NSFont.systemFont(ofSize: 100)]).size().width
            let image = try #require(ImageRenderer(content: Text(verbatim: sample).font(used).fixedSize()).cgImage)
            #expect(abs(CGFloat(image.width) - expected) < 4, "\(name)")
            #expect(abs(expected - fallback) > 20, "\(name)")
        }
    }

    /// Chaque caractère japonais ou chinois trouve un dessin : pas de carré vide.
    @Test(arguments: ["12月 1日平均 31日中 11 日目標達成 現在の連続記録：14日。 水 コーヒー その他",
                      "十二月 日均 31 天中有 11 天达成目标 当前连续：14 天。 咖啡 其他"])
    func japaneseAndChineseFallBackToTheSystem(text: String) throws {
        for name in [MacCardFonts.display, MacCardFonts.text] {
            let base = try font(name, 100) as CTFont
            for character in text {
                let string = String(character)
                let units = Array(string.utf16)
                let drawn = CTFontCreateForString(base, string as CFString, CFRange(location: 0, length: units.count))
                var glyphs = [CGGlyph](repeating: 0, count: units.count)
                #expect(CTFontGetGlyphsForCharacters(drawn, units, &glyphs, units.count), "\(character)")
                #expect(CTFontCopyPostScriptName(drawn) as String != "LastResort", "\(character)")
            }
        }
    }

    /// `HydroBarBrand` n'est pas compilé dans l'app Mac : les fichiers y sont en double.
    @Test(.enabled(if: SourceCatalog.isReadable),
          arguments: ["BricolageGrotesque.ttf", "InstrumentSans.ttf", "OFL-Bricolage.txt", "OFL-Instrument.txt"])
    func theMacCopiesAreTheIPhoneFiles(file: String) throws {
        let mac = try Data(contentsOf: SourceCatalog.root.appendingPathComponent("HydroBar/Fonts/\(file)"))
        let phone = try Data(contentsOf: SourceCatalog.root.appendingPathComponent("HydroBarBrand/Fonts/\(file)"))
        #expect(mac == phone)
    }
}

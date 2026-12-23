//
//  LabelFitTests.swift
//  HydroBarTests
//
//  Les libellés de l'iPhone tiennent dans leur place réelle, dans les neuf
//  langues : « Maintenir pour ajouter » sur une ligne, les libellés du
//  formulaire du journal sans mot coupé. Les largeurs sont mesurées avec
//  la police du site ; les constantes sont celles des vues.
//

import AppKit
import Testing
@testable import HydroBar

@Suite @MainActor struct LabelFitTests {
    /// Largeurs d'écran, de l'iPhone SE au plus grand.
    private static let screens: [CGFloat] = [375, 390, 393, 402, 420, 430, 440]
    /// Taille de `headline` à chaque réglage : ordinaires (jusqu'à xLarge), puis
    /// de xxLarge à la première taille d'accessibilité, le plafond de la touche.
    private static let ordinarySizes: [CGFloat] = [14, 15, 16, 17, 19]
    private static let largeSizes: [CGFloat] = [21, 23, 28]

    private func width(_ text: String, _ weight: String, _ size: CGFloat) throws -> CGFloat {
        // Lire le nom enregistre le fichier de la police, toutes graisses comprises.
        _ = MacCardFonts.text
        let font = try #require(NSFont(name: "InstrumentSans-Regular_\(weight)", size: size))
        return NSAttributedString(string: text, attributes: [.font: font]).size().width
    }

    private func value(_ key: String, _ language: String) throws -> String {
        try #require(SourceCatalog.value(SourceCatalog.strings(SourceCatalog.localizable), key: key, language: language))
    }

    @Test(.enabled(if: SourceCatalog.isReadable), arguments: SourceCatalog.languages)
    func theHoldLabelStaysOnOneLine(language: String) throws {
        let label = try value("Hold to Add", language)
        for screen in Self.screens {
            for size in Self.ordinarySizes {
                let room = HoldLabelFit.room(screenWidth: screen, textScale: size / 17)
                let scale = room / (try width(label, "Bold", HoldLabelFit.fontSize * size / 17))
                // À la taille d'origine, la réduction reste légère.
                let minimum = size <= 17 ? 0.79 : HoldLabelFit.minimumScale
                #expect(scale >= minimum, "\(label) [\(language)] \(screen) pt, headline \(size) : \(scale)")
            }
        }
    }

    /// Aux grandes tailles, chaque mot tient entier sans réduction ; deux
    /// lignes suffisent, à la réduction permise près.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: SourceCatalog.languages)
    func theHoldLabelNeverCutsAWord(language: String) throws {
        let words = try value("Hold to Add", language).split(separator: " ").map(String.init)
        for screen in Self.screens {
            for size in Self.largeSizes {
                let room = HoldLabelFit.room(screenWidth: screen, textScale: size / 17)
                let points = HoldLabelFit.fontSize * size / 17
                var lines = 1
                var line = ""
                for word in words {
                    #expect(try width(word, "Bold", points) <= room, "\(word) [\(language)] \(screen) pt, headline \(size)")
                    let longer = line.isEmpty ? word : line + " " + word
                    if try width(longer, "Bold", points * HoldLabelFit.minimumTwoLineScale) <= room {
                        line = longer
                    } else {
                        line = word
                        lines += 1
                    }
                }
                #expect(lines <= 2, "[\(language)] \(screen) pt, headline \(size)")
            }
        }
    }

    /// Les pastilles du 23 décembre 2026, 11:20, mesurées dans le simulateur
    /// (région de la langue, taille d'origine), et les écrans où les libellés
    /// restent à côté ; ailleurs, ils passent au-dessus.
    private struct KnownForm {
        let picker: CGFloat
        let besideOn: Set<CGFloat>
    }

    private static let knownForms: [String: KnownForm] = [
        "en": KnownForm(picker: 229, besideOn: [402, 440]),
        "de": KnownForm(picker: 183.4, besideOn: [375, 402, 440]),
        "es": KnownForm(picker: 190, besideOn: [375, 402, 440]),
        "fr": KnownForm(picker: 200.4, besideOn: [375, 402, 440]),
        "it": KnownForm(picker: 190, besideOn: [375, 402, 440]),
        "ja": KnownForm(picker: 185.4, besideOn: [375, 402, 440]),
        "nl": KnownForm(picker: 195.7, besideOn: [402, 440]),
        "pt": KnownForm(picker: 247, besideOn: [440]),
        "zh-Hans": KnownForm(picker: 232.7, besideOn: [375, 402, 440]),
    ]

    @Test(.enabled(if: SourceCatalog.isReadable), arguments: SourceCatalog.languages)
    func theFormLabelsSitBesideOrAbove(language: String) throws {
        let known = try #require(Self.knownForms[language])
        let ideal = try ["When", "Amount"].map { try width(try value($0, language), "Medium", LogFormFit.fontSize) }.max() ?? 0
        for screen in [375, 402, 440] as [CGFloat] {
            let column = LabeledFieldsLayout.labelColumn(ideal: ideal, controls: known.picker,
                                                         width: LogFormFit.room(screenWidth: screen))
            #expect((column != nil) == known.besideOn.contains(screen), "[\(language)] \(screen) pt")
        }
    }

    /// À la plus grande taille (49 pt pour `subheadline`, 15 à l'origine), un
    /// libellé au-dessus de sa commande et les boutons l'un sous l'autre
    /// tiennent sur une ligne.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: SourceCatalog.languages)
    func theLargestFormTextsFitOnOneLine(language: String) throws {
        let points = LogFormFit.fontSize * 49 / 15
        for screen in Self.screens {
            let room = LogFormFit.room(screenWidth: screen)
            for key in ["When", "Amount"] {
                let label = try width(try value(key, language), "Medium", points)
                #expect(label * LabeledFieldsLayout.minimumLabelScale <= room, "\(key) [\(language)] \(screen)")
            }
            for key in ["Cancel", "Add"] {
                let button = try width(try value(key, language), "Bold", points)
                #expect(button * LogFormFit.minimumButtonScale + 2 * LogFormFit.buttonPadding <= room,
                        "\(key) [\(language)] \(screen)")
            }
        }
    }

    /// La limite des 85 % : entier, réduit, puis au-dessus.
    @Test func theLabelMovesAboveWhenItNoLongerFits() {
        #expect(LabeledFieldsLayout.labelColumn(ideal: 88, controls: 200, width: 348) == 88)
        #expect(LabeledFieldsLayout.labelColumn(ideal: 88, controls: 256, width: 348) == 80)
        #expect(LabeledFieldsLayout.labelColumn(ideal: 88, controls: 256, width: 310) == nil)
    }
}

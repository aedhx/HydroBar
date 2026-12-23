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

    /// Aux grandes tailles, deux lignes au plus, et chaque mot entier.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: SourceCatalog.languages)
    func theHoldLabelNeverCutsAWord(language: String) throws {
        let words = try value("Hold to Add", language).split(separator: " ").map(String.init)
        for screen in Self.screens {
            for size in Self.largeSizes {
                let room = HoldLabelFit.room(screenWidth: screen, textScale: size / 17)
                let points = HoldLabelFit.fontSize * size / 17 * HoldLabelFit.minimumTwoLineScale
                var lines = 1
                var line = ""
                for word in words {
                    #expect(try width(word, "Bold", points) <= room, "\(word) [\(language)] \(screen) pt, headline \(size)")
                    let longer = line.isEmpty ? word : line + " " + word
                    if try width(longer, "Bold", points) <= room { line = longer } else { line = word; lines += 1 }
                }
                #expect(lines <= 2, "[\(language)] \(screen) pt, headline \(size)")
            }
        }
    }

    /// Quelle que soit la largeur des pastilles de date (elle dépend de la
    /// région), un libellé a sa place entière, à la réduction permise près.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: SourceCatalog.languages)
    func theFormLabelsAreNeverCut(language: String) throws {
        let labels = [try value("When", language), try value("Amount", language)]
        let ideal = try labels.map { try width($0, "Medium", 16) }.max() ?? 0
        for screen in Self.screens {
            // Marges de l'écran, de la ligne du journal et du formulaire.
            let form = screen - 2 * 49
            for controls in stride(from: CGFloat(120), through: 300, by: 1) {
                let column = LabeledFieldsLayout.labelColumn(ideal: ideal, controls: controls, width: form)
                if let column {
                    #expect(column >= ideal * LabeledFieldsLayout.minimumLabelScale, "[\(language)] \(controls)")
                    #expect(column + LabeledFieldsLayout.columnSpacing + controls <= form, "[\(language)] \(controls)")
                }
            }
            // Au-dessus de sa commande, il a toute la largeur, même à la plus grande taille.
            let largest = try labels.map { try width($0, "Medium", 16 * 49 / 15) }.max() ?? 0
            #expect(largest * LabeledFieldsLayout.minimumLabelScale <= form, "[\(language)] \(screen)")
            // Les boutons, l'un sous l'autre : 20 pt de marge, réduits à 60 % au plus.
            for key in ["Cancel", "Add"] {
                let button = try width(try value(key, language), "Bold", 16 * 49 / 15)
                #expect(button * 0.6 + 40 <= form, "\(key) [\(language)] \(screen)")
            }
        }
    }

    /// « Quantidade » à côté de « 23 de dez. de 2026 » : réduite tant qu'elle
    /// tient, sinon au-dessus ; une date courte lui laisse sa taille.
    @Test func theLabelMovesAboveWhenItNoLongerFits() {
        #expect(LabeledFieldsLayout.labelColumn(ideal: 88, controls: 200, width: 348) == 88)
        #expect(LabeledFieldsLayout.labelColumn(ideal: 88, controls: 256, width: 348) == 80)
        #expect(LabeledFieldsLayout.labelColumn(ideal: 88, controls: 256, width: 310) == nil)
    }
}

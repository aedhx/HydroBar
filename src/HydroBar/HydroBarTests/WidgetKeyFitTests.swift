//
//  WidgetKeyFitTests.swift
//  HydroBarTests
//
//  Les touches du widget iPhone : aucune n'est tronquée, dans aucune unité,
//  pour toutes les quantités proposées, avec chaque icône de boisson. Le widget
//  n'est pas dans la cible de test : ses mesures et ses libellés viennent du
//  fichier qu'il partage avec l'app (`WidgetKeyFit`).
//

import AppKit
import Testing
@testable import HydroBar

@Suite @MainActor struct WidgetKeyFitTests {
    /// Moyens et petits widgets d'iOS 18, iPhone SE compris.
    private static let mediumWidths: [CGFloat] = [321, 329, 338, 360, 364]
    private static let smallWidths: [CGFloat] = [148, 155, 158, 169, 170]
    private static let locales = ["en_US", "de_DE", "es_ES", "fr_FR", "it_IT", "ja_JP", "nl_NL", "pt_BR", "zh_CN"]

    private func font(_ size: CGFloat) throws -> NSFont {
        // Lire le nom enregistre le fichier de la police.
        let digits: [NSFontDescriptor.FeatureKey: Int] = [.typeIdentifier: kNumberSpacingType,
                                                          .selectorIdentifier: kMonospacedNumbersSelector]
        let descriptor = NSFontDescriptor(name: MacCardFonts.text, size: size).addingAttributes([.featureSettings: [digits]])
        return try #require(NSFont(descriptor: descriptor, size: size))
    }

    /// Largeur de la plus large icône proposée (boissons intégrées et perso).
    private func widestIcon(_ size: CGFloat) -> CGFloat {
        let symbols = DrinkCatalog.builtIns.filter { $0.id != DrinkCatalog.waterID }.map(\.symbol) + DrinkCatalog.customSymbols
        return symbols.compactMap {
            NSImage(systemSymbolName: $0, accessibilityDescription: nil)?
                .withSymbolConfiguration(.init(pointSize: size, weight: .semibold))?.size.width
        }.max() ?? 0
    }

    private func width(_ ml: Double, _ unit: AppUnit, _ step: WidgetKeyFit.Step, _ locale: String) throws -> CGFloat {
        let size = WidgetKeyFit.fontSize * step.scale
        let text = WidgetKeyFit.label(ml: ml, unit: unit, form: step.form, locale: Locale(identifier: locale))
        return NSAttributedString(string: text, attributes: [.font: try font(size)]).size().width
            + WidgetKeyFit.iconSpacing + widestIcon(size)
    }

    /// Le dernier essai au plus tard tient : jamais de « … » ni de réduction
    /// sous 80 %. Cas le plus dur : la plus large icône sur chaque touche.
    @Test(arguments: AppUnit.allCases)
    func noKeyIsCut(unit: AppUnit) throws {
        let amounts = WidgetKeys.amountChoicesMl(unit: unit, appKeys: [])
        for (widths, count, steps) in [(Self.mediumWidths, WidgetKeys.mediumCount, WidgetKeyFit.mediumSteps),
                                       (Self.smallWidths, WidgetKeys.smallCount, WidgetKeyFit.smallSteps)] {
            #expect(steps.allSatisfy { $0.scale >= 0.8 })
            let last = try #require(steps.last)
            let room = WidgetKeyFit.room(widgetWidth: try #require(widths.min()), keys: count, padding: last.padding)
            for locale in Self.locales {
                for ml in amounts {
                    #expect(try width(ml, unit, last, locale) <= room, "\(ml) ml en \(unit.rawValue) [\(locale)], \(count) touches")
                }
            }
        }
    }

    /// Le widget de l'utilisateur (iPhone 15 Pro, litres, café et lait) : à
    /// 14 pt, l'unité reste ; le « + » s'efface pour toute la rangée.
    @Test func theReportedWidgetReadsAtFullSize() throws {
        let room = WidgetKeyFit.room(widgetWidth: 338, keys: 4)
        #expect(room >= 65)
        func fits(_ step: WidgetKeyFit.Step) throws -> Bool {
            let mug = try #require(NSImage(systemSymbolName: "mug.fill", accessibilityDescription: nil)?
                .withSymbolConfiguration(.init(pointSize: WidgetKeyFit.fontSize * step.scale, weight: .semibold))).size.width
            let text = WidgetKeyFit.label(ml: 250, unit: .liter, form: step.form, locale: Locale(identifier: "fr_FR"))
            let label = NSAttributedString(string: text, attributes: [.font: try font(WidgetKeyFit.fontSize * step.scale)]).size().width
            return label + WidgetKeyFit.iconSpacing + mug <= room
        }
        #expect(try !fits(WidgetKeyFit.mediumSteps[0]))
        #expect(try fits(WidgetKeyFit.mediumSteps[1]))
        #expect(WidgetKeyFit.mediumSteps[1] == WidgetKeyFit.Step(form: .plain))
    }

    /// Le « + » part avant toute réduction, et `WidgetKeyRow` écrit six essais.
    @Test(arguments: [WidgetKeyFit.mediumSteps, WidgetKeyFit.smallSteps])
    func theSignGoesBeforeAnyReduction(steps: [WidgetKeyFit.Step]) {
        #expect(steps.count == 6)
        #expect(steps[0] == WidgetKeyFit.Step(form: .signed))
        #expect(steps[1] == WidgetKeyFit.Step(form: .plain))
        #expect(!steps.dropFirst().contains { $0.form == .signed })
    }

    @Test func drinkIconsStandOutOnTheirKey() {
        for backdrop in [WidgetKeyFit.keyBackdrop, WidgetKeyFit.macLightBackdrop, WidgetKeyFit.macDarkBackdrop] {
            for tint in DrinkPalette.tints {
                let legible = WidgetKeyFit.legibleTint(tint.hex, on: backdrop)
                #expect(DrinkTint(hex: legible).contrastRatio(with: DrinkTint(hex: backdrop)) >= 3, "\(String(tint.hex, radix: 16))")
            }
        }
        // Déjà lisible, une teinte ne bouge pas (l'ambre du thé).
        #expect(WidgetKeyFit.legibleTint(0xd9a441) == 0xd9a441)
    }

    /// Le widget compile ce fichier par un lien, pas une copie.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func theWidgetSharesTheFile() throws {
        let link = SourceCatalog.root.appendingPathComponent("HydroBarWidget/WidgetKeyFit.swift").path
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: link) == "../HydroBarCore/WidgetKeyFit.swift")
    }
}

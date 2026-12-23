//
//  WidgetKeyFit.swift
//  HydroBarCore
//
//  Les touches des widgets : leurs mesures, les libellés du plus long au plus
//  court, et la teinte d'une boisson lisible sur leur fond. Les widgets ne
//  compilent pas HydroBarCore : ils prennent ce fichier par un lien symbolique
//  dans `HydroBarWidget`. Il doit donc compiler seul avec `AppGroupStore`.
//

import Foundation

enum WidgetKeyFit {
    // MARK: Mesures (iPhone)

    /// Du bord du widget à la vitre, au plus : le système en laisse parfois moins.
    static let glassMargin: CGFloat = 7
    /// De la vitre à ce qu'elle contient.
    static let glassPadding: CGFloat = 8
    static let keySpacing: CGFloat = 5
    /// Du bord d'une touche à son texte, de chaque côté ; la seconde pour le
    /// dernier essai (« 1 000 » et une tasse, sur l'iPhone SE).
    static let keyPadding: CGFloat = 4
    static let tightKeyPadding: CGFloat = 2.5
    static let iconSpacing: CGFloat = 3
    static let keyHeight: CGFloat = 38
    static let fontSize: CGFloat = 14

    /// Largeur du texte d'une touche, icône comprise.
    static func room(widgetWidth: CGFloat, keys: Int, padding: CGFloat = keyPadding) -> CGFloat {
        let row = widgetWidth - 2 * (glassMargin + glassPadding)
        return (row - keySpacing * CGFloat(keys - 1)) / CGFloat(keys) - 2 * padding
    }

    // MARK: Libellés

    /// « +0,25 L », « 0,25 L », « 0,25 ».
    enum Form: Equatable { case signed, plain, number }

    /// Un essai : le même pour toute la rangée, jamais une touche sur deux.
    struct Step: Equatable {
        let form: Form
        var scale: CGFloat = 1
        var padding = keyPadding
    }

    /// Le « + » s'efface avant toute réduction. Sous 12 pt, l'unité s'efface
    /// plutôt que de réduire encore : un nombre à 14 pt se lit mieux. Toujours
    /// six essais, que `WidgetKeyRow` écrit un par un.
    static let mediumSteps = [
        Step(form: .signed), Step(form: .plain), Step(form: .plain, scale: 13 / 14), Step(form: .plain, scale: 12 / 14),
        Step(form: .number), Step(form: .number, scale: 0.8, padding: tightKeyPadding),
    ]
    /// Petit widget : jamais sous 13 pt avec l'unité, que l'anneau rappelle.
    static let smallSteps = [
        Step(form: .signed), Step(form: .plain), Step(form: .plain, scale: 13 / 14),
        Step(form: .number), Step(form: .number, scale: 13 / 14), Step(form: .number, scale: 0.8, padding: tightKeyPadding),
    ]

    static func label(ml: Double, unit: AppUnit, form: Form, locale: Locale = .current) -> String {
        switch form {
        case .signed: "+" + unit.format(ml: ml, locale: locale)
        case .plain: unit.format(ml: ml, locale: locale)
        case .number: unit.formattedNumber(ml: ml, locale: locale)
        }
    }

    // MARK: Teinte des icônes

    /// Le fond le plus clair d'une touche de l'iPhone, mesuré sur les images de
    /// toutes les tailles (bleu à 25 %, vitre sombre, fond d'écran Origine).
    static let keyBackdrop: UInt32 = 0x24548d
    /// Fonds des touches du Mac, thème clair et thème sombre.
    static let macLightBackdrop: UInt32 = 0xdedede
    static let macDarkBackdrop: UInt32 = 0x3c3c3c
    /// Contraste d'un objet graphique (WCAG).
    static let minimumContrast = 3.0

    /// La teinte, éclaircie sur un fond sombre ou assombrie sur un fond clair,
    /// par pas de 5 %, jusqu'au contraste voulu.
    static func legibleTint(_ hex: UInt32, on backdrop: UInt32 = keyBackdrop) -> UInt32 {
        let target: Double = luminance(backdrop) < 0.18 ? 255 : 0
        var tint = hex
        var share = 0.0
        while contrast(tint, backdrop) < minimumContrast, share < 1 {
            share += 0.05
            tint = [16, 8, 0].reduce(UInt32(0)) { result, shift in
                let channel = Double((hex >> UInt32(shift)) & 0xff)
                return result | UInt32((channel + (target - channel) * min(share, 1)).rounded()) << UInt32(shift)
            }
        }
        return tint
    }

    static func contrast(_ one: UInt32, _ other: UInt32) -> Double {
        let (first, second) = (luminance(one), luminance(other))
        return (max(first, second) + 0.05) / (min(first, second) + 0.05)
    }

    private static func luminance(_ hex: UInt32) -> Double {
        func linear(_ shift: UInt32) -> Double {
            let channel = Double((hex >> shift) & 0xff) / 255
            return channel <= 0.039_28 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(16) + 0.7152 * linear(8) + 0.0722 * linear(0)
    }
}

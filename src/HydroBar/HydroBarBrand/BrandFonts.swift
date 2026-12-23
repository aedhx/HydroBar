//
//  BrandFonts.swift
//  HydroBarBrand
//
//  Les polices du site : Bricolage Grotesque pour les titres et les
//  chiffres, Instrument Sans pour le texte. Ce sont des polices variables
//  (OFL) embarquées dans l'app et le widget iPhone, enregistrées au lancement
//  par CoreText : aucun Info.plist à toucher, et le widget les enregistre
//  lui-même.
//

import SwiftUI
import CoreText

enum BrandWeight { case regular, medium, semibold, bold, heavy }

enum BrandFonts {
    private static var registered = false

    /// À appeler une fois au lancement de l'app et du widget.
    static func register() {
        guard !registered else { return }
        registered = true
        for name in ["BricolageGrotesque", "InstrumentSans"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    static func display(_ size: CGFloat, weight: BrandWeight = .heavy, relativeTo style: Font.TextStyle) -> Font {
        Font.custom(displayName(weight), size: size, relativeTo: style)
    }

    static func text(_ size: CGFloat, weight: BrandWeight = .regular, relativeTo style: Font.TextStyle) -> Font {
        Font.custom(textName(weight), size: size, relativeTo: style)
    }

    /// Taille déjà réglée par l'appelant, qui a lu le texte dynamique (montre).
    static func display(fixed size: CGFloat, weight: BrandWeight = .heavy) -> Font {
        Font.custom(displayName(weight), fixedSize: size)
    }

    static func text(fixed size: CGFloat, weight: BrandWeight = .regular) -> Font {
        Font.custom(textName(weight), fixedSize: size)
    }

    // Noms PostScript des instances nommées, lus avec
    // CTFontManagerCreateFontDescriptorsFromURL sur les TTF embarqués.
    // Bricolage : le site utilise 760 pour les titres, l'instance la plus
    // proche est ExtraBold (800) ; 700 correspond à Bold.
    private static func displayName(_ weight: BrandWeight) -> String {
        switch weight {
        case .regular: "BricolageGrotesque-96ptExtraBold_Regular"
        case .medium: "BricolageGrotesque-96ptExtraBold_Medium"
        case .semibold: "BricolageGrotesque-96ptExtraBold_SemiBold"
        case .bold: "BricolageGrotesque-96ptExtraBold_Bold"
        case .heavy: "BricolageGrotesque-96ptExtraBold_ExtraBold"
        }
    }

    // Instrument Sans : Regular 400, Medium 500, SemiBold 600, Bold 700
    // (l'instance 650 n'existe pas, `bold` et `heavy` prennent Bold).
    private static func textName(_ weight: BrandWeight) -> String {
        switch weight {
        case .regular: "InstrumentSans-Regular"
        case .medium: "InstrumentSans-Regular_Medium"
        case .semibold: "InstrumentSans-Regular_SemiBold"
        case .bold, .heavy: "InstrumentSans-Regular_Bold"
        }
    }
}

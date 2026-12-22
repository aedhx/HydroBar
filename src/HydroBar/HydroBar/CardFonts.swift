//
//  CardFonts.swift
//  HydroBar
//
//  Les polices du site sur Mac, pour les cartes de partage seulement : la même
//  carte a le même visage sur iPhone et sur Mac. L'interface garde la police
//  du système. Mêmes fichiers (OFL) et mêmes noms que `BrandFonts`, qui n'est
//  pas compilé dans l'app Mac.
//

import CoreText
import Foundation

enum MacCardFonts {
    /// Bricolage Grotesque ExtraBold et Instrument Sans SemiBold.
    static var display: String { named("BricolageGrotesque-96ptExtraBold_ExtraBold") }
    static var text: String { named("InstrumentSans-Regular_SemiBold") }

    /// Un nom ne sort d'ici qu'une fois les polices enregistrées : aucune
    /// carte ne peut être rendue avant.
    private static func named(_ name: String) -> String {
        _ = registration
        return name
    }

    /// Une fois par lancement, pour ce processus seulement.
    private static let registration: Void = {
        for name in ["BricolageGrotesque", "InstrumentSans"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }()
}

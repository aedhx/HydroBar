//
//  CutText.swift
//  HydroBarCore
//
//  Un champ s'arrête à quelques centaines de caractères, mais l'alerte se
//  cherche dans tout ce qui a été collé : « je veux mourir » peut être à la
//  fin. Le surplus ne vit qu'ici, jusqu'à ce que le texte montré change.
//

import Foundation

struct CutText: Equatable {
    /// Assez pour une page collée, sans figer l'écran.
    static let searchedLength = 5_000

    private(set) var shown = ""
    /// Le texte d'avant la coupe ; `nil` : rien n'a été coupé.
    private var whole: String?
    /// Collé d'un coup : ce qui se tape ensuite est un autre mot.
    private var isPasted = false

    var isCut: Bool { whole != nil }
    /// Ce que lit la recherche d'une alerte.
    var searched: String { whole ?? shown }

    /// - Returns: ce que le champ garde.
    mutating func take(_ text: String, limit: Int) -> String {
        guard text.count > limit else {
            // Le champ se relit avec son texte coupé : le surplus reste.
            if text != shown { whole = nil }
            shown = text
            return shown
        }
        let cut = String(text.prefix(limit))
        let more = text.dropFirst(limit)
        var new = text
        // Écrire encore à la fin d'un texte déjà coupé s'ajoute au surplus, lettre après lettre.
        if cut == shown, let whole { new = whole + (isPasted ? " " : "") + more }
        isPasted = cut != shown || (whole == nil && more.count > 1)
        whole = String(new.prefix(Self.searchedLength))
        shown = cut
        return shown
    }
}

//
//  NumberInput.swift
//  HydroBar
//
//  Lecture et mise en forme des nombres saisis, sans interface.
//

import Foundation

/// Lecture et mise en forme des nombres saisis dans les réglages.
///
/// `NumberFormatter` seul ne suffit pas : selon la locale, « 1,000 » vaut mille
/// (anglais) ou un (français), et « 1.5 » vaut un et demi (anglais) ou quinze
/// (allemand, où le point groupe les milliers). La règle retenue est explicite :
///
/// 1. le séparateur décimal de la locale est toujours décimal ;
/// 2. l'autre séparateur (`,` ↔ `.`) est décimal s'il apparaît une seule fois et
///    est suivi d'un ou deux chiffres — un francophone qui tape « 1.5 » veut dire
///    1,5 — et un séparateur de milliers sinon (« 1,000 » en français = mille).
///
/// Fonction pure, couverte par NumberInputTests.
enum NumberInput {
    static func parse(_ text: String, locale: Locale = .current) -> Double? {
        // Espaces ordinaires, insécables et fines insécables (groupement français).
        var raw = text.filter { !$0.isWhitespace && $0 != "\u{00A0}" && $0 != "\u{202F}" }
        guard !raw.isEmpty else { return nil }

        let decimal = locale.decimalSeparator ?? "."
        let other = decimal == "," ? "." : ","

        if raw.contains(decimal) {
            // L'autre séparateur ne peut alors être qu'un groupement.
            raw = raw.replacingOccurrences(of: other, with: "")
            raw = raw.replacingOccurrences(of: decimal, with: ".")
        } else if raw.components(separatedBy: other).count == 2,
                  let tail = raw.components(separatedBy: other).last,
                  (1...2).contains(tail.count) {
            raw = raw.replacingOccurrences(of: other, with: ".")
        } else {
            raw = raw.replacingOccurrences(of: other, with: "")
        }

        guard let value = Double(raw), value.isFinite else { return nil }
        return value
    }

    /// Mise en forme pour un champ de saisie : séparateur décimal de la locale,
    /// sans groupement des milliers, pour que ce qui est affiché se relise tel quel.
    static func fieldText(_ value: Double, fractionDigits: ClosedRange<Int>, locale: Locale = .current) -> String {
        value.formatted(
            .number
                .precision(.fractionLength(fractionDigits))
                .grouping(.never)
                .locale(locale)
        )
    }
}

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

    /// Un nombre en cours de saisie, relu dans la nouvelle unité. `nil` : il
    /// n'y a rien de lisible à convertir.
    static func converted(_ text: String, from old: AppUnit, to new: AppUnit, locale: Locale = .current) -> String? {
        guard let value = parse(text, locale: locale) else { return nil }
        return fieldText(new.fromMl(old.toMl(value)), fractionDigits: new.inputFractionDigits, locale: locale)
    }
}

/// Une saisie que des changements d'unité ont convertie : le texte d'origine
/// est gardé, pour que l'aller-retour ne cumule pas les arrondis.
struct UnitDraft: Equatable {
    /// Ce que l'utilisateur a tapé, et dans quelle unité.
    let text: String
    let unit: AppUnit
    /// Ce que le champ montre depuis la conversion.
    let shown: String

    /// La saisie d'origine dans `new`, sans l'arrondi de l'affichage.
    func value(in new: AppUnit, locale: Locale = .current) -> Double? {
        guard let typed = NumberInput.parse(text, locale: locale) else { return nil }
        return new == unit ? typed : new.fromMl(unit.toMl(typed))
    }

    /// - Parameter text: le contenu du champ au moment du changement. S'il
    ///   n'a pas bougé depuis `previous`, on repart de la saisie d'origine.
    static func following(_ previous: UnitDraft?, text: String, from old: AppUnit, to new: AppUnit,
                          locale: Locale = .current) -> UnitDraft? {
        let untouched = previous?.shown == text ? previous : nil
        let source = untouched?.text ?? text
        let sourceUnit = untouched?.unit ?? old
        guard let shown = NumberInput.converted(source, from: sourceUnit, to: new, locale: locale) else { return nil }
        return UnitDraft(text: source, unit: sourceUnit, shown: shown)
    }
}

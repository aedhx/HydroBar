//
//  ClockWords.swift
//  HydroBarCore
//
//  Les heures dites avec leurs minutes : « quarter past 3 », « viertel nach
//  drei », « las cuatro menos cuarto », « 三点一刻 ». Une seule expression par
//  heure : « y cuarto » ne peut plus passer pour un quart de verre.
//

import Foundation

enum ClockWords {
    struct Time: Hashable {
        let hour: Int
        let minute: Int
        /// « Ten to four » ne dit l'heure qu'après « at ».
        let needsAt: Bool

        /// « À une heure », « à midi et demi ».
        static let one = Time(hour: 1, minute: 0, needsAt: false)
        static let halfPastNoon = Time(hour: 12, minute: 30, needsAt: false)
    }

    /// Un modèle : {h} l'heure, {m} les minutes, comptées avant l'heure ou après.
    private struct Pattern {
        enum Minutes { case after(Int), before(Int), said, saidBefore, saidBeforeHalf, saidAfterHalf }
        let spellings: String
        let minutes: Minutes
        var needsAt = false
        /// « À uma e quinze » : le modèle dit déjà son heure.
        var hours = 1...24
    }

    static func table(_ language: String) -> [String: Time] {
        var table: [String: Time] = [:]
        for pattern in patterns[language] ?? [] {
            for hour in pattern.hours {
                for (minute, spelling) in said(pattern, language: language) {
                    let total = (hour * 60 + offset(pattern.minutes, minute) + 1_440) % 1_440
                    // « Halb eins » : 12 h 30 ou 0 h 30, comme « 12:30 ».
                    let isNoon = total < 60 && hour <= 12
                    let time = Time(hour: isNoon ? 12 : total / 60, minute: total % 60, needsAt: pattern.needsAt)
                    for name in names(hour, language: language) { table[spelling.replacingOccurrences(of: "{h}", with: name)] = time }
                }
            }
        }
        return table
    }

    private static func offset(_ minutes: Pattern.Minutes, _ said: Int) -> Int {
        switch minutes {
        case .after(let fixed): return fixed
        case .before(let fixed): return -fixed
        case .said: return said
        case .saidBefore: return -said
        // « Fünf vor halb vier » : 3 h 25.
        case .saidBeforeHalf: return -30 - said
        case .saidAfterHalf: return -30 + said
        }
    }

    /// Le modèle, une fois par façon de dire les minutes.
    private static func said(_ pattern: Pattern, language: String) -> [(Int, String)] {
        let spellings = pattern.spellings.split(separator: "|").map(String.init)
        let values: [Int]
        switch pattern.minutes {
        case .after, .before: return spellings.map { (0, $0) }
        case .said: values = Array(stride(from: 5, through: 55, by: 5))
        case .saidBefore: values = [5, 10, 15, 20, 25]
        case .saidBeforeHalf, .saidAfterHalf: values = [5, 10]
        }
        return values.flatMap { value in
            (NumberWords.spellings(value, language: language) + ["\(value)"]).flatMap { name in
                spellings.map { (value, $0.replacingOccurrences(of: "{m}", with: name)) }
            }
        }
    }

    private static func names(_ hour: Int, language: String) -> [String] {
        let one = ["de": "ein", "es": "una", "it": "una", "nl": "een", "pt": "uma"]
        let more = (hour == 1 ? one[language] : hour == 2 && language == "zh-Hans" ? "两" : nil).map { [$0] } ?? []
        return ["\(hour)"] + more + NumberWords.spellings(hour, language: language)
    }

    private static let patterns: [String: [Pattern]] = [
        "fr": [
            Pattern(spellings: "{h} heures et quart|{h} heure et quart|{h} h et quart", minutes: .after(15)),
            Pattern(spellings: "{h} heures moins le quart|{h} heure moins le quart|{h} h moins le quart|{h} heures moins quart", minutes: .before(15)),
            Pattern(spellings: "{h} heures {m}|{h} heure {m}", minutes: .said),
            Pattern(spellings: "{h} heures moins {m}|{h} heure moins {m}|{h} h moins {m}", minutes: .saidBefore),
        ],
        "en": [
            Pattern(spellings: "quarter past {h}|a quarter past {h}|quarter after {h}|a quarter after {h}", minutes: .after(15)),
            Pattern(spellings: "quarter to {h}|a quarter to {h}|quarter till {h}", minutes: .before(15)),
            Pattern(spellings: "{m} past {h}|{m} minutes past {h}|{m} after {h}", minutes: .said, needsAt: true),
            Pattern(spellings: "{m} to {h}|{m} minutes to {h}|{m} till {h}", minutes: .saidBefore, needsAt: true),
            Pattern(spellings: "at half {h}|around half {h}|about half {h}", minutes: .after(30)),
        ],
        "de": [
            Pattern(spellings: "viertel nach {h}", minutes: .after(15)),
            Pattern(spellings: "viertel vor {h}|dreiviertel {h}|drei viertel {h}", minutes: .before(15), needsAt: true),
            Pattern(spellings: "viertel {h}", minutes: .before(45), needsAt: true),
            Pattern(spellings: "{m} nach {h}|{m} minuten nach {h}", minutes: .said, needsAt: true),
            Pattern(spellings: "{m} vor {h}|{m} minuten vor {h}", minutes: .saidBefore, needsAt: true),
            Pattern(spellings: "{m} vor halb {h}", minutes: .saidBeforeHalf), Pattern(spellings: "{m} nach halb {h}", minutes: .saidAfterHalf),
            Pattern(spellings: "um halb {h}", minutes: .before(30)),
        ],
        "es": [
            Pattern(spellings: "{h} y cuarto|{h} y un cuarto", minutes: .after(15), needsAt: true),
            Pattern(spellings: "{h} y media", minutes: .after(30), needsAt: true),
            Pattern(spellings: "{h} menos cuarto|{h} menos un cuarto", minutes: .before(15), needsAt: true),
            Pattern(spellings: "cuarto para las {h}|un cuarto para las {h}|cuarto para la {h}", minutes: .before(15)),
            Pattern(spellings: "{h} y {m}", minutes: .said, needsAt: true), Pattern(spellings: "{h} menos {m}", minutes: .saidBefore, needsAt: true),
            Pattern(spellings: "{m} para las {h}|{m} para la {h}", minutes: .saidBefore),
        ],
        "it": [
            Pattern(spellings: "{h} e un quarto|{h} e quarto", minutes: .after(15), needsAt: true),
            Pattern(spellings: "{h} e mezza|{h} e mezzo", minutes: .after(30), needsAt: true),
            Pattern(spellings: "{h} meno un quarto|{h} meno quarto", minutes: .before(15), needsAt: true),
            Pattern(spellings: "{h} e {m}", minutes: .said, needsAt: true), Pattern(spellings: "{h} meno {m}", minutes: .saidBefore, needsAt: true),
        ],
        "nl": [
            Pattern(spellings: "kwart over {h}", minutes: .after(15)), Pattern(spellings: "kwart voor {h}", minutes: .before(15)),
            Pattern(spellings: "{m} over {h}|{m} minuten over {h}", minutes: .said, needsAt: true),
            Pattern(spellings: "{m} voor {h}|{m} minuten voor {h}", minutes: .saidBefore, needsAt: true),
            Pattern(spellings: "{m} voor half {h}", minutes: .saidBeforeHalf), Pattern(spellings: "{m} over half {h}", minutes: .saidAfterHalf),
            Pattern(spellings: "om half {h}|rond half {h}|tegen half {h}", minutes: .before(30)),
        ],
        "pt": [
            Pattern(spellings: "{h} e um quarto|{h} e quarto", minutes: .after(15), needsAt: true),
            Pattern(spellings: "{h} e meia", minutes: .after(30), needsAt: true),
            Pattern(spellings: "{h} menos um quarto|{h} menos quarto", minutes: .before(15), needsAt: true),
            Pattern(spellings: "{h} e {m}|{h} horas e {m}", minutes: .said, needsAt: true),
            Pattern(spellings: "{h} menos {m}", minutes: .saidBefore, needsAt: true),
            Pattern(spellings: "{m} para as {h}|{m} pra as {h}|{m} para a {h}|{m} pras {h}", minutes: .saidBefore),
            Pattern(spellings: "um quarto para as {h}", minutes: .before(15)),
            // « À » ne se distingue pas de l'article « a » : l'heure entière est écrite.
            Pattern(spellings: "a uma e {m}", minutes: .said, hours: 1...1),
            Pattern(spellings: "a uma e meia|a uma e trinta", minutes: .after(30), hours: 1...1),
            Pattern(spellings: "a uma e um quarto|a uma e quarto", minutes: .after(15), hours: 1...1),
        ],
        "ja": [Pattern(spellings: "{h}時{m}分前", minutes: .saidBefore)],
        "zh-Hans": [
            Pattern(spellings: "{h}点一刻|{h}点过一刻", minutes: .after(15)), Pattern(spellings: "{h}点三刻", minutes: .after(45)),
            Pattern(spellings: "差一刻{h}点|{h}点差一刻", minutes: .before(15)),
            Pattern(spellings: "差{m}分{h}点|差{m}分钟{h}点|{h}点差{m}分", minutes: .saidBefore), Pattern(spellings: "{h}点过{m}分", minutes: .said),
        ],
    ]
}

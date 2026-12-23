//
//  NumberWords.swift
//  HydroBarCore
//
//  Les nombres écrits en lettres, de 1 à 999 et par cinquantaines jusqu'à
//  5 000 : « vingt-cinq », « zweihundertfünfzig », « 三百五十 ».
//

import Foundation

enum NumberWords {
    /// Écriture → valeur, les mots séparés par une espace. Vide en japonais et
    /// en chinois (`chineseValue`).
    static func table(_ language: String) -> [String: Double] {
        guard let spell = spellers[language] else { return [:] }
        var table: [String: Double] = [:]
        for value in Array(1...999) + Array(stride(from: 1_000, through: 5_000, by: 50)) {
            for spelling in spell(value) { table[spelling] = Double(value) }
        }
        return table
    }

    /// Toutes les écritures d'un nombre ; « 十五 » en japonais et en chinois, jusqu'à 99.
    static func spellings(_ value: Int, language: String) -> [String] {
        if let spell = spellers[language] { return spell(value) }
        guard AssistantText.isSpaceless(language), (1...99).contains(value) else { return [] }
        let digits = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九"]
        return [(value < 20 ? "" : digits[value / 10]) + (value < 10 ? "" : "十") + digits[value % 10]]
    }

    private static let spellers: [String: (Int) -> [String]] = [
        "en": english, "fr": french, "de": german, "es": spanish, "it": italian, "nl": dutch, "pt": portuguese,
    ]

    /// « 二百五十 », « 两百 », « 三百五 » (trois cent cinquante). Nil : pas un nombre.
    static func chineseValue(_ text: String) -> Double? {
        let digits: [Character: Int] = ["〇": 0, "零": 0, "一": 1, "二": 2, "两": 2, "三": 3, "四": 4, "五": 5, "六": 6, "七": 7, "八": 8, "九": 9]
        let scales: [Character: Int] = ["十": 10, "百": 100, "千": 1_000]
        var (total, lastScale) = (0, 0)
        var digit: Int?
        for character in text {
            if let value = digits[character] {
                // « 二五 » : des chiffres à la suite, pas un nombre sûr.
                guard digit == nil || digit == 0 else { return nil }
                digit = value
            } else if let scale = scales[character] {
                guard lastScale == 0 || scale < lastScale else { return nil }
                total += (digit ?? 1) * scale
                (digit, lastScale) = (nil, scale)
            } else { return nil }
        }
        if let digit {
            let isShort = lastScale >= 100 && !text.contains("零") && !text.contains("〇")
            total += isShort ? digit * lastScale / 10 : digit
        }
        return total > 0 ? Double(total) : nil
    }

    static func isChineseNumeral(_ character: Character) -> Bool { "〇零一二两三四五六七八九十百千".contains(character) }

    // MARK: Langues

    private static func words(_ text: String) -> [String] { text.components(separatedBy: " ") }

    /// Toutes les suites « tête + lien + queue ».
    private static func join(_ heads: [String], _ link: String = " ", _ tails: [String]) -> [String] {
        heads.flatMap { head in tails.map { head + link + $0 } }
    }

    private static let englishUnits = words("""
        zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen
        """)
    private static let englishTens = words("- - twenty thirty forty fifty sixty seventy eighty ninety")

    private static func english(_ value: Int) -> [String] {
        let (head, rest) = (value < 1_000 ? value / 100 : value / 1_000, value < 1_000 ? value % 100 : value % 1_000)
        guard value >= 100 else {
            guard value >= 20 else { return [englishUnits[value]] }
            return [englishTens[value / 10] + (rest % 10 == 0 ? "" : " " + englishUnits[rest % 10])]
        }
        let scale = value < 1_000 ? " hundred" : " thousand"
        let heads = head == 1 ? ["one" + scale, "a" + scale] : [englishUnits[head] + scale]
        return rest == 0 ? heads : join(heads, " ", english(rest)) + join(heads, " and ", english(rest))
    }

    private static let frenchUnits = words("""
        zero un deux trois quatre cinq six sept huit neuf dix onze douze treize quatorze quinze seize dix+sept dix+huit dix+neuf
        """).map { $0.replacingOccurrences(of: "+", with: " ") }
    private static let frenchTens = words("- - vingt trente quarante cinquante soixante soixante quatre+vingt quatre+vingt")
        .map { $0.replacingOccurrences(of: "+", with: " ") }

    private static func french(_ value: Int) -> [String] {
        if value >= 1_000 {
            let heads = value < 2_000 ? ["mille"] : [frenchUnits[value / 1_000] + " mille"]
            return value % 1_000 == 0 ? heads : join(heads, " ", french(value % 1_000))
        }
        if value >= 100 {
            let heads = value < 200 ? ["cent"] : [frenchUnits[value / 100] + " cent", frenchUnits[value / 100] + " cents"]
            return value % 100 == 0 ? heads : join(heads, " ", french(value % 100))
        }
        if value < 20 { return value == 1 ? ["un", "une"] : [frenchUnits[value]] }
        let (ten, unit) = (value / 10, value % 10)
        func after(_ head: String, _ unit: Int) -> [String] {
            switch unit {
            case 0: return [head]
            case 1: return [head + " et un", head + " et une", head + " un", head + " une"]
            case 11: return [head + " et onze", head + " onze"]
            default: return [head + " " + frenchUnits[unit]]
            }
        }
        switch ten {
        case 7: return after("soixante", unit + 10) + after("septante", unit)
        case 8: return after(frenchTens[8], unit) + (unit == 0 ? ["quatre vingts"] : []) + after("huitante", unit) + after("octante", unit)
        case 9: return after(frenchTens[8], unit + 10) + after("nonante", unit)
        default: return after(frenchTens[ten], unit)
        }
    }

    private static let germanUnits = words("""
        null ein zwei drei vier funf sechs sieben acht neun zehn elf zwolf dreizehn vierzehn funfzehn sechzehn siebzehn achtzehn neunzehn
        """)
    private static let germanTens = words("- - zwanzig dreissig vierzig funfzig sechzig siebzig achtzig neunzig")

    private static func german(_ value: Int) -> [String] {
        if value == 1 { return ["eins"] }
        if value >= 100 {
            let (scale, name) = value >= 1_000 ? (1_000, "tausend") : (100, "hundert")
            let heads = value / scale == 1 ? [name, "ein" + name] : [germanUnits[value / scale] + name]
            return value % scale == 0 ? heads : join(heads, "", german(value % scale))
        }
        guard value >= 20 else { return [germanUnits[value]] }
        return [(value % 10 == 0 ? "" : germanUnits[value % 10] + "und") + germanTens[value / 10]]
    }

    private static let dutchUnits = words("""
        nul een twee drie vier vijf zes zeven acht negen tien elf twaalf dertien veertien vijftien zestien zeventien achttien negentien
        """)
    private static let dutchTens = words("- - twintig dertig veertig vijftig zestig zeventig tachtig negentig")

    private static func dutch(_ value: Int) -> [String] {
        if value >= 100 {
            let (scale, name) = value >= 1_000 ? (1_000, "duizend") : (100, "honderd")
            let head = value / scale == 1 ? name : dutchUnits[value / scale] + name
            return value % scale == 0 ? [head] : join([head], "", dutch(value % scale)) + join([head], " ", dutch(value % scale))
        }
        guard value >= 20 else { return [dutchUnits[value]] }
        return [(value % 10 == 0 ? "" : dutchUnits[value % 10] + "en") + dutchTens[value / 10]]
    }

    private static let spanishUnits = words("""
        cero uno dos tres cuatro cinco seis siete ocho nueve diez once doce trece catorce quince dieciseis diecisiete dieciocho diecinueve
        veinte veintiuno veintidos veintitres veinticuatro veinticinco veintiseis veintisiete veintiocho veintinueve
        """.replacingOccurrences(of: "\n", with: " "))
    private static let spanishTens = words("- - - treinta cuarenta cincuenta sesenta setenta ochenta noventa")
    private static let spanishHundreds = words("- ciento doscientos trescientos cuatrocientos quinientos seiscientos setecientos ochocientos novecientos")

    private static func spanish(_ value: Int) -> [String] {
        if value >= 1_000 {
            let head = value < 2_000 ? "mil" : spanishUnits[value / 1_000] + " mil"
            return value % 1_000 == 0 ? [head] : join([head], " ", spanish(value % 1_000))
        }
        if value >= 100 {
            guard value % 100 != 0 else { return value == 100 ? ["cien"] : [spanishHundreds[value / 100]] }
            return join([spanishHundreds[value / 100]], " ", spanish(value % 100))
        }
        if value == 1 || value == 21 { return [spanishUnits[value], value == 1 ? "un" : "veintiun"] }
        if value < 30 { return [spanishUnits[value]] }
        return [spanishTens[value / 10] + (value % 10 == 0 ? "" : " y " + spanishUnits[value % 10])]
    }

    private static let italianUnits = words("""
        zero uno due tre quattro cinque sei sette otto nove dieci undici dodici tredici quattordici quindici sedici diciassette diciotto diciannove
        """)
    private static let italianTens = words("- - venti trenta quaranta cinquanta sessanta settanta ottanta novanta")

    private static func italian(_ value: Int) -> [String] {
        if value >= 1_000 {
            let head = value < 2_000 ? "mille" : italianUnits[value / 1_000] + "mila"
            return value % 1_000 == 0 ? [head] : join([head], "", italian(value % 1_000)) + join([head], " ", italian(value % 1_000))
        }
        if value >= 100 {
            let head = value < 200 ? "cento" : italianUnits[value / 100] + "cento"
            return value % 100 == 0 ? [head] : join([head], "", italian(value % 100)) + join([head], " ", italian(value % 100))
        }
        if value < 20 { return [italianUnits[value]] }
        // « ventuno », « ventotto » : la voyelle de la dizaine tombe.
        let (ten, unit) = (italianTens[value / 10], value % 10)
        return [(unit == 1 || unit == 8 ? String(ten.dropLast()) : ten) + (unit == 0 ? "" : italianUnits[unit])]
    }

    private static let portugueseUnits = words("""
        zero um dois tres quatro cinco seis sete oito nove dez onze doze treze quatorze quinze dezesseis dezessete dezoito dezenove
        """)
    private static let portugueseTens = words("- - vinte trinta quarenta cinquenta sessenta setenta oitenta noventa")
    private static let portugueseHundreds = words("- cento duzentos trezentos quatrocentos quinhentos seiscentos setecentos oitocentos novecentos")
    private static let portugueseVariants = [2: "duas", 14: "catorze", 16: "dezasseis", 17: "dezassete", 19: "dezanove"]

    private static func portuguese(_ value: Int) -> [String] {
        if value >= 1_000 {
            let head = value < 2_000 ? "mil" : portugueseUnits[value / 1_000] + " mil"
            guard value % 1_000 != 0 else { return [head] }
            return join([head], " ", portuguese(value % 1_000)) + join([head], " e ", portuguese(value % 1_000))
        }
        if value >= 100 {
            guard value % 100 != 0 else { return value == 100 ? ["cem"] : [portugueseHundreds[value / 100]] }
            return join([portugueseHundreds[value / 100]], " e ", portuguese(value % 100))
        }
        if value < 20 { return [portugueseUnits[value]] + [portugueseVariants[value]].compactMap { $0 } }
        guard value % 10 != 0 else { return [portugueseTens[value / 10]] }
        return join([portugueseTens[value / 10]], " e ", portuguese(value % 10))
    }
}

//
//  TooMuchQuestion.swift
//  HydroBarCore
//
//  « Je bois 5 litres par jour, c'est trop ? » : une grande quantité, ou le
//  mot « trop ». Le code ajoute alors lui-même la fiche qui dit le danger,
//  quel que soit le choix du modèle.
//

import Foundation

enum TooMuchQuestion {
    /// Par jour : au-delà des repères de la fiche `needs`, un gallon américain compris.
    static let largeMl: Double = 3_500
    /// D'un coup ou en une heure : ce que les reins éliminent au plus, selon la fiche `tooMuch`.
    static let largeAtOnceMl: Double = 1_000
    /// Plus que cela ne se boit pas : un bain, un aquarium.
    private static let mostMl: Double = 40_000

    struct Words {
        var tooMuch, notTooMuch: String
        /// De l'eau, boire, ou un rythme : la question porte bien sur ce que l'on boit.
        var drinking: String
        var atOnce: String
        /// Une grande quantité par semaine ou par mois est ordinaire.
        var longer: String
        /// « Trop de café » a sa propre fiche.
        var otherTopic: String
    }

    /// Dans la langue de l'app et en anglais.
    static func isAsked(in text: AssistantText) -> Bool {
        let tables = [words[text.language], text.language == "en" ? nil : words["en"]].compactMap { $0 }
        func has(_ list: KeyPath<Words, String>) -> Bool {
            tables.contains { $0[keyPath: list].split(separator: "|").contains { text.contains(String($0)) } }
        }
        let largest = amounts(in: text).filter { $0 <= mostMl }.max() ?? 0
        if largest >= largeAtOnceMl, has(\.atOnce) { return true }
        if largest >= largeMl, has(\.drinking) || has(\.tooMuch), !has(\.longer) { return true }
        guard has(\.tooMuch), !has(\.notTooMuch), !has(\.otherTopic) else { return false }
        return has(\.drinking) || largest > 0
    }

    // MARK: Quantités

    /// Toutes les quantités de la phrase, en millilitres : « 5 litres », « cinq litres », « 5 000 ml », « 五升 », « un gallon ».
    static func amounts(in text: AssistantText) -> [Double] {
        let isSpaceless = AssistantText.isSpaceless(text.language)
        /// L'unité juste après un nombre.
        func unit(after end: String.Index) -> Double? {
            let word = String(text.folded[end...].drop(while: \.isWhitespace).prefix(while: \.isLetter))
            return units[word] ?? (isSpaceless ? units.filter { word.hasPrefix($0.key) }.max { $0.key.count < $1.key.count }?.value : nil)
        }
        let digits = text.folded.matches(of: #/\d+(?:[., ]\d+)*/#).compactMap { match -> Double? in
            guard let unit = unit(after: match.range.upperBound), let value = number(String(match.output), isSmallUnit: unit < 100) else { return nil }
            return value * unit
        }
        guard !isSpaceless else {
            return digits + text.folded.matches(of: #/[〇零一二两三四五六七八九十百千]+/#).compactMap { match in
                guard let unit = unit(after: match.range.upperBound), let value = NumberWords.chineseValue(String(match.output)) else { return nil }
                return value * unit
            }
        }
        return digits + zip(text.words, text.words.dropFirst()).compactMap { word, next in
            guard let unit = units[next], let value = spelled[text.language]?[word] ?? spelled["en"]?[word] else { return nil }
            return value * unit
        }
    }

    /// « 5 000 ml » et « 5.000 ml » sont des milliers ; « 1.250 l » et « 1,5 l », des décimales.
    private static func number(_ raw: String, isSmallUnit: Bool) -> Double? {
        let pieces = raw.split { "., ".contains($0) }.map(String.init)
        if isSmallUnit, pieces.count > 1, pieces.dropFirst().allSatisfy({ $0.count == 3 }) { return Double(pieces.joined()) }
        // « De 3 4 litres » : le dernier nombre porte l'unité.
        return Double((raw.split(separator: " ").last.map(String.init) ?? raw).replacingOccurrences(of: ",", with: "."))
    }

    /// De un à trente, et « un », « a » devant un gallon.
    private static let spelled: [String: [String: Double]] = Dictionary(uniqueKeysWithValues: words.keys.map { language in
        var table: [String: Double] = [:]
        for value in 1...30 { for spelling in NumberWords.spellings(value, language: language) { table[spelling] = Double(value) } }
        for article in ["a", "an", "un", "une", "uno", "una", "ein", "eine", "einen", "een", "um", "uma"] { table[article] = 1 }
        return (language, table)
    })

    /// Sans accents : « Gläser » est « glaser ».
    private static let units: [String: Double] = {
        let lists: [(String, Double)] = [
            ("ml|millilitre|millilitres|milliliter|milliliters|mililitro|mililitros|millilitro|millilitri|ミリリットル|ミリ|毫升", 1),
            ("cl|centilitre|centilitres|centiliter|centiliters|zentiliter|centilitro|centilitros|centilitri|厘升", 10), ("dl|分升", 100),
            ("l|litre|litres|liter|liters|litern|litro|litros|litri|リットル|升|公升", 1_000),
            ("oz|ounce|ounces|onces|onzas|unzen|盎司|オンス", 30), ("pint|pints|pinte|pintes|pintas", 500),
            ("gallon|gallons|gallonen|galon|galones|gallone|galloni|galao|galoes|加仑|ガロン", 3_785),
            ("glass|glasses|verre|verres|glas|glaser|glazen|vaso|vasos|bicchiere|bicchieri|copo|copos|杯", 250),
            ("bottle|bottles|bouteille|bouteilles|flasche|flaschen|botella|botellas|bottiglia|bottiglie|fles|flessen|garrafa|garrafas|瓶", 500),
        ]
        return Dictionary(uniqueKeysWithValues: lists.flatMap { list, value in list.split(separator: "|").map { (String($0), value) } })
    }()

    // MARK: Mots, jamais affichés

    static let words: [String: Words] = [
        "en": Words(
            tooMuch: "too much|excessive*|overdo*|too many|over the top",
            notTooMuch: "not too much|too much time|too much work",
            drinking: "drink|drinks|drinking|drank|drunk|water|hydrat*|a day|per day|daily|every day|today",
            atOnce: "at once|in one go|in an hour|in one hour|per hour|an hour|all at one time|chug*|down it",
            longer: "a week|per week|this week|a month|per month|this month|a year",
            otherTopic: "coffee*|caffeine|tea|espresso*|sugar*|soda*|juice*|alcohol*|wine|beer*|salt|milk"),
        "fr": Words(
            tooMuch: "trop|excessi*|excès|exagér*|abus*",
            notTooMuch: "trop peu|pas trop|trop tard|trop tôt|trop chaud|trop froid|trop cher|trop long|trop dur|trop difficile",
            drinking: "boire|bois|boit|boive|bu|bue|buvais|eau|hydrat*|par jour|chaque jour|journée|aujourd'hui",
            atOnce: "d'un coup|d'un trait|en une fois|en une seule fois|en une heure|par heure|à l'heure|en 1 heure|en 1 h|cul sec",
            longer: "semaine|semaines|mois|par an|année",
            otherTopic: "café*|caféine|thé|thés|expresso|sucre*|sucré*|soda*|coca|jus|alcool*|vin|bière*|sel|lait"),
        "de": Words(
            tooMuch: "zu viel|zuviel|übertrieben|übermäßig*|übertreib*",
            notTooMuch: "nicht zu viel",
            drinking: "trinken|trinke|trinkt|getrunken|trank|Wasser|am Tag|pro Tag|täglich|jeden Tag|heute",
            atOnce: "auf einmal|in einem Zug|in einer Stunde|pro Stunde|auf ex",
            longer: "Woche|Wochen|Monat|Jahr",
            otherTopic: "Kaffee*|Koffein|Tee|Espresso|Zucker*|Cola|Saft|Säfte|Limo*|Alkohol*|Wein|Bier*|Salz|Milch"),
        "es": Words(
            tooMuch: "demasiad*|excesiv*|exceso|exagera*|barbaridad|pasarse|me paso",
            notTooMuch: "demasiado tarde|demasiado poco|demasiado caro|demasiado pronto|demasiado calor",
            drinking: "beber|bebo|bebe|bebido|bebí|bebiendo|tomar|tomo|agua|hidrat*|al día|por día|cada día|diario*|hoy",
            atOnce: "de golpe|de una vez|de un trago|en una hora|por hora|a la vez",
            longer: "semana|semanas|al mes|por mes|año",
            otherTopic: "café*|cafeína|té|azúcar*|refresco*|zumo*|jugo*|alcohol*|vino|cerveza*|sal|leche"),
        "it": Words(
            tooMuch: "troppo|troppa|troppi|eccessiv*|eccesso|esager*",
            notTooMuch: "troppo tardi|troppo poco|troppo caro|troppo presto|troppo caldo|non troppo",
            drinking: "bere|bevo|beve|bevuto|acqua|idrat*|al giorno|ogni giorno|oggi",
            atOnce: "in una volta|tutto d'un fiato|d'un fiato|in un'ora|all'ora|di colpo|in un colpo",
            longer: "settimana|settimane|mese|anno",
            otherTopic: "caffè|caffeina|tè|espresso|zucchero|zuccher*|cola|succo|succhi|alcol*|vino|birra|birre|sale|latte"),
        "nl": Words(
            tooMuch: "te veel|teveel|overdreven|overdrijf|overmatig|buitensporig",
            notTooMuch: "niet te veel|niet teveel",
            drinking: "drinken|drink|drinkt|gedronken|dronk|water|per dag|elke dag|dagelijks|vandaag",
            atOnce: "in één keer|in een keer|ineens|in een uur|per uur|in één teug|tegelijk",
            longer: "week|weken|maand|jaar",
            otherTopic: "koffie*|cafeïne|thee|espresso|suiker*|cola|frisdrank*|sap|alcohol*|wijn|bier*|zout|melk"),
        "pt": Words(
            tooMuch: "demais|demasiad*|excessiv*|excesso|exager*",
            notTooMuch: "tarde demais|pouco demais|cedo demais|caro demais|quente demais",
            drinking: "beber|bebo|bebe|bebi|bebido|tomar|tomo|água|hidrat*|por dia|ao dia|todo dia|hoje",
            atOnce: "de uma vez|de uma só vez|de um gole|em uma hora|numa hora|por hora",
            longer: "semana|semanas|por mês|ao mês|ano",
            otherTopic: "café*|cafeína|chá|açúcar*|refrigerante*|suco*|sumo*|álcool*|vinho|cerveja*|sal|leite"),
        "ja": Words(
            tooMuch: "すぎ|過ぎ|過剰|やりすぎ",
            notTooMuch: "遅すぎ|少なすぎ|早すぎ|暑すぎ|寒すぎ|高すぎ|すぎない",
            drinking: "飲|水|一日|1日|毎日|今日",
            atOnce: "一気|1時間|一時間|一度に|まとめて",
            longer: "週間|今週|ヶ月|か月|今月|一年",
            otherTopic: "コーヒー|カフェイン|お茶|砂糖|糖分|コーラ|ジュース|お酒|アルコール|ワイン|ビール|塩|牛乳"),
        "zh-Hans": Words(
            tooMuch: "太多|过多|过量|过头|太夸张|喝多了",
            notTooMuch: "不太多|不会太多",
            drinking: "喝|水|一天|每天|今天",
            atOnce: "一口气|一次喝|一小时|一个小时|每小时|1小时",
            longer: "一周|每周|这周|星期|个月|一年",
            otherTopic: "咖啡|茶|糖|可乐|果汁|酒|盐|牛奶"),
    ]
}

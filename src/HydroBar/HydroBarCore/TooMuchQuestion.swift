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
        /// « Trop d'eau » : suffit, même à côté de « trop de café ».
        var water: String
        /// « Trop boire » : suffit, sauf d'une autre boisson.
        var overdrinking: String
        /// « Je bois trop », « c'est trop » : en fin de proposition seulement,
        /// « c'est trop long » parle d'autre chose.
        var verdict: String
        /// « Trop » seul, à côté d'une quantité : « 3 litres par jour, trop ? »
        var tooMuch: String
        /// Ces mots peuvent suivre sans changer le sens : « c'est trop pour moi ».
        var after: String
        /// Oublier, être occupé, peu boire : le danger de trop boire serait à contresens.
        var tooLittle: String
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
        func has(_ list: KeyPath<Words, String>) -> Bool { tables.contains { text.containsAny(of: $0[keyPath: list]) } }
        let largest = amounts(in: text).filter { $0 <= mostMl }.max() ?? 0
        if largest >= largeAtOnceMl, has(\.atOnce) { return true }
        if largest >= largeMl, has(\.drinking) || has(\.tooMuch), !has(\.longer) { return true }
        guard !has(\.tooLittle) else { return false }
        if has(\.water) { return true }
        guard !has(\.otherTopic) else { return false }
        if has(\.overdrinking) { return true }
        let clauses = text.folded.split { ".,;:?!()\n。、，？！；".contains($0) }.map { AssistantText(String($0), language: text.language) }
        return tables.contains { words in
            (largest > 0 || has(\.drinking)) && clauses.contains { closes(words.verdict, in: $0, words) }
                || largest > 0 && clauses.contains { closes(words.tooMuch, in: $0, words, isAlone: amounts(in: $0).isEmpty) }
        }
    }

    /// L'expression termine la proposition, ou un mot sans importance la suit.
    /// En japonais et en chinois, qui n'ont pas de mots séparés, sa présence suffit.
    /// - Parameter isAlone: elle doit aussi commencer la proposition.
    private static func closes(_ list: String, in clause: AssistantText, _ words: Words, isAlone: Bool = false) -> Bool {
        list.split(separator: "|").contains { expression in
            clause.places(of: .init(String(expression), language: clause.language)).contains { place in
                guard !isAlone || place.lowerBound == 0 else { return false }
                guard clause.words.indices.contains(place.upperBound) else { return true }
                let next = clause.words[place.upperBound]
                return next.first?.isNumber == true || AssistantText(next, language: clause.language).containsAny(of: words.after)
            }
        }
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
            ("cup|cups", 240), ("mug|mugs|tasse|tasses|tassen|becher|taza|tazas|tazza|tazze|kop|kopje|kopjes|koppen|xicara|xicaras|caneca|canecas|カップ", 200),
            ("glass|glasses|verre|verres|glas|glaser|glazen|vaso|vasos|bicchiere|bicchieri|copo|copos|杯", 250),
            ("bottle|bottles|bouteille|bouteilles|flasche|flaschen|botella|botellas|bottiglia|bottiglie|fles|flessen|garrafa|garrafas|瓶", 500),
        ]
        return Dictionary(uniqueKeysWithValues: lists.flatMap { list, value in list.split(separator: "|").map { (String($0), value) } })
    }()

    // MARK: Mots, jamais affichés

    static let words: [String: Words] = [
        "en": Words(
            water: "too much water|water is too much|too much fluid|too much fluids|too much liquid|too much liquids|too many fluids|too many liquids"
                + "|too much hydration|excess water|excessive water|overhydrat*|over hydrat*|water intoxication|water poisoning",
            overdrinking: "overdrink*|over drink*|drink excessively|drinking excessively|drink in excess|drink to excess|it too much to drink"
                + "|that too much to drink|it excessive to drink|too much drinking",
            verdict: "it too much|s too much|that too much|this too much|drink too much|drink way too much|drinking too much|drinking way too much"
                + "|drank too much|drank way too much|drunk too much|had too much to drink|it excessive|that excessive|this excessive|overdoing it|overdo it",
            tooMuch: "too much|too many|excessive|over the top",
            after: "for|a|per|in|at|or|and|if|when|before|after|on|during|every|each|daily|today|yesterday|now|right|i|is",
            tooLittle: "forget*|forgot*|busy|no time|too little|hardly|barely|drink less|drank less|i don't drink|i didn't drink|i haven't drunk|i haven't had"
                + "|not drinking enough|not drink enough|not too much water",
            drinking: "drink|drinks|drinking|drank|drunk|water|hydrat*|a day|per day|daily|every day|today",
            atOnce: "at once|in one go|in an hour|in one hour|per hour|an hour|all at one time|chug*|down it",
            longer: "a week|per week|this week|a month|per month|this month|a year",
            otherTopic: "coffee*|caffeine|tea|espresso*|sugar*|soda*|juice*|alcohol*|wine|beer*|salt|milk"),
        "fr": Words(
            water: "trop d'eau|trop d'eaux|trop de liquide|trop de liquides|excès d'eau|eau en excès|excès de liquide|abus d'eau|abuser de l'eau|abuser d'eau"
                + "|surhydrat*|hyperhydrat*|intoxication à l'eau",
            overdrinking: "trop boire|trop bu|trop s'hydrater|boire à l'excès|boire avec excès|trop de boire|excessif de boire|exagéré de boire",
            verdict: "c'est trop|cest trop|est-ce trop|c'est beaucoup trop|ça fait trop|c'est pas trop|n'est pas trop|n'est-ce pas trop|c'est excessif"
                + "|est-ce excessif|c'est exagéré|bois trop|bois beaucoup trop|bois vraiment trop|boire trop|boire beaucoup trop|boit trop|bu trop"
                + "|bu beaucoup trop|buvais trop|bois-je trop",
            tooMuch: "trop|excessif|exagéré",
            after: "pour|par|ou|non|en|sur|dans|le|la|les|ce|cette|aujourd|hier|et|chaque|tous|quand|si|avant|après|je|hein|selon|au|vraiment|maintenant",
            tooLittle: "oubli*|occupé|occupée|débordé|débordée|pas le temps|manque de temps|trop peu|bois peu|boire peu|bu peu|peu bu|peu d'eau|presque rien"
                + "|à peine|bois pas|ai pas bu|ai rien bu|ai pas trop|pas bu|pas assez d'eau|pas assez boire",
            drinking: "boire|bois|boit|boive|bu|bue|buvais|eau|hydrat*|par jour|chaque jour|journée|aujourd'hui",
            atOnce: "d'un coup|d'un trait|en une fois|en une seule fois|en une heure|par heure|à l'heure|en 1 heure|en 1 h|cul sec",
            longer: "semaine|semaines|mois|par an|année",
            otherTopic: "café*|caféine|thé|thés|expresso|sucre*|sucré*|soda*|coca|jus|alcool*|vin|bière*|sel|lait"),
        "de": Words(
            water: "zu viel Wasser|Wasser zu viel|zuviel Wasser|zu viel Flüssigkeit|zuviel Flüssigkeit|überhydrat*|hyperhydrat*|Überwässerung|Wasservergiftung",
            overdrinking: "zu viel trinken|zuviel trinken|zu viel getrunken|zuviel getrunken|zu viel trinke|zu viel trinkt|übermäßig trinken"
                + "|übermäßiges Trinken",
            verdict: "das zu viel|das zuviel|das nicht zu viel|es zu viel|es zuviel|trinke zu viel|trinke zuviel|trinke viel zu viel|trinke ich zu viel"
                + "|trinke ich zuviel|trinkt man zu viel|das übertrieben|es übertrieben|übertreibe ich",
            tooMuch: "zu viel|zuviel|zu viele|übertrieben",
            after: "für|am|pro|im|in|an|oder|und|wenn|vor|nach|bei|heute|gestern|täglich|jeden|ich|ist|sind",
            tooLittle: "vergess*|vergiss*|beschäftigt|keine Zeit|zu wenig getrunken|trinke zu wenig|trinke ich zu wenig|zu wenig trink*|zu wenig Wasser"
                + "|trinke wenig|wenig getrunken|kaum|fast nichts|nicht genug|nicht zu viel getrunken|nicht zu viel Wasser|nicht getrunken|nichts getrunken",
            drinking: "trinken|trinke|trinkt|getrunken|trank|Wasser|am Tag|pro Tag|täglich|jeden Tag|heute",
            atOnce: "auf einmal|in einem Zug|in einer Stunde|pro Stunde|auf ex",
            longer: "Woche|Wochen|Monat|Jahr",
            otherTopic: "Kaffee*|Koffein|Tee|Espresso|Zucker*|Cola|Saft|Säfte|Limo*|Alkohol*|Wein|Bier*|Salz|Milch"),
        "es": Words(
            water: "demasiada agua|demasiado agua|exceso de agua|agua en exceso|demasiados líquidos|demasiado líquido|exceso de líquidos|sobrehidrat*"
                + "|hiperhidrat*|intoxicación por agua|pasarse con el agua|me paso con el agua",
            overdrinking: "beber en exceso|bebo en exceso|beber de más|bebo de más|bebido de más|excesivo beber|exagerado beber|demasiado beber",
            verdict: "es demasiado|es mucho|sería demasiado|parece demasiado|bebo demasiado|beber demasiado|bebe demasiado|bebido demasiado|bebí demasiado"
                + "|tomo demasiado|tomar demasiado|tomado demasiado|es excesivo|es exagerado|es una barbaridad|me estoy pasando",
            tooMuch: "demasiado|demasiada|demasiados|demasiadas|excesivo",
            after: "para|por|al|en|o|y|si|cuando|antes|después|hoy|ayer|cada|a|no|ahora",
            tooLittle: "olvid*|ocupad*|no tengo tiempo|sin tiempo|muy poco|demasiado poco|poca agua|bebo poco|bebido poco|apenas|casi nada|no bebo"
                + "|no he bebido|no bebí",
            drinking: "beber|bebo|bebe|bebido|bebí|bebiendo|tomar|tomo|agua|hidrat*|al día|por día|cada día|diario*|hoy",
            atOnce: "de golpe|de una vez|de un trago|en una hora|por hora|a la vez",
            longer: "semana|semanas|al mes|por mes|año",
            otherTopic: "café*|cafeína|té|azúcar*|refresco*|zumo*|jugo*|alcohol*|vino|cerveza*|sal|leche"),
        "it": Words(
            water: "troppa acqua|eccesso di acqua|eccesso d'acqua|acqua in eccesso|troppi liquidi|eccesso di liquidi|iperidrat*|intossicazione da acqua",
            overdrinking: "bere in eccesso|troppo bevuto|bere di troppo|bevuto di troppo|eccessivo bere|esagerato bere",
            verdict: "è troppo|è troppa|non è troppo|sarebbe troppo|bevo troppo|bere troppo|beve troppo|bevuto troppo|bevi troppo|è eccessivo|è esagerato"
                + "|sto esagerando",
            tooMuch: "troppo|troppa|troppi|eccessivo|eccessivi",
            after: "per|al|in|o|e|se|quando|prima|dopo|oggi|ieri|ogni|a|di|la|il|vero|adesso",
            tooLittle: "dimentic*|occupat*|impegnat*|non ho tempo|senza tempo|troppo poco|poca acqua|bevo poco|bevuto poco|quasi niente|quasi nulla|non bevo"
                + "|non ho bevuto",
            drinking: "bere|bevo|beve|bevuto|acqua|idrat*|al giorno|ogni giorno|oggi",
            atOnce: "in una volta|tutto d'un fiato|d'un fiato|in un'ora|all'ora|di colpo|in un colpo",
            longer: "settimana|settimane|mese|anno",
            otherTopic: "caffè|caffeina|tè|espresso|zucchero|zuccher*|cola|succo|succhi|alcol*|vino|birra|birre|sale|latte"),
        "nl": Words(
            water: "te veel water|teveel water|te veel vocht|teveel vocht|overhydrat*|watervergiftiging|waterintoxicatie",
            overdrinking: "te veel drinken|teveel drinken|te veel gedronken|teveel gedronken|te veel drink|te veel drinkt|overmatig drinken",
            verdict: "dat te veel|dat teveel|dat niet te veel|het te veel|het teveel|drink te veel|drink teveel|drink veel te veel|drink ik te veel"
                + "|drink ik teveel|drinkt te veel|dat overdreven|het overdreven|overdrijf ik",
            tooMuch: "te veel|teveel|overdreven",
            after: "voor|per|op|in|of|en|als|voordat|na|vandaag|gisteren|elke|ik|is|zijn|nu",
            tooLittle: "vergeet*|vergeten|druk|geen tijd|te weinig water|te weinig gedronken|te weinig drink*|drink te weinig|drink ik te weinig|drink weinig"
                + "|weinig gedronken|nauwelijks|bijna niets|niet genoeg|niet te veel gedronken|niet te veel water|niet gedronken|niets gedronken",
            drinking: "drinken|drink|drinkt|gedronken|dronk|water|per dag|elke dag|dagelijks|vandaag",
            atOnce: "in één keer|in een keer|ineens|in een uur|per uur|in één teug|tegelijk",
            longer: "week|weken|maand|jaar",
            otherTopic: "koffie*|cafeïne|thee|espresso|suiker*|cola|frisdrank*|sap|alcohol*|wijn|bier*|zout|melk"),
        "pt": Words(
            water: "água demais|demasiada água|água em excesso|excesso de água|líquido demais|líquidos demais|excesso de líquidos|hiperhidrat*|hiper-hidrat*"
                + "|intoxicação por água|água a mais",
            overdrinking: "beber em excesso|bebo em excesso|beber além da conta|excessivo beber|exagero beber",
            verdict: "é demais|não é demais|seria demais|bebo demais|beber demais|bebe demais|bebi demais|bebendo demais|tomo demais|tomar demais|é demasiado"
                + "|bebo demasiado|beber demasiado|é excessivo|é exagero|é exagerado|estou exagerando",
            tooMuch: "demais|demasiado|demasiados|excessivo",
            after: "para|pra|por|ao|em|ou|e|se|quando|antes|depois|hoje|ontem|cada|a|no|na|agora",
            tooLittle: "esquec*|ocupad*|sem tempo|não tenho tempo|muito pouco|pouco demais|pouca água|bebo pouco|bebi pouco|quase nada|não bebo|não bebi",
            drinking: "beber|bebo|bebe|bebi|bebido|tomar|tomo|água|hidrat*|por dia|ao dia|todo dia|hoje",
            atOnce: "de uma vez|de uma só vez|de um gole|em uma hora|numa hora|por hora",
            longer: "semana|semanas|por mês|ao mês|ano",
            otherTopic: "café*|cafeína|chá|açúcar*|refrigerante*|suco*|sumo*|álcool*|vinho|cerveja*|sal|leite"),
        "ja": Words(
            water: "水の飲みすぎ|水の飲み過ぎ|水を飲みすぎ|水を飲み過ぎ|水飲みすぎ|水分の摂りすぎ|水分を摂りすぎ|水分の取りすぎ|水分を取りすぎ|水分摂りすぎ|水分取りすぎ|水分の過剰|水分過剰|水中毒",
            overdrinking: "飲みすぎ|飲み過ぎ",
            verdict: "量が多すぎ|量は多すぎ|これは多すぎ|それは多すぎ|水が多すぎ|やりすぎ",
            tooMuch: "多すぎ|多過ぎ|過剰",
            after: "",
            tooLittle: "忘れ|忙し|時間がな|飲めな|飲んでな|飲んでいな|飲んでませ|飲まな|少ししか|ほとんど飲|足りな|少なすぎ|少な過ぎ",
            drinking: "飲|水|一日|1日|毎日|今日",
            atOnce: "一気|1時間|一時間|一度に|まとめて",
            longer: "週間|今週|ヶ月|か月|今月|一年",
            otherTopic: "コーヒー|カフェイン|お茶|砂糖|糖分|コーラ|ジュース|お酒|アルコール|ワイン|ビール|塩|牛乳"),
        "zh-Hans": Words(
            water: "喝太多水|喝太多的水|喝过多水|喝过多的水|喝水太多|喝水过多|喝水过量|水喝太多|水喝多|水喝得太多|水喝过|喝的水太多|水太多|饮水过量|饮水过多|过量饮水|过量喝水|水分过多|水中毒",
            overdrinking: "喝太多|喝得太多|喝多了|喝过量|喝得过多|喝过头",
            verdict: "是不是太多|会不会太多|是太多|算太多|算多|会太多|是否过量|会过量|太夸张",
            tooMuch: "太多|过多|过量",
            after: "",
            tooLittle: "忘|太忙|很忙|没时间|没空|没喝|没怎么喝|喝得少|喝得太少|喝太少|喝水太少|很少喝|喝得不够|喝不够|几乎没",
            drinking: "喝|水|一天|每天|今天",
            atOnce: "一口气|一次喝|一小时|一个小时|每小时|1小时",
            longer: "一周|每周|这周|星期|个月|一年",
            otherTopic: "咖啡|茶|糖|可乐|果汁|酒|盐|牛奶"),
    ]
}

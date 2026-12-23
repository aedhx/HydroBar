//
//  UnavailablePeriod.swift
//  HydroBarCore
//
//  « La semaine dernière », « avant-hier », « quel jour je bois le moins » :
//  l'app n'a pas ces chiffres. Le modèle prendrait le plus proche, exact mais
//  à côté : aucun chiffre ne lui est alors proposé.
//

enum UnavailablePeriod {
    /// Dans la langue de l'app et en anglais. Dans le doute, oui : une fiche
    /// ou rien vaut mieux que le mauvais chiffre.
    static func isAsked(in text: AssistantText) -> Bool {
        [words[text.language], words["en"]].compactMap { $0 }.contains { rules in
            rules.contains { rule in rule.components(separatedBy: " + ").allSatisfy(text.containsAny) }
        }
    }

    /// Des durées autres que 7 jours.
    private static let numbers = "2|3|4|5|6|10|12|14|15|20|21|28|30|31|60|90|100|180|365"

    /// Jamais affichés. Une règle par ligne : « a|b + c|d », un mot de chaque groupe.
    static let words: [String: [String]] = [
        "en": [
            "last week|previous week|week before|week ago|weeks|per week|a week|weekend*|month|months|monthly|year|years|yearly|before yesterday|days ago"
                + "|tomorrow",
            "monday*|tuesday*|wednesday*|thursday*|friday*|saturday*|sunday*|weekday*",
            "january|february|april|june|july|august|september|october|november|december|in march|in may|last march|last may",
            "which day|which days|what day do|what day did|what day of|on what day|best day|worst day|the least|all time|since",
            "this morning|this afternoon|this evening|tonight|last night|yesterday morning|yesterday afternoon|yesterday evening",
            "\(numbers)|two|three|ten|fourteen|fifteen|thirty|ninety + days",
        ],
        // « ans » seul est aussi dans « dans », dont l'apostrophe oubliée se lit « d'ans ».
        "fr": [
            "semaine dernière|semaine passée|semaine précédente|semaine d'avant|autre semaine|il y a une semaine|semaines|par semaine|week-end*|weekend*",
            "mois|mensuel*|un an|par an|l'an|année|années|annuel*|avant-hier|l'autre jour|il y a 7 jours|il y a sept jours|demain|depuis",
            "lundi*|mardi*|mercredi*|jeudi*|vendredi*|samedi*|dimanche*",
            "janvier|février|avril|juin|juillet|août|septembre|octobre|novembre|décembre|en mars|en mai",
            "quel jour|quels jours|le jour où|les jours où|meilleur jour|pire jour|le moins",
            "ce matin|cet après-midi|cet aprèm|ce midi|ce soir|cette nuit|hier matin|hier midi|hier après-midi|hier soir",
            "\(numbers)|deux|trois|dix|quinze|trente + jours",
        ],
        "de": [
            "letzte Woche|letzter Woche|vorige Woche|voriger Woche|vergangene Woche|vergangener Woche|vor einer Woche|Wochen|pro Woche|Wochenende*",
            "Monat*|Jahr*|vorgestern|morgen früh|seit|vor 7 Tagen|vor sieben Tagen",
            "Montag*|Dienstag*|Mittwoch*|Donnerstag*|Freitag*|Samstag*|Sonnabend*|Sonntag*|Wochentag*",
            "Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember",
            "welchem Tag|welcher Tag|welchen Tagen|bester Tag|schlechtester Tag|am wenigsten",
            "heute Morgen|heute früh|heute Mittag|heute Nachmittag|heute Abend|heute Nacht|gestern Morgen|gestern Mittag|gestern Nachmittag|gestern Abend",
            "\(numbers)|zwei|drei|zehn|vierzehn|dreißig + Tage|Tagen",
        ],
        "es": [
            "semana pasada|semana anterior|hace una semana|semanas|por semana|a la semana|fin de semana|fines de semana",
            "mes|meses|mensual*|año|años|anual*|anteayer|antier|antes de ayer|desde|hace 7 días|hace siete días",
            "lunes|martes|miércoles|jueves|viernes|sábado*|domingo*",
            "enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|octubre|noviembre|diciembre",
            "qué día|qué días|cuál día|mejor día|peor día|el que menos",
            "esta mañana|esta tarde|esta noche|anoche|ayer por la mañana|ayer por la tarde|ayer por la noche|mañana",
            "\(numbers)|dos|tres|diez|quince|treinta + días",
        ],
        "it": [
            "settimana scorsa|scorsa settimana|settimana passata|settimana precedente|settimana fa|settimane|a settimana|alla settimana|weekend|fine settimana",
            "mese|mesi|mensil*|quest'anno|un anno|anno scorso|scorso anno|all'anno|dell'anno|annual*|l'altro ieri|altroieri|avantieri|domani|da quando"
                + "|giorni fa",
            "lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica",
            "gennaio|febbraio|marzo|aprile|maggio|giugno|luglio|agosto|settembre|ottobre|novembre|dicembre",
            "che giorno|quale giorno|quali giorni|giorno migliore|miglior giorno|giorno peggiore",
            "stamattina|stamani|questa mattina|questo pomeriggio|stasera|questa sera|stanotte|ieri mattina|ieri pomeriggio|ieri sera|ieri notte",
            "\(numbers)|due|tre|dieci|quindici|trenta + giorni",
        ],
        "ja": [
            "先週|前の週|先々週|週間前|二週間|2週間|3週間|週末|今月|先月|ヶ月|か月|カ月|月間|毎月|今年|去年|昨年|年間|一昨日|おととい|おとつい|日前|明日|以来",
            "月曜|火曜|水曜|木曜|金曜|土曜|日曜|曜日|何曜",
            "一番多い日|一番少ない日|どの日",
            "今朝|今晩|今夜|昨夜|昨晩|ゆうべ|朝|昼|夕方|夜",
            "10日間|14日間|30日間|10日|14日|30日|三十日|十日間",
        ],
        "nl": [
            "vorige week|afgelopen week|week geleden|dagen geleden|weken|per week|weekend*|maand|maanden|maandelijks|jaar|jaren|jaarlijks|eergisteren|morgen"
                + "|sinds",
            "maandag*|dinsdag*|woensdag*|donderdag*|vrijdag*|zaterdag*|zondag*",
            "januari|februari|maart|april|mei|juni|juli|augustus|september|oktober|november|december",
            "welke dag|welke dagen|welke weekdag|beste dag|slechtste dag|het minst|het minste",
            "vanochtend|vanmorgen|vanmiddag|vanavond|vannacht|gisterochtend|gistermorgen|gistermiddag|gisteravond",
            "\(numbers)|twee|drie|tien|veertien|dertig + dagen",
        ],
        "pt": [
            "semana passada|semana anterior|última semana|semana atrás|semanas|por semana|fim de semana|fins de semana",
            "mês|meses|mensal|mensais|ano|anos|anual|anteontem|antes de ontem|amanhã|desde|dias atrás|há 7 dias|há sete dias",
            "segunda|segunda-feira|terça|terça-feira|quarta|quarta-feira|quinta|quinta-feira|sexta|sexta-feira|sábado*|domingo*",
            "janeiro|fevereiro|março|abril|maio|junho|julho|agosto|setembro|outubro|novembro|dezembro",
            "que dia|qual dia|quais dias|que dias|melhor dia|pior dia",
            "esta manhã|hoje de manhã|de manhã|esta tarde|hoje à tarde|esta noite|hoje à noite|ontem à noite|ontem à tarde|noite passada",
            "\(numbers)|dois|três|dez|quinze|trinta + dias",
        ],
        "zh-Hans": [
            "上周|上个星期|上星期|上礼拜|两周|几周|周末|月|今年|去年|前年|全年|一年|前天|天前|明天|以来",
            "周一|周二|周三|周四|周五|周六|周日|周天|星期一|星期二|星期三|星期四|星期五|星期六|星期天|星期日|礼拜一|礼拜二|礼拜三|礼拜四|礼拜五|礼拜六|礼拜天",
            "星期几|周几|礼拜几|哪一天|哪天",
            "早上|上午|中午|下午|傍晚|晚上|今晚|昨晚|夜里",
            "10天|14天|30天|十天|三十天|两天|三天",
        ],
    ]
}

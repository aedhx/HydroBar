//
//  DrinkLexicon+Activities.swift
//  HydroBarCore
//
//  « Après le sport, un verre d'eau » : les activités courantes sont connues
//  avec leur « après » ou leur « avant ». Seules, elles restent des mots
//  inconnus : « après le sport reste 50 cl » n'est toujours pas une saisie.
//

extension DrinkLexicon {
    /// « après le » × « sport », dans l'ordre de la langue.
    static func activities(_ language: String) -> [String] {
        guard let (links, names) = activityWords[language] else { return [] }
        let isAfter = language == "ja" || language == "zh-Hans"
        return names.split(separator: "|").flatMap { name in
            links.split(separator: "|").map { isAfter ? "\(name)\($0)" : "\($0) \(name)" }
        }
    }

    private static let activityWords: [String: (links: String, names: String)] = [
        "fr": ("après|après le|après la|après l'|après ma|après mon|après une|après un|avant|avant le|avant la|avant l'|avant ma|avant mon", """
            sport|gym|gymnastique|salle|salle de sport|course|course à pied|footing|jogging|séance|séance de sport|séance de gym|séance de yoga\
            |séance de muscu|muscu|musculation|entraînement|yoga|pilates|natation|piscine|vélo|marche|rando|randonnée|balade|match|tennis|foot\
            |fitness|danse|douche|sieste
            """),
        "en": ("after|after the|after my|after a|before|before the|before my|before a", """
            gym|gym session|workout|working out|run|running|jog|walk|yoga|yoga class|class|session|training|training session|practice|exercise\
            |exercising|lifting|swim|swimming|ride|bike ride|cycling|hike|match|game|tennis|soccer|football|basketball|pilates|sport|sports|shower|nap
            """),
        "de": ("nach|nach dem|nach der|nach meinem|nach meiner|vor dem|vor der|vor meinem|vor meiner", """
            sport|training|krafttraining|trainingseinheit|einheit|workout|laufen|lauf|joggen|yoga|pilates|fitness|fitnessstudio|studio|gym|schwimmen\
            |radfahren|spaziergang|wanderung|wandern|tanzen|spiel|dusche|duschen
            """),
        "es": ("después de|después del|después de la|después de mi|luego de|tras|tras el|tras la|antes de|antes del|antes de la|antes de mi", """
            deporte|hacer deporte|ejercicio|hacer ejercicio|gimnasio|gym|correr|carrera|entrenar|entreno|entrenamiento|sesión|clase|clase de yoga|yoga\
            |pilates|nadar|natación|piscina|caminar|caminata|paseo|partido|pádel|bici|ducha|ducharme|siesta
            """),
        "it": ("dopo|dopo il|dopo la|dopo lo|dopo l'|dopo un|dopo una|dopo la mia|dopo il mio|prima di|prima del|prima della|prima dell'|prima dello", """
            sport|palestra|corsa|correre|jogging|allenamento|allenarmi|seduta|sessione|ginnastica|yoga|lezione di yoga|pilates|nuoto|piscina\
            |camminata|passeggiata|escursione|partita|bici|doccia
            """),
        "nl": ("na|na het|na de|na mijn|na een|voor het|voor de|voor mijn", """
            sport|sporten|sportschool|gym|fitness|training|trainen|workout|hardlopen|rennen|sessie|les|yoga|yogales|pilates|zwemmen|fietsen|wandelen\
            |wandeling|wedstrijd|douche|douchen
            """),
        "pt": ("após|após o|após a|depois de|depois do|depois da|depois do meu|depois da minha|antes de|antes do|antes da", """
            esporte|desporto|exercício|academia|ginásio|treino|treinar|malhar|corrida|correr|sessão|aula|aula de yoga|yoga|ioga|pilates|natação|nadar\
            |piscina|caminhada|caminhar|pedalar|jogo|futebol|banho
            """),
        "ja": ("の後に|の後で|の後|のあとに|のあとで|のあと|後に|後|あとに|の前に|前に", """
            スポーツ|ジム|運動|トレーニング|筋トレ|ランニング|ジョギング|マラソン|ウォーキング|散歩|ヨガ|ピラティス|水泳|プール|サイクリング|サッカー|テニス\
            |試合|練習|部活|レッスン|セッション|シャワー|お風呂|昼寝
            """),
        "zh-Hans": ("后|以后|之后|完|完后|完以后|完之后|前|之前|以前", """
            运动|做运动|健身|健身房|锻炼|训练|跑步|跑完步|瑜伽|做瑜伽|普拉提|游泳|散步|骑车|爬山|徒步|打球|踢球|比赛|上课|洗澡|午睡
            """),
    ]

    /// « Bottles », « bottiglie ». Faux pour les mots invariables et pour les langues qui comptent au singulier.
    func isPlural(_ word: String) -> Bool {
        guard word.count > 3, !["thermos", "caffe", "caffè", "latte"].contains(word), !isSingular(word) else { return false }
        switch language {
        case "fr", "es", "pt", "en": return word.hasSuffix("s")
        case "it": return word.hasSuffix("i") || word.hasSuffix("e")
        default: return false
        }
    }

    /// En « e », comme les pluriels « tazze » et « bottiglie ».
    private static let italianSingulars: Set<String> = ["bicchiere", "bichiere", "bicchierone", "bottiglione", "boccale", "calice"]

    /// « Litre » mais pas « litres », « botella » mais pas « botellas ». Faux
    /// quand la langue ne le dit pas (« liter », « l ») ou n'en a pas besoin.
    func isSingular(_ word: String) -> Bool {
        guard word.count > 3 || ["bol", "mug", "cup", "can", "jug", "pot", "sip"].contains(word) else { return false }
        switch language {
        case "fr", "es", "pt": return !word.hasSuffix("s")
        case "en": return !word.hasSuffix("s") || word.hasSuffix("glass")
        case "it": return word.hasSuffix("o") || word.hasSuffix("a") || Self.italianSingulars.contains(word)
        default: return false
        }
    }
}

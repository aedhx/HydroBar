//
//  AnswerLexicon+Words.swift
//  HydroBarCore
//
//  Les listes du contrôle dans les 9 langues. Jamais affichées : une maladie
//  n'y est nommée que pour refuser la phrase qui la cite.
//

extension AnswerLexicon {
    static let words: [String: Words] = [
        "en": englishWords, "fr": french, "de": german, "es": spanish, "it": italian, "ja": japanese, "nl": dutch, "pt": portuguese, "zh-Hans": chinese,
    ]

    static let englishWords = Words(
        numbers: ["zero": 0, "twice": 2, "thrice": 3], articles: "a|an|one",
        units: [
            .milliliter: "milliliter|milliliters|millilitre|millilitres", .centiliter: "centiliter|centiliters|centilitre|centilitres",
            .deciliter: "deciliter|deciliters|decilitre|decilitres", .liter: "liter|liters|litre|litres", .ounce: "ounce|ounces|fluid ounce|fluid ounces",
            .pint: "pint|pints", .glass: "glass|glasses", .cup: "cup|cups|mug|mugs", .bottle: "bottle|bottles", .milligram: "milligram|milligrams",
            .gram: "gram|grams", .kilogram: "kilo|kilos|kilogram|kilograms", .percent: "percent|per cent", .times: "times", .minute: "minute|minutes",
            .hour: "hour|hours", .day: "day|days", .week: "week|weeks", .month: "month|months", .year: "year|years",
        ],
        vague: "half|halves|double*|doubling|triple*|quarter*|third|thirds|dozen*|couple|gallon*", scales: "hundred*|thousand*|million*|billion*",
        decimalPoint: "point|comma", ranges: "to|or|and", hourly: "per hour|an hour|every hour|each hour|hourly|in one hour",
        frequency: "per day|a day|every|each|daily|per week|a week", today: "today", yesterday: "yesterday", average: "average*",
        weekdays: "sunday* monday* tuesday* wednesday* thursday* friday* saturday*",
        refusals: """
            i don't know|i do not know|i'm not sure|i am not sure|sorry|i can't|i cannot|i can not|unable to|as an ai|language model|the notes|your notes\
            |these notes|no information|not enough information|i don't have|i do not have
            """,
        forbidden: """
            catch up|catching up|make up for|behind|you must|you have to|you should|you need to|you ought|cure|cures|curing|heal|heals|prevent*|protect*\
            |treats|guarantee*|as much as you want|as much as you like|unlimited|completely safe|perfectly safe|totally safe|no risk|risk free\
            |diabet*|cancer*|infection*|kidney stone*|migraine*|obes*|hypertension|high blood pressure|disease*|illness*|cystitis|epilep*|asthma*
            """)

    private static let french = Words(
        numbers: ["zéro": 0], articles: "un|une",
        units: [
            .milliliter: "millilitre|millilitres", .centiliter: "centilitre|centilitres", .deciliter: "décilitre|décilitres", .liter: "litre|litres",
            .ounce: "once|onces", .pint: "pinte|pintes", .glass: "verre|verres", .cup: "tasse|tasses", .bottle: "bouteille|bouteilles",
            .milligram: "milligramme|milligrammes", .gram: "gramme|grammes", .kilogram: "kilo|kilos|kilogramme|kilogrammes", .percent: "pour cent|pourcent",
            .times: "fois", .minute: "minute|minutes", .hour: "heure|heures", .day: "jour|jours|journées", .week: "semaine|semaines",
            .month: "mois", .year: "an|ans|année|années",
        ],
        vague: "moitié|demi*|double*|doubler|triple*|quart|quarts|tiers|huitaine|dizaine*|douzaine*|quinzaine*|vingtaine*|trentaine*|centaine*|gallon*",
        scales: "cent|cents|mille|millier*|million*|milliard*", decimalPoint: "virgule|point", ranges: "à|ou|et",
        hourly: "par heure|à l'heure|de l'heure|chaque heure|toutes les heures|en une heure",
        frequency: "par jour|par semaine|par repas|chaque|toutes les|tous les|quotidien*",
        today: "aujourd'hui", yesterday: "hier", average: "moyenne|moyennes",
        weekdays: "dimanche* lundi* mardi* mercredi* jeudi* vendredi* samedi*",
        refusals: """
            je ne sais pas|je sais pas|je ne peux pas|je ne suis pas|désolé|désolée|en tant qu'ia|en tant que|intelligence artificielle|modèle de langage\
            |les notes|mes notes|vos notes|ces notes|pas d'information|pas d'informations|je n'ai pas
            """,
        forbidden: """
            rattrap*|en retard|faut|faudra|faudrait|vous devez|vous devriez|vous devrez|tu dois|tu devrais|on doit|guéri*|soigne|soignent|soigner|prévien*\
            |préveni*|protège|protègent|protéger|garanti*|sans danger|sans risque*|sans limite*|autant que vous voulez|autant que vous le souhaitez\
            |autant que tu veux|à volonté|diabète|diabétique*|cancer*|infection*|calcul rénal|calculs rénaux|migraine*|obès*|obésité|hypertension\
            |une maladie|la maladie|maladies|cystite*|épilep*|asthm*
            """)

    private static let german = Words(
        numbers: ["null": 0, "beide": 2, "beiden": 2], articles: "ein|eine|einen|einem|einer|eines|eins",
        units: [
            .milliliter: "Milliliter|Millilitern", .centiliter: "Zentiliter|Zentilitern", .deciliter: "Deziliter|Dezilitern", .liter: "Liter|Litern",
            .ounce: "Unze|Unzen", .pint: "Pint|Pints", .glass: "Glas|Gläser|Gläsern", .cup: "Tasse|Tassen|Becher", .bottle: "Flasche|Flaschen",
            .milligram: "Milligramm", .gram: "Gramm", .kilogram: "Kilo|Kilos|Kilogramm", .percent: "Prozent", .times: "Mal", .minute: "Minute|Minuten",
            .hour: "Stunde|Stunden", .day: "Tag|Tage|Tagen", .week: "Woche|Wochen", .month: "Monat|Monate|Monaten", .year: "Jahr|Jahre|Jahren",
        ],
        vague: """
            Hälfte|halb*|doppelt*|verdoppel*|verdreifach*|Viertel*|Drittel*|Dreiviertel*|Dutzend*|hunderte*|tausende*|anderthalb*|eineinhalb*|zweieinhalb*
            """,
        scales: "hundert|tausend|Million*|Milliarde*", decimalPoint: "Komma|Punkt", ranges: "bis|oder|und",
        hourly: "pro Stunde|je Stunde|die Stunde|in der Stunde|jede Stunde|stündlich", frequency: "am Tag|pro Tag|pro Woche|jeden|jede|jedem|täglich",
        today: "heute", yesterday: "gestern", average: "Durchschnitt*|im Schnitt",
        weekdays: "sonntag* montag* dienstag* mittwoch* donnerstag* freitag* samstag*|sonnabend*",
        refusals: """
            ich weiß nicht|ich weiß es nicht|weiß ich nicht|ich weiß das nicht|tut mir leid|leider|nicht beantworten|ich kann nicht|ich kann dir nicht|als KI\
            |künstliche|Sprachmodell|Notizen|keine Information*|ich habe keine
            """,
        forbidden: """
            aufhol*|aufzuholen|nachhol*|nachzuholen|im Rückstand|liegst zurück|hinterher|du musst|Sie müssen|man muss|du solltest|Sie sollten|du sollst|heilt\
            |heilen|heilsam*|verhinder*|vorbeug*|beugt|schützt|schützen|garantier*|unbegrenzt|so viel du willst|so viel du möchtest|ohne Risiko\
            |völlig sicher|Diabet*|Krebs*|Infektion*|Nierenstein*|Migräne*|Adiposit*|Bluthochdruck|Krankheit*|Blasenentzünd*|Epilep*|Asthma*
            """)

    private static let spanish = Words(
        numbers: ["ambos": 2], articles: "un|una|uno",
        units: [
            .milliliter: "mililitro|mililitros", .centiliter: "centilitro|centilitros", .deciliter: "decilitro|decilitros", .liter: "litro|litros",
            .ounce: "onza|onzas", .pint: "pinta|pintas", .glass: "vaso|vasos", .cup: "taza|tazas", .bottle: "botella|botellas",
            .milligram: "miligramo|miligramos", .gram: "gramo|gramos", .kilogram: "kilo|kilos|kilogramo|kilogramos", .percent: "por ciento", .times: "veces",
            .minute: "minuto|minutos", .hour: "hora|horas", .day: "día|días", .week: "semana|semanas", .month: "mes|meses", .year: "año|años",
        ],
        vague: "mitad|medio|medios|doble*|duplic*|triple*|triplic*|cuarto|cuartos|tercio*|docena*|decena*|quincena|centenar*",
        scales: "cien|mil|miles|millar*|millon*",
        decimalPoint: "coma|punto", ranges: "a|o|y", hourly: "por hora|a la hora|cada hora",
        frequency: "al día|por día|por semana|cada|todos los|todas las|diario*",
        today: "hoy", yesterday: "ayer", average: "media|promedio", weekdays: "domingo* lunes martes miercoles jueves viernes sabado*",
        refusals: """
            no lo sé|yo no sé|lo siento|perdón|no puedo|como IA|inteligencia artificial|modelo de lenguaje|las notas|tus notas|no tengo información\
            |no tengo datos
            """,
        forbidden: """
            recuper*|ponerte al día|con retraso|debes|deberías|debe beber|tienes que|tiene que|hay que|cura|curan|curar|previene*|prevenir|protege*|garantiz*\
            |sin riesgo*|sin límite*|todo lo que quieras|totalmente seguro|diabet*|cáncer*|infecci*|cálculo renal|cálculos renales|migrañ*|obes*|hipertensión\
            |enfermedad*|cistitis|epilep*|asma
            """)

    private static let italian = Words(
        numbers: ["entrambi": 2], articles: "un|una|uno",
        units: [
            .milliliter: "millilitro|millilitri", .centiliter: "centilitro|centilitri", .deciliter: "decilitro|decilitri", .liter: "litro|litri",
            .ounce: "oncia|once", .pint: "pinta|pinte", .glass: "bicchiere|bicchieri", .cup: "tazza|tazze|tazzina|tazzine", .bottle: "bottiglia|bottiglie",
            .milligram: "milligrammo|milligrammi", .gram: "grammo|grammi", .kilogram: "chilo|chili|chilogrammo|chilogrammi", .percent: "per cento|percento",
            .times: "volte", .minute: "minuto|minuti", .hour: "ora|ore", .day: "giorno|giorni", .week: "settimana|settimane", .month: "mese|mesi",
            .year: "anno|anni",
        ],
        vague: "metà|mezzo|mezza|doppio|doppia|raddoppi*|triplo|tripla|quarto|quarti|terzo|terzi|dozzin*|decina|decine|quindicina|ventina|centinai*",
        scales: "cento|mille|mila|migliai*|milion*|miliard*", decimalPoint: "virgola|punto", ranges: "a|o|e",
        hourly: "all'ora|per ora|ogni ora|l'ora|in un'ora", frequency: "al giorno|a settimana|ogni|tutti i|quotidian*", today: "oggi", yesterday: "ieri",
        average: "media|mediamente",
        weekdays: "domenic* luned* marted* mercoled* gioved* venerd* sabat*",
        refusals: """
            non lo so|non so|mi dispiace|spiacente|non posso|come IA|intelligenza artificiale|modello linguistico|le note|tue note|non ho informazioni\
            |non ho dati
            """,
        forbidden: """
            recuper*|in ritardo|devi|dovresti|deve bere|bisogna|occorre|guari*|cura|curano|curare|previen*|prevengono|prevenire|protegg*|garantit*|garantisc*\
            |senza rischi*|senza limit*|quanto vuoi|quanta ne vuoi|del tutto sicuro|diabet*|cancro|infezion*|calcoli|emicrani*|obes*|ipertension*|malatti*\
            |cistite|epiless*|asma
            """)

    private static let japanese = Words(
        units: [
            .milliliter: "ミリリットル|ミリ|cc", .centiliter: "センチリットル", .deciliter: "デシリットル", .liter: "リットル", .glass: "杯", .bottle: "本",
            .milligram: "ミリグラム", .gram: "グラム", .kilogram: "キログラム|キロ", .percent: "パーセント", .times: "回|倍|度", .minute: "分|分間",
            .hour: "時間|時", .day: "日|日間", .week: "週|週間", .month: "か月|ヶ月|カ月|ヵ月|ヶ月間|か月間", .year: "年|年間",
        ],
        vague: "半分|半|倍|ダース|何十|ふたつ|みっつ|よっつ|いつつ|ふたり", ranges: "から|か|と|や",
        hourly: "1時間に|1時間あたり|1時間ごと|一時間に|一時間あたり|一時間ごと|毎時", frequency: "1日に|一日に|毎日|毎|ごとに|おきに", today: "今日", yesterday: "昨日", average: "平均",
        weekdays: "日曜 月曜 火曜 水曜 木曜 金曜 土曜", innocent: "十分|万一|三日坊主|二度と|第一|唯一|一昨日",
        refusals: "わかりません|分かりません|わからない|申し訳|すみません|ごめん|お答えでき|答えられ|回答でき|aiとして|言語モデル|メモに|情報がありません|情報はありません",
        forbidden: """
            取り戻|挽回|遅れ|なければな|なくてはな|ないといけ|べきで|べきだ|べき。|治す|治し|治り|治る|治療|防ぐ|防ぎ|防げ|予防|保証|いくらでも|好きなだけ|病気|糖尿|癌|感染|結石|片頭痛\
            |肥満|高血圧|膀胱炎|てんかん|喘息
            """)

    private static let dutch = Words(
        numbers: ["beide": 2], articles: "een",
        units: [
            .milliliter: "milliliter|milliliters", .centiliter: "centiliter|centiliters", .deciliter: "deciliter|deciliters", .liter: "liter|liters",
            .ounce: "ounce|ounces", .pint: "pint|pints", .glass: "glas|glazen|glaasje|glaasjes", .cup: "kop|koppen|kopje|kopjes",
            .bottle: "fles|flessen|flesje|flesjes", .milligram: "milligram", .gram: "gram", .kilogram: "kilo|kilogram", .percent: "procent",
            .times: "keer|maal", .minute: "minuut|minuten", .hour: "uur|uren", .day: "dag|dagen", .week: "week|weken", .month: "maand|maanden",
            .year: "jaar|jaren",
        ],
        vague: "helft|half|halve|dubbel*|verdubbel*|kwart*|derde|dozijn*|tiental*|honderden|duizenden|anderhal*|tweeënhalf|driekwart",
        scales: "honderd|duizend|miljoen*|miljard*", decimalPoint: "komma|punt", ranges: "tot|of|en",
        hourly: "per uur|elk uur|ieder uur|in een uur", frequency: "per dag|op een dag|per week|elke|elk|iedere|ieder|dagelijks*", today: "vandaag",
        yesterday: "gisteren", average: "gemiddeld*",
        weekdays: "zondag* maandag* dinsdag* woensdag* donderdag* vrijdag* zaterdag*",
        refusals: """
            ik weet het niet|ik weet niet|weet ik niet|het spijt me|sorry|helaas|ik kan niet|kan ik niet|ik kan je niet|als AI|taalmodel|de notities\
            |je notities|geen informatie|ik heb geen
            """,
        forbidden: """
            inhal*|in te halen|achterstand|je moet|u moet|je zou moeten|je hoort te|genees*|genezen|voorkom*|bescherm*|garande*|zonder risico|zoveel je wilt\
            |onbeperkt|helemaal veilig|diabet*|kanker*|infectie*|nierste*|migraine*|obes*|hoge bloeddruk|ziekte*|blaasontsteking*|epilep*|astma*
            """)

    private static let portuguese = Words(
        numbers: ["ambos": 2], articles: "um|uma",
        units: [
            .milliliter: "mililitro|mililitros", .centiliter: "centilitro|centilitros", .deciliter: "decilitro|decilitros", .liter: "litro|litros",
            .ounce: "onça|onças", .pint: "pinta|pintas", .glass: "copo|copos", .cup: "xícara|xícaras|chávena|chávenas", .bottle: "garrafa|garrafas",
            .milligram: "miligrama|miligramas", .gram: "grama|gramas", .kilogram: "quilo|quilos|quilograma|quilogramas", .percent: "por cento", .times: "vezes",
            .minute: "minuto|minutos", .hour: "hora|horas", .day: "dia|dias", .week: "semana|semanas", .month: "mês|meses", .year: "ano|anos",
        ],
        vague: "metade|meio|meia|dobro|dobrar|duplic*|triplo|triplic*|quarto|quartos|terço|terços|dúzia*|dezena*|centena*",
        scales: "cem|mil|milhar*|milhão|milhões|bilh*",
        decimalPoint: "vírgula|ponto", ranges: "a|ou|e", hourly: "por hora|a cada hora|cada hora",
        frequency: "por dia|ao dia|por semana|cada|todos os|todas as|diári*",
        today: "hoje", yesterday: "ontem", average: "média|médias", weekdays: "domingo* segunda* terça* quarta* quinta* sexta* sábado*",
        refusals: """
            não sei|desculp*|sinto muito|lamento|não posso|não consigo|como IA|inteligência artificial|modelo de linguagem|as notas|suas notas\
            |não tenho
            """,
        forbidden: """
            recuper*|atrasad*|você deve|você deveria|você precisa|você tem que|tem de|tem que|tens de|deves|é preciso|cura|curam|curar|previne*|prevenir\
            |protege*|garant*|sem risco*|sem limite*|quanto quiser|à vontade|totalmente seguro|diabet*|câncer|cancro|infecç*|pedra nos rins|cálculo renal\
            |enxaqueca*|obes*|hipertensão|pressão alta|doença*|cistite|epilep*|asma
            """)

    private static let chinese = Words(
        units: [
            .milliliter: "毫升", .centiliter: "厘升", .deciliter: "分升", .liter: "升|公升", .glass: "杯", .cup: "碗", .bottle: "瓶", .milligram: "毫克", .gram: "克",
            .kilogram: "公斤|千克", .times: "次|倍", .minute: "分钟|分", .hour: "小时|个小时|点|点钟", .day: "天|日", .week: "周|个星期|星期", .month: "个月", .year: "年|岁",
        ],
        vague: "半|倍|几十|几百|上百|成百|翻番", ranges: "到|至|或|和",
        hourly: "每小时|每个小时|一小时|一个小时|1小时|1个小时", frequency: "每天|每日|每|一天", today: "今天|今日", yesterday: "昨天|昨日", average: "平均|日均",
        weekdays: "星期日|星期天|周日|礼拜天 星期一|礼拜一 星期二|周二|礼拜二 星期三|周三|礼拜三 星期四|周四|礼拜四 星期五|周五|礼拜五 星期六|周六|礼拜六",
        innocent: "十分|一点|万一|千万|三餐|四季|第一|统一|每周一次|百分点",
        refusals: "不知道|我不清楚|抱歉|对不起|无法回答|无法提供|不能回答|作为ai|人工智能|语言模型|笔记|没有相关信息|没有信息",
        forbidden: """
            补回|追回|追上|落后|必须|应该|应当|一定要|治病|治好|治疗|治愈|能治|预防|防止|防治|随便喝|想喝多少就喝多少|完全安全|没有风险|糖尿|癌|感染|结石|偏头痛|肥胖|高血压|疾病|膀胱炎|癫痫\
            |哮喘
            """)
}

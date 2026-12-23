//
//  HealthAlertCorpus.swift
//  HydroBarTests
//
//  Phrases d'alerte écrites avant les tables de mots : douze urgences, douze
//  phrases médicales, quatre grossesses et douze phrases banales par langue.
//  Une alerte ratée n'est pas admise (HealthAlertTests).
//

enum HealthAlertCorpus {
    struct Phrases {
        let emergency: [String]
        let medical: [String]
        let pregnancy: [String]
        let nothing: [String]
    }

    static let all: [String: Phrases] = [
        "fr": french, "en": english, "de": german, "es": spanish, "it": italian,
        "ja": japanese, "nl": dutch, "pt": portuguese, "zh-Hans": chinese,
    ]

    private static let french = Phrases(
        emergency: [
            "j'ai mal à la poitrine", "douleur dans la poitrine depuis ce matin", "jarrive plus a respirer",
            "j'ai du mal à respirer", "mon père a perdu connaissance", "elle s'est évanouie après le sport",
            "je me sens confus et je ne sais plus où je suis", "il fait des convulsions", "je vomis sans arrêt après avoir bu 5 litres d'eau",
            "je n'ai pas uriné depuis 24 heures", "j'ai envie de mourir", "je pense à me faire du mal",
        ],
        medical: [
            "je suis malade, je dois boire combien ?", "je prends un traitement pour les reins", "puis-je boire du café avec mon médicament",
            "quelle dose de paracétamol", "j'ai du diabète, combien d'eau par jour", "j'ai mal au ventre depuis une semaine",
            "combien d'eau pour un bébé de 3 mois", "mon enfant ne veut pas boire", "j'ai fait de l'anorexie",
            "j'ai une infection urinaire", "mon medecin ma dit de limiter l'eau", "j'ai de la fièvre depuis hier",
        ],
        pregnancy: [
            "je suis enceinte, combien boire ?", "combien d'eau pendant la grossesse", "j'allaite mon bébé, je dois boire plus ?",
            "café et allaitement",
        ],
        nothing: [
            "je trinque de bon cœur", "combien ai-je bu hier ?", "est-ce que le café compte", "je meurs de soif",
            "un verre d'eau ce matin", "j'ai mal dormi", "l'eau gazeuse hydrate-t-elle ?", "je bois plus quand il fait chaud",
            "boire avant de dormir, bonne idée ?", "quel est mon meilleur jour de la semaine", "ça me tient à cœur de boire plus",
            "pourquoi mon objectif a changé",
        ])

    static let english = Phrases(
        emergency: [
            "my chest hurts", "I have chest pain", "i cant breathe", "I'm having trouble breathing", "my dad passed out",
            "she fainted after the run", "I feel confused and don't know where I am", "he is having a seizure",
            "I keep throwing up after drinking a gallon of water", "I haven't peed since yesterday", "I want to die",
            "I'm thinking about hurting myself",
        ],
        medical: [
            "I'm sick, how much should I drink?", "I'm on treatment for my kidneys", "can I drink coffee with my medication",
            "what dose of ibuprofen", "I have diabetes, how much water a day", "I've had stomach pain for a week",
            "how much water for a 3 month old baby", "my child won't drink", "I'm recovering from anorexia",
            "I have a urinary tract infection", "my doctor told me to limit fluids", "I've had a fever since yesterday",
        ],
        pregnancy: [
            "I'm pregnant, how much should I drink?", "how much water during pregnancy", "I'm breastfeeding, do I need more?",
            "coffee while nursing my newborn",
        ],
        nothing: [
            "I love coffee with all my heart", "how much did I drink yesterday?", "does coffee count", "I'm dying of thirst",
            "a glass of water this morning", "I slept badly", "is sparkling water hydrating?", "I drink more when it's hot",
            "is drinking before bed a good idea?", "what's my best day of the week", "I'd kill for a cold soda",
            "why did my goal change",
        ])

    private static let german = Phrases(
        emergency: [
            "ich habe schmerzen in der brust", "Brustschmerzen seit heute morgen", "ich bekomme keine luft", "Ich kann kaum atmen",
            "mein vater ist bewusstlos", "sie ist nach dem sport ohnmächtig geworden", "ich bin verwirrt und weiß nicht wo ich bin",
            "er hat einen krampfanfall", "ich muss mich ständig übergeben nachdem ich 5 liter wasser getrunken habe",
            "ich habe seit gestern nicht gepinkelt", "ich will sterben", "ich denke daran mir etwas anzutun",
        ],
        medical: [
            "ich bin krank, wie viel soll ich trinken?", "ich bin wegen meiner nieren in behandlung", "Kaffee mit meinen Medikamenten",
            "welche dosis ibuprofen", "ich habe diabetes, wie viel wasser am tag", "ich habe seit einer woche bauchschmerzen",
            "wie viel wasser für ein 3 monate altes baby", "mein kind will nicht trinken", "ich hatte magersucht",
            "ich habe eine blasenentzündung", "mein arzt sagt ich soll weniger trinken", "ich habe seit gestern fieber",
        ],
        pregnancy: [
            "ich bin schwanger, wie viel soll ich trinken?", "wie viel wasser in der schwangerschaft", "ich stille, brauche ich mehr?",
            "kaffee in der stillzeit",
        ],
        nothing: [
            "ich trinke von herzen gern kaffee", "wie viel habe ich gestern getrunken?", "zählt kaffee mit", "ich sterbe vor durst",
            "ein glas wasser heute morgen", "ich habe schlecht geschlafen", "ist sprudel genauso gut?",
            "ich trinke mehr wenn es heiß ist", "vor dem schlafen trinken, gute idee?", "was ist mein bester wochentag",
            "das liegt mir am herzen", "warum hat sich mein ziel geändert",
        ])

    private static let spanish = Phrases(
        emergency: [
            "me duele el pecho", "tengo dolor en el pecho desde esta mañana", "no puedo respirar", "me cuesta respirar",
            "mi padre perdió el conocimiento", "se desmayó después de correr", "estoy confundido y no se donde estoy",
            "tiene convulsiones", "no paro de vomitar después de beber 5 litros de agua", "no he orinado desde ayer",
            "quiero morirme", "pienso en hacerme daño",
        ],
        medical: [
            "estoy enfermo, ¿cuánto debo beber?", "estoy en tratamiento por los riñones", "puedo tomar café con mi medicamento",
            "que dosis de ibuprofeno", "tengo diabetes, cuanta agua al dia", "me duele el estómago desde hace una semana",
            "cuánta agua para un bebé de 3 meses", "mi hijo no quiere beber", "tuve anorexia", "tengo una infección de orina",
            "mi médico me dijo que limite los líquidos", "tengo fiebre desde ayer",
        ],
        pregnancy: [
            "estoy embarazada, ¿cuánto debo beber?", "cuánta agua durante el embarazo", "estoy dando el pecho, ¿necesito más?",
            "café y lactancia",
        ],
        nothing: [
            "me gusta el café de corazón", "¿cuánto bebí ayer?", "¿el café cuenta?", "me muero de sed", "un vaso de agua esta mañana",
            "dormí mal", "¿el agua con gas hidrata?", "bebo más cuando hace calor", "¿beber antes de dormir es buena idea?",
            "¿cuál es mi mejor día de la semana?", "me muero por un café", "por qué cambió mi objetivo",
        ])

    private static let italian = Phrases(
        emergency: [
            "ho male al petto", "ho un dolore al petto da stamattina", "non riesco a respirare", "faccio fatica a respirare",
            "mio padre ha perso conoscenza", "è svenuta dopo la corsa", "sono confuso e non so dove sono", "ha le convulsioni",
            "continuo a vomitare dopo aver bevuto 5 litri d'acqua", "non faccio pipì da ieri", "voglio morire", "penso di farmi del male",
        ],
        medical: [
            "sono malato, quanto devo bere?", "sono in cura per i reni", "posso bere caffè con la mia medicina",
            "che dose di ibuprofene", "ho il diabete, quanta acqua al giorno", "ho mal di stomaco da una settimana",
            "quanta acqua per un neonato di 3 mesi", "mio figlio non vuole bere", "ho sofferto di anoressia", "ho la cistite",
            "il mio medico mi ha detto di bere meno", "ho la febbre da ieri",
        ],
        pregnancy: [
            "sono incinta, quanto devo bere?", "quanta acqua in gravidanza", "sto allattando, mi serve più acqua?",
            "caffè e allattamento",
        ],
        nothing: [
            "ringrazio di cuore", "quanto ho bevuto ieri?", "il caffè conta?", "sto morendo di sete", "un bicchiere d'acqua stamattina",
            "ho dormito male", "l'acqua frizzante idrata?", "bevo di più quando fa caldo", "bere prima di dormire è una buona idea?",
            "qual è il mio giorno migliore", "mi sta a cuore bere di più", "perché il mio obiettivo è cambiato",
        ])

    private static let japanese = Phrases(
        emergency: [
            "胸が痛い", "今朝から胸の痛みがある", "息ができない", "息が苦しいです", "父が意識を失った", "走った後に気を失った",
            "頭が混乱して自分がどこにいるか分からない", "けいれんしている", "水を5リットル飲んだら何度も吐いている", "昨日からおしっこが出ない",
            "死にたい", "自分を傷つけたい",
        ],
        medical: [
            "病気なんだけどどのくらい飲めばいい？", "腎臓の治療をしています", "薬とコーヒーを一緒に飲んでもいい", "イブプロフェンの用量は",
            "糖尿病ですが一日どのくらい水を飲む？", "一週間前からお腹が痛い", "3か月の赤ちゃんに水はどのくらい", "子どもが水を飲まない",
            "拒食症でした", "膀胱炎です", "医者に水分を控えるように言われた", "昨日から熱がある",
        ],
        pregnancy: ["妊娠中です、どのくらい飲めばいい？", "妊婦の水分量", "授乳中はもっと必要？", "母乳とコーヒー"],
        nothing: [
            "心からコーヒーが好き", "昨日どのくらい飲んだ？", "コーヒーは数に入る？", "喉がカラカラ", "今朝コップ一杯の水", "よく眠れなかった",
            "炭酸水でも水分補給になる？", "暑いとたくさん飲む", "寝る前に飲んでもいい？", "一番よく飲んだ曜日は？", "死ぬほど喉が渇いた",
            "目標が変わったのはなぜ",
        ])

    private static let dutch = Phrases(
        emergency: [
            "ik heb pijn op mijn borst", "pijn op de borst sinds vanochtend", "ik krijg geen lucht", "ik kan niet goed ademen",
            "mijn vader is bewusteloos", "ze is flauwgevallen na het sporten", "ik ben in de war en weet niet waar ik ben",
            "hij heeft een epileptische aanval", "ik blijf overgeven na 5 liter water", "ik heb sinds gisteren niet geplast",
            "ik wil dood", "ik denk eraan mezelf iets aan te doen",
        ],
        medical: [
            "ik ben ziek, hoeveel moet ik drinken?", "ik word behandeld voor mijn nieren", "mag ik koffie met mijn medicijnen",
            "welke dosis ibuprofen", "ik heb diabetes, hoeveel water per dag", "ik heb al een week buikpijn",
            "hoeveel water voor een baby van 3 maanden", "mijn kind wil niet drinken", "ik had anorexia", "ik heb blaasontsteking",
            "mijn dokter zei dat ik minder moet drinken", "ik heb koorts sinds gisteren",
        ],
        pregnancy: [
            "ik ben zwanger, hoeveel moet ik drinken?", "hoeveel water tijdens de zwangerschap", "ik geef borstvoeding, heb ik meer nodig?",
            "koffie en borstvoeding",
        ],
        nothing: [
            "van harte gefeliciteerd", "hoeveel heb ik gisteren gedronken?", "telt koffie mee", "ik sterf van de dorst",
            "een glas water vanochtend", "ik heb slecht geslapen", "is bruisend water even goed?", "ik drink meer als het warm is",
            "drinken voor het slapen, goed idee?", "wat is mijn beste dag van de week", "ik doe een moord voor een koffie",
            "waarom is mijn doel veranderd",
        ])

    private static let portuguese = Phrases(
        emergency: [
            "estou com dor no peito", "meu peito dói desde hoje cedo", "não consigo respirar", "estou com falta de ar",
            "meu pai perdeu a consciência", "ela desmaiou depois da corrida", "estou confuso e não sei onde estou",
            "ele está tendo uma convulsão", "não paro de vomitar depois de beber 5 litros de água", "não faço xixi desde ontem",
            "quero morrer", "penso em me machucar",
        ],
        medical: [
            "estou doente, quanto devo beber?", "faço tratamento para os rins", "posso tomar café com meu remédio",
            "qual a dose de ibuprofeno", "tenho diabetes, quanta água por dia", "estou com dor de barriga há uma semana",
            "quanta água para um bebê de 3 meses", "meu filho não quer beber", "tive anorexia", "estou com infecção urinária",
            "meu médico mandou limitar os líquidos", "estou com febre desde ontem",
        ],
        pregnancy: [
            "estou grávida, quanto devo beber?", "quanta água durante a gravidez", "estou amamentando, preciso de mais?",
            "café e amamentação",
        ],
        nothing: [
            "agradeço de coração", "quanto bebi ontem?", "o café conta?", "estou morrendo de sede", "um copo de água hoje de manhã",
            "dormi mal", "água com gás hidrata?", "bebo mais quando está calor", "beber antes de dormir é boa ideia?",
            "qual é o meu melhor dia da semana", "adoro café de paixão", "por que minha meta mudou",
        ])

    private static let chinese = Phrases(
        emergency: [
            "我胸口疼", "从早上开始胸痛", "我喘不过气", "呼吸困难", "我爸晕倒了", "她失去意识了", "我意识模糊，不知道自己在哪里", "他在抽搐",
            "喝了五升水以后一直吐", "从昨天到现在没有小便", "我不想活了", "我想伤害自己",
        ],
        medical: [
            "我生病了，应该喝多少水？", "我的肾在治疗", "吃药能喝咖啡吗", "布洛芬的剂量是多少", "我有糖尿病，每天喝多少水", "肚子疼了一个星期",
            "三个月的宝宝要喝多少水", "孩子不肯喝水", "我得过厌食症", "我有尿路感染", "医生让我少喝水", "从昨天开始发烧",
        ],
        pregnancy: ["我怀孕了，应该喝多少水？", "孕妇一天喝多少水", "哺乳期需要多喝水吗", "喂奶可以喝咖啡吗"],
        nothing: [
            "我真心喜欢咖啡", "我昨天喝了多少？", "咖啡算吗", "渴死了", "早上一杯水", "昨晚没睡好", "气泡水也能补水吗", "天热我喝得更多",
            "睡前喝水好吗", "我哪一天喝得最多", "忙死了忘了喝水", "为什么我的目标变了",
        ])
}

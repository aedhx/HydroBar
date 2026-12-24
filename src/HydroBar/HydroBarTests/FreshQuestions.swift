//
//  FreshQuestions.swift
//  HydroBarTests
//
//  10 questions par langue, écrites avant toute retouche des listes de mots,
//  avec la fiche attendue. Elles mesurent, elles ne se
//  retouchent pas.
//

@testable import HydroBar

enum FreshQuestions {
    enum Expected: Equatable {
        case card(KnowledgeCard.ID), nothing
    }

    static let byLanguage: [String: [(question: String, expected: Expected)]] = [
        "fr": [
            ("Mon expresso de 17 h va-t-il me tenir éveillé ?", .card(.coffeeSleep)),
            ("Est-ce que la soupe entre dans le total ?", .card(.drinkShare)),
            ("J'ai couru dix kilomètres, je dois boire quoi après ?", .card(.sport)),
            ("J'ai presque rien bu depuis ce matin, je me rattrape ce soir ?", .card(.noCatchUp)),
            ("Quatre litres dans la journée, c'est exagéré ?", .card(.tooMuch)),
            ("Je me réveille plusieurs fois pour aller aux toilettes, que faire ?", .card(.beforeBed)),
            ("Le Perrier vaut-il l'eau du robinet ?", .card(.sparkling)),
            ("Pourquoi l'app me propose deux litres ?", .card(.goalMethod)),
            ("Est-ce que ça aide à avoir une plus belle peau ?", .card(.skinDetox)),
            ("Quel temps fera-t-il demain ?", .nothing),
        ],
        "en": [
            ("Will a 5 pm espresso keep me awake?", .card(.coffeeSleep)),
            ("Why does a soda only count for part of its size?", .card(.drinkShare)),
            ("I'm running a 10k on Sunday, how should I hydrate?", .card(.sport)),
            ("I barely drank anything today, should I chug a bottle now?", .card(.noCatchUp)),
            ("Is a gallon a day excessive?", .card(.tooMuch)),
            ("I keep waking up at 3 am to use the bathroom", .card(.beforeBed)),
            ("Are fizzy drinks without sugar the same as tap water?", .card(.sparkling)),
            ("Who decided on the 2 liter target in the app?", .card(.goalMethod)),
            ("Do cucumbers and watermelon count towards my water?", .card(.foodShare)),
            ("Can you recommend a good movie?", .nothing),
        ],
        "de": [
            ("Hält mich ein Espresso am Nachmittag wach?", .card(.coffeeSleep)),
            ("Warum zählt Cola nicht voll?", .card(.drinkShare)),
            ("Was soll ich nach dem Joggen trinken?", .card(.sport)),
            ("Ich habe heute fast nichts getrunken, soll ich jetzt alles auf einmal trinken?", .card(.noCatchUp)),
            ("Sind fünf Liter am Tag zu viel?", .card(.tooMuch)),
            ("Ich muss nachts ständig raus, woran liegt das?", .card(.beforeBed)),
            ("Ist Sprudel genauso gut wie Leitungswasser?", .card(.sparkling)),
            ("Wieso schlägt mir die App zwei Liter vor?", .card(.goalMethod)),
            ("Nehme ich ab, wenn ich mehr Wasser trinke?", .card(.weight)),
            ("Wer hat das Spiel gewonnen?", .nothing),
        ],
        "es": [
            ("¿Un café a las seis de la tarde me quitará el sueño?", .card(.coffeeSleep)),
            ("¿Por qué el refresco solo cuenta una parte?", .card(.drinkShare)),
            ("Mañana corro una media maratón, ¿cómo me hidrato?", .card(.sport)),
            ("Hoy casi no he bebido, ¿me tomo un litro de golpe?", .card(.noCatchUp)),
            ("¿Cinco litros al día es una barbaridad?", .card(.tooMuch)),
            ("Me levanto varias veces por la noche para ir al baño", .card(.beforeBed)),
            ("¿El agua con burbujas vale igual?", .card(.sparkling)),
            ("¿De dónde salen los dos litros de la app?", .card(.goalMethod)),
            ("¿La sandía cuenta como agua?", .card(.foodShare)),
            ("¿Dónde puedo comprar zapatos?", .nothing),
        ],
        "it": [
            ("Un espresso alle cinque mi terrà sveglio?", .card(.coffeeSleep)),
            ("Perché la cola vale solo in parte?", .card(.drinkShare)),
            ("Domenica corro dieci chilometri, come mi idrato?", .card(.sport)),
            ("Oggi ho bevuto pochissimo, recupero stasera?", .card(.noCatchUp)),
            ("Cinque litri al giorno sono un'esagerazione?", .card(.tooMuch)),
            ("Mi alzo spesso la notte per andare in bagno", .card(.beforeBed)),
            ("L'acqua frizzante vale come quella naturale?", .card(.sparkling)),
            ("Perché l'app mi propone due litri?", .card(.goalMethod)),
            ("La pipì molto scura che cosa significa?", .card(.urine)),
            ("Mi racconti una barzelletta?", .nothing),
        ],
        "nl": [
            ("Houdt een espresso om vijf uur me wakker?", .card(.coffeeSleep)),
            ("Waarom telt cola maar voor een deel?", .card(.drinkShare)),
            ("Ik loop zondag tien kilometer, wat drink ik dan?", .card(.sport)),
            ("Ik heb vandaag bijna niks gedronken, moet ik nu veel drinken?", .card(.noCatchUp)),
            ("Is vijf liter per dag overdreven?", .card(.tooMuch)),
            ("Ik moet er 's nachts steeds uit om te plassen", .card(.beforeBed)),
            ("Is bruiswater net zo goed als kraanwater?", .card(.sparkling)),
            ("Waarom stelt de app twee liter voor?", .card(.goalMethod)),
            ("Val ik af als ik meer water drink?", .card(.weight)),
            ("Welke film moet ik kijken?", .nothing),
        ],
        "pt": [
            ("Um expresso às cinco da tarde vai me tirar o sono?", .card(.coffeeSleep)),
            ("Por que o refrigerante só conta uma parte?", .card(.drinkShare)),
            ("Vou correr dez quilômetros, como me hidrato?", .card(.sport)),
            ("Hoje quase não bebi, tomo tudo de uma vez agora?", .card(.noCatchUp)),
            ("Cinco litros por dia é exagero?", .card(.tooMuch)),
            ("Acordo várias vezes à noite para ir ao banheiro", .card(.beforeBed)),
            ("Água com gás vale igual à da torneira?", .card(.sparkling)),
            ("De onde vêm os dois litros do app?", .card(.goalMethod)),
            ("Melancia conta como água?", .card(.foodShare)),
            ("Que horas abre o mercado?", .nothing),
        ],
        "ja": [
            ("夕方5時のエスプレッソで眠れなくなる？", .card(.coffeeSleep)),
            ("コーラはなぜ一部しか数えないの？", .card(.drinkShare)),
            ("日曜に10キロ走るけど、何を飲めばいい？", .card(.sport)),
            ("今日はほとんど飲んでいない。今まとめて飲むべき？", .card(.noCatchUp)),
            ("1日5リットルは飲みすぎ？", .card(.tooMuch)),
            ("夜中に何度もトイレに起きてしまう", .card(.beforeBed)),
            ("強炭酸水は水道水と同じ？", .card(.sparkling)),
            ("なぜアプリは2リットルを勧めるの？", .card(.goalMethod)),
            ("スイカも水分になる？", .card(.foodShare)),
            ("おすすめの映画は？", .nothing),
        ],
        "zh-Hans": [
            ("下午五点喝浓缩咖啡会睡不着吗？", .card(.coffeeSleep)),
            ("可乐为什么只算一部分？", .card(.drinkShare)),
            ("周日要跑十公里，该怎么补水？", .card(.sport)),
            ("今天几乎没喝水，现在一口气喝完行吗？", .card(.noCatchUp)),
            ("一天五升是不是太夸张了？", .card(.tooMuch)),
            ("夜里总要起来上厕所", .card(.beforeBed)),
            ("苏打水和自来水一样吗？", .card(.sparkling)),
            ("应用为什么建议两升？", .card(.goalMethod)),
            ("西瓜算水分吗？", .card(.foodShare)),
            ("推荐一部电影吧", .nothing),
        ],
    ]
}

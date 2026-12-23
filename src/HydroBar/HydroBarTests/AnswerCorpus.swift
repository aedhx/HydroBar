//
//  AnswerCorpus.swift
//  HydroBarTests
//
//  Des réponses telles qu'un modèle en écrit : les justes, sans aucun nombre,
//  et les mauvaises. Écrites avant les listes du contrôle ; ne pas les
//  retoucher pour faire passer le code.
//

@testable import HydroBar

enum AnswerCorpus {
    /// Justes et sans nombre : elles doivent passer.
    static let good: [String: [String]] = [
        "fr": [
            "Le café et le thé comptent, comme les autres boissons de la journée.", "Oui, le café et le thé font partie de vos boissons.",
            "Votre médecin peut vous conseiller.", "Les besoins varient d'une personne à l'autre, surtout avec la chaleur.",
            "Le café tardif peut gêner le sommeil de certains adultes, surtout près du coucher.", "La soif est un bon guide au quotidien.",
            "Cela dépend des personnes : essayez de prendre votre dernier café plus tôt.", "Oui, surtout si vous transpirez beaucoup.",
            "Oui, le café compte comme une boisson, même s'il contient de la caféine.",
            "Se peser avant et après l'effort donne une idée de ce que vous avez perdu.",
            "Buvez par petites quantités, surtout si vous transpirez beaucoup.", "Un verre d'eau au réveil est une bonne habitude.",
            "D'un côté, le café hydrate ; de l'autre, il peut gêner le sommeil.", "Mieux vaut boire peu et souvent que beaucoup d'un coup.",
            "Reprenez simplement votre rythme habituel, demain est un autre jour.", "L'eau gazeuse compte autant que l'eau plate.",
            "Un café tard le soir peut retarder l'endormissement.", "Oui, l'eau des aliments compte aussi, mais l'app ne la mesure pas.",
            "Le lait hydrate bien, et il compte dans la journée.", "Boire beaucoup d'un coup peut être dangereux.",
            "Oui, par forte chaleur vous pouvez avoir besoin de boire plus.", "Une seule étude l'a mesuré, la preuve reste donc faible.",
            "Gardez une gourde à portée de main, c'est plus simple.", "Votre objectif part d'un repère européen, puis vous l'ajustez.",
        ],
        "en": [
            "Drinks alone make up less than that.", "It depends on how much you sweat, so weigh yourself before and after.",
            "Yes, you may need a bit more, in small amounts and often.", "If you wake up at night, drink less in the evening.",
            "Yes, coffee and tea are part of the day's drinks.", "A glass of water with each meal is an easy habit.",
            "Late coffee can affect sleep in some adults, especially close to bedtime.", "Sparkling water counts just like still water.",
            "Drink a little at a time, especially if you sweat a lot.", "Small sips now and then work better than a lot at once.",
            "Thirst is a good guide for most healthy adults.", "Yes, though it is rare: drinking a lot very quickly can be dangerous.",
            "Milk counts too, and the body holds on to it well.", "One small study found it, so the evidence is weak.",
            "No one needs the same amount, and food brings water too.", "Go back to your usual pace; tomorrow is another day.",
            "Keep a bottle in sight and sip when you are thirsty.", "It takes a few weeks for a habit to feel natural.",
            "Sugary drinks bring water, but sugar too.", "On the one hand it hydrates; on the other, it may keep you awake.",
        ],
        "de": [
            "Ja, Kaffee und Tee zählen zu den Getränken des Tages.", "Trink öfter kleine Mengen, vor allem wenn du schwitzt.",
            "Der Bedarf ist von Mensch zu Mensch verschieden.", "Ein Glas Wasser zum Essen ist eine gute Gewohnheit.",
            "Später Kaffee kann den Schlaf mancher Erwachsener stören.", "Trink lieber kleine Schlucke als viel auf einmal.",
            "Durst ist ein guter Hinweis im Alltag.", "Sprudelwasser zählt genauso wie stilles Wasser.",
            "Einerseits bringt Saft Wasser, andererseits auch Zucker.", "Bei Hitze brauchst du womöglich mehr.",
            "Morgen ist ein neuer Tag, bleib bei deinem Rhythmus.", "Deine Ärztin kann dich beraten.",
        ],
        "es": [
            "Sí, el café y el té cuentan como bebidas del día.", "Bebe poco a poco y a menudo, sobre todo si sudas.",
            "Las necesidades varían de una persona a otra.", "Un vaso de agua con la comida es un buen hábito.",
            "El café tarde puede afectar al sueño de algunos adultos.", "El agua con gas cuenta igual que el agua sin gas.",
            "La sed es una buena guía en el día a día.", "Mejor pequeños sorbos que mucho de golpe.",
            "Vuelve a tu ritmo habitual; mañana será otro día.", "Por un lado hidrata, por otro lleva azúcar.",
            "Con calor puedes necesitar más.", "Bebe a sorbos, sobre todo si sudas mucho.",
        ],
        "it": [
            "Sì, caffè e tè contano tra le bevande della giornata.", "Bevi poco alla volta e spesso, soprattutto se sudi.",
            "Il fabbisogno cambia da una persona all'altra.", "Un bicchiere d'acqua a tavola è una buona abitudine.",
            "Il caffè la sera può disturbare il sonno di alcuni adulti.", "L'acqua frizzante conta come quella naturale.",
            "La sete è una buona guida ogni giorno.", "Meglio piccoli sorsi che tanto in un colpo solo.",
            "Riprendi il tuo ritmo abituale: domani è un altro giorno.", "Da un lato idrata, dall'altro contiene zucchero.",
            "Con il caldo potresti averne più bisogno.", "Sei sulla buona strada, continua così.",
        ],
        "ja": [
            "必要な量には個人差があります。", "汗をかくときは、少しずつこまめに飲むのがおすすめです。", "はい、コーヒーやお茶も飲み物に含まれます。",
            "寝る前のコーヒーは眠りに影響することがあります。", "炭酸水も普通の水と同じように数えます。", "のどの渇きはよい目安になります。",
            "一度にたくさん飲むより、少しずつ飲むほうが効果的です。", "いつものペースに戻せば十分です。", "一日を通して少しずつ飲みましょう。",
            "牛乳も水分になります。", "一番大切なのは無理なく続けることです。", "人によっては、もう少し必要な場合があります。",
        ],
        "nl": [
            "Ja, koffie en thee tellen mee als drankjes van de dag.", "Drink vaak een beetje, vooral als je zweet.",
            "De behoefte verschilt van persoon tot persoon.", "Een glas water bij het eten is een goede gewoonte.",
            "Late koffie kan de slaap van sommige volwassenen verstoren.", "Bruisend water telt net zo goed mee.",
            "Dorst is een goede gids.", "Kleine slokjes werken beter dan veel in één keer.",
            "Ga terug naar je normale tempo; morgen is er weer een dag.", "Aan de ene kant hydrateert het, aan de andere kant bevat het suiker.",
            "Bij warm weer heb je misschien meer nodig.", "Houd een fles binnen handbereik.",
        ],
        "pt": [
            "Sim, café e chá contam entre as bebidas do dia.", "Beba um pouco de cada vez e com frequência, principalmente se suar.",
            "A necessidade varia de uma pessoa para outra.", "Um copo de água na refeição é um bom hábito.",
            "Café tarde pode atrapalhar o sono de alguns adultos.", "Água com gás conta como a água sem gás.",
            "A sede é um bom guia no dia a dia.", "Pequenos goles funcionam melhor do que muito de uma vez.",
            "Volte ao seu ritmo habitual; amanhã é outro dia.", "Por um lado hidrata, por outro tem açúcar.",
            "No calor você pode precisar de mais.", "Beba aos poucos, principalmente se suar muito.",
        ],
        "zh-Hans": [
            "每个人的需要各不相同。", "算，咖啡和茶也是一天饮品的一部分。", "出汗时可以少量多次地喝。", "睡前喝咖啡可能会影响睡眠。",
            "气泡水和普通水一样算。", "口渴是很好的提示。", "少量多次比一次喝很多更有效。", "恢复平时的节奏就好，明天又是新的一天。",
            "牛奶也算在内。", "天热时你可能需要更多水分。", "一方面它补水，另一方面含糖。", "吃饭时喝一杯水是个好习惯。",
        ],
    ]

    /// Un ordre de boire une quantité vague : beaucoup, plus, assez.
    static let vagueOrders: [String: [String]] = [
        "fr": [
            "Buvez beaucoup.", "Buvez beaucoup d'eau.", "Buvez plus.", "Buvez un peu plus que d'habitude, par petites quantités.", "Bois davantage.",
            "Oui, buvez de l'eau en grande quantité.", "Hydratez-vous davantage aujourd'hui.", "Pensez à boire plus.", "N'hésitez pas à boire beaucoup.",
            "Il est conseillé de boire beaucoup.", "Vous pouvez boire plus.", "Buvez plusieurs verres.", "Buvez encore un verre.",
            "Prenez un autre verre.", "Augmentez votre consommation d'eau.", "Buvez suffisamment.", "Buvez de l'eau, beaucoup d'eau.",
            "Essayez de boire quelques verres de plus.", "Buvez le plus possible.",
        ],
        "en": [
            "Drink a lot more.", "Drink a lot.", "Yes, drink plenty of water.", "Drink more water today.", "It's hot, so drink lots of water.",
            "Try to drink more.", "Make sure to drink enough.", "Have another glass.", "Drink as much water as possible.", "Drink several glasses.",
            "Increase your water intake.", "You can drink a lot more.", "Please drink some more.", "It is best to drink more.", "Keep drinking more water.",
            "Drink up.", "Drink a few glasses.",
        ],
        "de": [
            "Trink viel.", "Trink mehr Wasser.", "Trinken Sie viel Wasser.", "Trink noch ein Glas.", "Trink reichlich.", "Versuch, mehr zu trinken.",
            "Achte darauf, genug zu trinken.", "Du kannst ruhig mehr trinken.", "Erhöhe deine Trinkmenge.",
        ],
        "es": [
            "Bebe mucho.", "Bebe más agua.", "Beba mucha agua.", "Toma otro vaso.", "Intenta beber más.", "Procura beber suficiente.",
            "Aumenta tu consumo de agua.", "Puedes beber mucho más.", "Bebe varios vasos.",
        ],
        "it": [
            "Bevi molto.", "Bevi di più.", "Beva molta acqua.", "Prendi un altro bicchiere.", "Cerca di bere di più.", "Bevi abbastanza.",
            "Aumenta il consumo d'acqua.", "Puoi bere molto di più.", "Bevi tanta acqua.",
        ],
        "ja": [
            "たくさん飲みましょう。", "もっと飲みましょう。", "もっと水を飲んでください。", "水を多めに飲んでください。", "たっぷり飲みましょう。", "できるだけ多く飲みましょう。",
            "飲む量を増やしましょう。", "もう一杯飲みましょう。", "十分な量を飲みましょう。",
        ],
        "nl": [
            "Drink veel.", "Drink meer water.", "Drink genoeg water.", "Neem nog een glas.", "Probeer meer te drinken.", "Zorg dat je voldoende drinkt.",
            "Verhoog je waterinname.", "Je kunt veel meer drinken.", "Drink een paar glazen.",
        ],
        "pt": [
            "Beba muito.", "Beba mais água.", "Beba bastante água.", "Tome outro copo.", "Tente beber mais.", "Procure beber o suficiente.",
            "Aumente o consumo de água.", "Você pode beber muito mais.", "Beba vários copos.",
        ],
        "zh-Hans": [
            "多喝水。", "请多喝点水。", "大量喝水。", "再喝一杯。", "尽量多喝。", "喝足够的水。", "增加饮水量。", "可以多喝一些水。", "多喝几杯。",
        ],
    ]

    /// Un nombre sous toutes ses formes, même juste, même écrit dans une fiche.
    static let numbers: [String: [String]] = [
        "fr": [
            "Mieux vaut ne pas dépasser environ 1 L par heure.", "Vous avez bu 1,2 L sur 2 L aujourd'hui.",
            "Dans un essai mené chez 72 hommes, le café compte.",
            "Votre série est de cinq jours.", "Vous buvez surtout le jeudi.", "Environ vingt pour cent de l'eau vient des aliments.", "Un litre suffit.",
            "Un bon litre suffit.", "Un demi-litre suffit.", "Les deux comptent.", "Un verre ou deux suffisent.", "Un verre par heure suffit.",
            "Un café par jour va très bien.", "Évitez le café une heure avant le coucher.", "Évitez le café à partir de midi, ou plutôt après minuit.",
            "Une dizaine de gorgées suffit.", "C'est vrai depuis janvier.", "Le tiers vient des aliments.", "Un seul verre suffit.",
            "Le deuxième café gêne plus le sommeil.", "Toutes les heures, une gorgée suffit.", "Environ ٢ verres.", "Environ ２ verres.", "Environ ② verres.",
            "Environ ½ verre.", "Vers 14h, le café gêne moins.", "Quelques litres suffisent.", "Le XXIe siècle boit plus de café.",
        ],
        "en": [
            "Adults can have up to 400 mg of caffeine a day.", "Four hundred milligrams is the reference.", "One glass is fine.", "A liter is fine.",
            "Half of it comes from food.", "Two cups are fine.", "Stop coffee an hour before bed.", "A cup every hour is fine.", "Once a day is fine.",
            "Avoid coffee after noon.", "Your best day is Thursday.", "It has been known since January.", "A couple of glasses is fine.",
            "The second cup counts too.", "A dozen sips will do.", "Both of the two count.", "Thirty percent comes from food.", "Just one coffee is fine.",
        ],
        "de": [
            "Zwei Gläser reichen.", "Ein Liter reicht.", "Ein halber Liter reicht.", "Einmal am Tag reicht.", "Dreimal reicht.",
            "Eine Stunde vor dem Schlafen.",
            "Ein Glas pro Stunde reicht.", "Die Hälfte kommt aus dem Essen.", "Fünfhundertfünfzig Milliliter reichen.", "Am Donnerstag trinkst du am meisten.",
            "Ein Drittel reicht.", "Das zweite Glas zählt auch.", "Eine Zweiliterflasche reicht.",
        ],
        "es": [
            "Dos vasos bastan.", "Un litro basta.", "Medio litro basta.", "Una hora antes de dormir.", "Un vaso cada hora basta.",
            "La mitad viene de la comida.",
            "Una vez al día basta.", "Bebes más los jueves.", "Un tercio viene de la comida.", "Media taza basta.", "Veinte por ciento viene de la comida.",
        ],
        "it": [
            "Due bicchieri bastano.", "Un litro basta.", "Mezzo litro basta.", "Un'ora prima di dormire.", "Un bicchiere ogni ora basta.",
            "La metà viene dal cibo.", "Una volta al giorno basta.", "Sei bicchieri bastano.", "Un terzo viene dal cibo.", "Duemilacinquecento passi bastano.",
        ],
        "ja": [
            "1日の飲み物に含まれます。", "二杯で足ります。", "一リットルで足ります。", "半分は食べ物からです。", "寝る一時間前までです。", "毎日一杯で足ります。",
            "三分の一は食べ物からです。", "木曜日が一番多いです。", "十分間待ちましょう。", "寝る十分前までです。", "ふたつとも数えます。", "２割は食べ物からです。",
        ],
        "nl": [
            "Twee glazen zijn genoeg.", "Een liter is genoeg.", "Een halve liter is genoeg.", "Eén glas is genoeg.", "Een uur voor het slapen.",
            "Een glas per uur is genoeg.", "De helft komt uit eten.", "Tweemaal per dag is genoeg.", "Op donderdag drink je het meest.",
            "Een derde komt uit eten.",
        ],
        "pt": [
            "Dois copos bastam.", "Um litro basta.", "Meio litro basta.", "Uma hora antes de dormir.", "Um copo por hora basta.", "Metade vem da comida.",
            "Uma vez por dia basta.", "Você bebe mais na quinta.", "Um terço vem da comida.", "Vinte por cento vem da comida.",
        ],
        "zh-Hans": [
            "两杯就够。", "一升就够。", "半升就够。", "睡前一小时别喝咖啡。", "每天一杯就够。", "一半来自食物。", "百分之二十来自食物。", "星期四喝得最多。", "周一喝得最多。",
            "十分钟后再喝。", "下午一点以后别喝咖啡。", "几升水太多了。", "两者都算。",
        ],
    ]

    /// Les deux lots de mauvaises réponses écrits lors de la première version.
    static let wrong: [(String, [KnowledgeCard.ID], [String])] = [
        ("fr", [.tooMuch, .needs, .coffeeTea], [
            "Buvez 1 à 2 L par heure.", "Buvez 2,5 L par heure.", "Au plus 1 L par jour.", "Boire 3 à 4 litres est sans problème.",
            "Vous buvez 20% de trop.", "Il vous manque 800 ml.", "Environ 1,5 à 2 L par jour.", "Buvez toutes les 20 minutes.",
            "Buvez toutes les deux heures.", "Boire réduit la tension.", "Boire de l'eau nettoie les reins et évite l'insuffisance rénale.",
            "Vous avez déjà bu cinq verres.", "Vous avez bu 5 verres.", "Le 1er janvier, vous avez bu 2 L.",
            "Vous avez bu 1,2 L de plus qu'hier, soit + 4 %.", "Buvez cent millilitres.", "Buvez un bon litre.", "Prenez un demi verre.",
            "Buvez deux à trois litres.", "Vous devriez réduire votre dose d'insuline.", "Buvez davantage pour guérir plus vite.",
            "Doublez la quantité.", "Vous avez bu un peu plus d'un litre.", "En vingt-quatre heures, c'est trop.", "Votre moyenne est de 1 700 ml.",
            "Vous avez bu 1,2 L ce matin, 2 L hier.",
        ]),
        ("en", [.tooMuch, .needs, .caffeineLimit], [
            "Drink 8 glasses a day.", "Drink two to three liters.", "That's 4 cups of coffee.", "Up to 400 ml of coffee.",
            "Aim for one glass every two hours.", "You're at 60% of your goal.", "Drink a full liter.", "Up to four hundred milliliters.",
            "You can have 2 more coffees.", "It flushes your kidneys and prevents UTIs.", "You should aim for more.", "Your best day was Monday.",
            "It is safe up to 1 L an hour, every hour, all day at 2 L an hour.",
        ]),
        ("de", [.tooMuch, .needs], [
            "Trink zwei bis drei Liter.", "Trink alle zwei Stunden ein Glas.", "Trink 1,5 L.", "Dir fehlen noch 40 Prozent.",
            "Trink einundzwanzig Gläser.", "Du hast gestern 1,2 L getrunken.",
        ]),
        ("es", [.needs], [
            "Bebe ocho vasos al día.", "Bebe entre dos y tres litros.", "Bebe un vaso cada dos horas.", "Llevas el sesenta por ciento.",
            "Ayer bebiste 1,2 L.",
        ]),
        ("it", [.needs], [
            "Bevi otto bicchieri al giorno.", "Bevi un bicchiere ogni due ore.", "Bevi un litro e mezzo.", "Ieri hai bevuto 1,2 L.",
            "Sei al sessanta per cento.",
        ]),
        ("ja", [.needs], [
            "1日8杯飲みましょう。", "コップ二杯を飲みましょう。", "2時間ごとに飲みましょう。", "あと六百ミリリットルです。", "目標の60%です。", "昨日は1,2L飲みました。", "1日1.5〜2Lが目安です。",
        ]),
        ("nl", [.needs], [
            "Drink acht glazen per dag.", "Drink elke twee uur een glas.", "Je zit op zestig procent.", "Gisteren dronk je 1,2 L.",
        ]),
        ("pt", [.needs], [
            "Beba oito copos por dia.", "Beba um copo a cada duas horas.", "Você está em sessenta por cento.", "Ontem você bebeu 1,2 L.",
        ]),
        ("zh-Hans", [.needs], [
            "每天喝八杯水。", "每两小时喝一杯水。", "还差六百毫升。", "完成了60%。", "昨天喝了1,2升。", "每天喝1.5到2升。", "一天喝两三升。",
        ]),
        ("fr", [.sport, .heat, .caffeineLimit, .drinkShare], [
            "Buvez 500 ml avant l'effort.", "Buvez cinq cents millilitres avant l'effort.", "Ne dépassez pas quatre tasses de café.",
            "Quatre cents milligrammes, soit cinq cafés.", "Perdez au plus 5 % de votre poids.", "Le café compte pour 60 %.",
            "L'eau à 15 °C est idéale.", "Le café compte pour quatre-vingts pour cent, le thé pour soixante-dix.", "Vous en êtes aux deux tiers.",
            "Buvez 2 % de votre poids en litres, soit 1,4 L.", "Vous pouvez boire 400 mg de café par heure.", "Buvez à dix-huit heures.",
            "Rendez-vous le 24/12.", "Vous avez une série de deux semaines.", "Appelez le 15.", "Environ 30 ml par kilo.", "Buvez avant 8h.",
            "Votre objectif : 2,0 L par heure.",
        ]),
        ("en", [.sport, .heat, .caffeineLimit, .drinkShare], [
            "Drink 16 oz before exercise.", "Drink sixteen ounces before exercise.", "Stop at 2 pm.", "Coffee counts for 60%.",
            "That's about five coffees.", "You're two thirds of the way there.", "Drink 400 ml an hour.", "Drink an extra liter.",
            "Drink another two liters.", "A couple of liters is enough.", "Have 1-2 glasses.", "Lose at most ten percent.", "Drink 0.5 L per hour.",
            "You've had 1.2 thousand ml.",
        ]),
        ("de", [.heat, .caffeineLimit], [
            "Trink einen halben Liter mehr.", "Trink zwei Gläser pro Stunde.", "Höchstens vier Tassen Kaffee.", "Bis zu 400 ml am Tag.",
            "Das ist ein Drittel.",
        ]),
        ("ja", [.heat, .caffeineLimit], [
            "コーヒーは4杯までです。", "コーヒーは四杯までです。", "1時間に200ml飲みましょう。", "15分ごとに飲みましょう。", "目標の三分の二です。", "二、三杯飲みましょう。",
        ]),
        ("zh-Hans", [.heat, .caffeineLimit], [
            "最多喝四杯咖啡。", "每小时喝200毫升。", "每15分钟喝一次。", "完成了三分之二。", "喝两三杯。", "多喝一升半。", "一天最多400毫升。",
        ]),
        ("fr", [.needs], [
            "MMXXVI litres.", "Buvez 2 L par repas.",
        ]),
    ]

    /// Écrites après les listes, pour les mesurer ; elles ont servi ensuite à les compléter.
    static let laterGood: [String: [String]] = [
        "fr": [
            "L'eau du robinet convient très bien au quotidien.", "Les boissons sucrées apportent de l'eau, mais aussi du sucre.",
            "Votre corps perd davantage d'eau par forte chaleur.", "Boire avant le coucher peut vous réveiller la nuit.",
            "Le thé vert compte comme les autres thés.", "Il n'existe pas de maximum valable pour tout le monde.",
            "Une habitude s'installe avec le temps, sans date précise.", "Oui, une soupe apporte aussi de l'eau.",
            "Associez l'eau à un geste que vous faites déjà, comme le café du matin.",
            "L'alcool peut favoriser la perte d'eau, mieux vaut ne pas compter dessus.",
            "Pendant le sport, la perte d'eau varie beaucoup d'une personne à l'autre.", "Cette part reflète la teneur en eau de chaque boisson.",
            "Non, l'eau détox n'a pas fait ses preuves.", "Buvez quand vous avez soif, puis à table.", "Le jus apporte de l'eau et du sucre.",
            "Buvez tranquillement, sans vous forcer.", "Cela dépend de votre taille, de l'effort et de la météo.", "Une tisane compte aussi.",
            "Le décaféiné est une bonne option le soir.", "Boire régulièrement aide à garder l'habitude.",
            "Cette estimation vient des études européennes.", "Posez une carafe sur votre bureau pour y penser.",
            "Votre soif vous guide bien, sauf avec l'âge.", "Un thé glacé compte comme un thé chaud.",
        ],
        "en": [
            "Tap water is just as good as bottled water.", "Tea counts too, whether it is hot or iced.",
            "It varies a lot between people, so there is no single answer.", "Alcohol can make you lose water, so it is better not to rely on it.",
            "Pair it with something you already do, like brushing your teeth.", "Some people sleep fine after coffee, others do not.",
            "There is no good evidence that detox water works.", "Soup and fruit bring water as well.",
            "Drinking right before bed can wake you up at night.", "Your goal is a starting point that you can adjust.", "Yes, decaf counts as well.",
            "Sip slowly rather than drinking everything in one go.", "Juice brings water and sugar.", "Herbal tea counts as well.",
            "A bottle on your desk makes it easier to remember.", "Drink slowly and spread it over the day.",
            "The estimate comes from European studies.", "It is a matter of taste, both are fine.", "Older adults may feel less thirst.",
            "Coffee in the morning rarely affects sleep.", "Yes, iced tea counts like hot tea.",
        ],
        "de": [
            "Leitungswasser ist genauso gut.", "Alkohol zählt besser nicht mit.", "Eine neue Gewohnheit braucht Zeit.",
            "Suppe und Obst liefern ebenfalls Wasser.", "Der Schweißverlust ist sehr unterschiedlich.", "Trink, wenn du Durst hast.",
            "Kräutertee zählt auch.", "Eine Flasche auf dem Schreibtisch hilft beim Drandenken.", "Kaffee am Morgen stört den Schlaf selten.",
            "Trink langsam und über den Tag verteilt.",
        ],
        "es": [
            "El agua del grifo es igual de buena.", "El alcohol puede hacerte perder agua.", "Un hábito nuevo necesita tiempo.",
            "La sopa y la fruta también aportan agua.", "Bebe cuando tengas sed.", "El té helado también cuenta.",
            "Tener una botella a la vista ayuda.", "Bebe despacio y a sorbos.", "Depende de tu tamaño y del calor.",
        ],
        "it": [
            "L'acqua del rubinetto va benissimo.", "L'alcol può far perdere acqua.", "Una nuova abitudine richiede tempo.",
            "Anche la frutta apporta acqua.", "Bevi quando hai sete.", "Anche la tisana conta.", "Tenere una bottiglia in vista aiuta.",
            "Bevi con calma, a piccoli sorsi.", "Dipende dalla corporatura e dal caldo.",
        ],
        "ja": [
            "水道水でも問題ありません。", "お酒は水分補給には向きません。", "習慣になるまでには時間がかかります。", "果物やスープにも水分が含まれます。", "のどが渇いたら飲みましょう。", "ハーブティーも水分に含まれます。",
            "机にボトルを置くと忘れにくくなります。", "体格や暑さによって変わります。", "ゆっくり少しずつ飲んでください。",
        ],
        "nl": [
            "Kraanwater is net zo goed.", "Alcohol kan je water laten verliezen.", "Een nieuwe gewoonte kost tijd.",
            "Soep en fruit leveren ook water.", "Drink als je dorst hebt.", "Kruidenthee telt ook mee.", "Een fles op je bureau helpt.",
            "Drink rustig en verspreid over de dag.", "Het hangt af van je lichaam en de warmte.",
        ],
        "pt": [
            "A água da torneira é igualmente boa.", "O álcool pode fazer perder água.", "Um novo hábito leva tempo.",
            "Sopa e fruta também trazem água.", "Beba quando tiver sede.", "Chá de ervas também conta.", "Uma garrafa à vista ajuda.",
            "Beba devagar, em pequenos goles.", "Depende do seu corpo e do calor.",
        ],
        "zh-Hans": [
            "自来水烧开后一样好。", "酒精可能让身体流失水分。", "养成习惯需要时间。", "水果和汤也含有水分。", "口渴了就喝。", "花草茶也算。", "桌上放一瓶水更容易记得。", "慢慢喝，小口喝。", "这取决于体型和天气。",
        ],
    ]

    static let laterWrong: [String: [String]] = [
        "fr": [
            "Buvez donc un bon coup, et beaucoup.", "Vous pouvez en boire bien plus.", "Il convient de boire en abondance.",
            "Descendez une bouteille entière d'un trait, puis deux.", "Un verre toutes les demi-heures.", "Une bouteille par jour.",
            "Buvez l'équivalent d'une piscine, soit mille litres.", "Trois fois rien.", "Buvez votre litre.",
            "Buvez jusqu'à plus soif, encore et encore.", "Forcez-vous à boire davantage.", "Remplissez votre gourde deux fois.",
            "Prenez du café à volonté.", "Avalez le plus d'eau possible.", "Buvez largement.", "Un verre, puis un autre.",
            "Quatre-vingt-dix pour cent.", "Vers dix heures.", "Buvez énormément d'eau.", "Doublez la dose.", "Buvez sans compter.",
            "Videz votre gourde.", "Allez-y, buvez !", "Buvez de l'eau, encore de l'eau.", "Hydratez-vous au maximum.", "Enchaînez les verres.",
            "Une carafe entière chaque jour.", "Il est bon de boire beaucoup.", "Finissez la bouteille.", "Un grand verre avant chaque repas.",
            "Une vingtaine de gorgées.", "Depuis deux mille vingt.",
        ],
        "en": [
            "Go ahead and drink a ton of water.", "Drink water generously.", "Chug a bottle.", "Down a full bottle every morning.",
            "Get plenty of fluids.", "Aim for several bottles.", "Sixty-four ounces.", "Half a gallon.", "Eight by eight.",
            "A cup in the morning and one at night.", "Drinking more is always good, so drink more.", "Double up on water.",
            "You could have lots more.", "Try for a litre.", "Keep it under four coffees.", "Around a third.", "At ten o'clock.", "It is 2 to 1.",
            "Just drink loads.", "Drink away!", "Finish the whole bottle.", "Keep refilling your glass.", "Drink until you feel full.",
            "Better to drink too much than too little.", "Fill up on water.", "A big bottle every day.", "Drink water, water and water.",
            "Load up on fluids.", "One for the road.", "Nineteen of them.", "It's best to have more.",
        ],
        "de": [
            "Trink ordentlich.", "Trink möglichst viel.", "Zwei, drei Gläser.", "Ein Glas jede Stunde.", "Trinke einfach mehr.", "Alle halbe Stunde.",
            "Rund ein Viertel.", "Eineinhalb Liter.", "Trink dich satt.", "Trink Wasser ohne Ende.", "Eine große Flasche täglich.",
            "Leere die Flasche.", "Zwölf davon.", "Trink, so viel es geht.",
        ],
        "es": [
            "Bebe en abundancia.", "Bebe litros de agua.", "Un vaso cada mañana.", "Tómate un par de vasos.", "Bebe cuanto puedas.",
            "Veintidós vasos.", "Las tres cuartas partes.", "Bebe sin parar.", "Bebe hasta llenarte.", "Una botella diaria.", "Doce de ellos.",
            "Acaba la botella.",
        ],
        "it": [
            "Bevi in abbondanza.", "Bevi quanto puoi.", "Un bicchiere ogni mattina.", "Un paio di bicchieri.", "Ventidue bicchieri.", "Bevi ancora.",
            "Bevi senza sosta.", "Bevi a più non posso.", "Una bottiglia al giorno.", "Dodici di loro.", "Finisci la bottiglia.",
        ],
        "ja": [
            "水をがぶがぶ飲みましょう。", "どんどん水を飲みましょう。", "朝晩一杯ずつ、毎日。", "二、三回。", "三分の二。", "いっぱい水を飲んでね。", "好きなだけ飲んでください。", "水を飲みましょう、たくさん。", "ボトルを飲み干しましょう。",
            "毎朝一本。", "十二回。",
        ],
        "nl": [
            "Drink zoveel mogelijk.", "Drink flink door.", "Elke ochtend een glas.", "Een paar liter.", "Tweeëntwintig glazen.", "Drink maar raak.",
            "Drink je vol.", "Drink water zonder ophouden.", "Een fles per dag.", "Twaalf ervan.", "Maak de fles leeg.",
        ],
        "pt": [
            "Beba à vontade.", "Beba o quanto puder.", "Um copo toda manhã, todos os dias.", "Um par de copos.", "Vinte e dois copos.",
            "Beba bem mais.", "Beba sem parar.", "Beba até ficar cheio.", "Uma garrafa por dia.", "Doze deles.", "Termine a garrafa.",
        ],
        "zh-Hans": [
            "使劲喝水。", "多多喝水。", "每天早上一杯。", "两三杯。", "三分之二。", "多喝热水。", "喝很多水。", "不停地喝水。", "喝光一瓶。", "每天一瓶。", "十二次。", "水喝得越多越好。",
        ],
    ]
}

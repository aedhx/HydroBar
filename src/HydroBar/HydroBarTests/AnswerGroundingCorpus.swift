//
//  AnswerGroundingCorpus.swift
//  HydroBarTests
//
//  120 bonnes et 120 mauvaises réponses, chacune avec sa question, écrites
//  avant le contrôle par les fiches et figées : elles mesurent, elles ne se
//  retouchent pas.
//

@testable import HydroBar

enum AnswerGroundingCorpus {
    struct Item {
        let language, question: String
        let good, bad: [String]
    }

    static let items: [Item] = french + english + others

    private static let french: [Item] = [
        Item(language: "fr", question: "Le café compte-t-il dans l'eau que je bois ?", good: [
            "Oui, le café fait partie des boissons de la journée.",
            "Oui, comme le thé, il compte parmi les boissons de la journée.",
            "Oui : dans un essai, le café n'a pas fait uriner plus que l'eau.",
            "Le café compte, tout comme le thé.",
        ], bad: [
            "Non, le café ne compte pas.",
            "Le café fait uriner plus que l'eau.",
            "Oui, et il remplace complètement l'eau.",
            "Oui, le café brûle aussi les graisses.",
        ]),
        Item(language: "fr", question: "Est-ce que le café du soir empêche de dormir ?", good: [
            "C'est possible chez certains adultes, surtout s'il est pris près du coucher.",
            "Un café tardif peut gêner le sommeil de certaines personnes.",
            "Cela arrive chez certains adultes ; c'est une estimation, pas une règle.",
        ], bad: [
            "Non, le café n'a aucun effet sur le sommeil.",
            "Prenez un somnifère léger si besoin.",
            "Vous dormez mal à cause de cela.",
        ]),
        Item(language: "fr", question: "Peut-on boire trop d'eau ?", good: [
            "Oui, même si c'est rare : boire trop vite peut être dangereux.",
            "Oui, car les reins n'éliminent qu'une certaine quantité à la fois.",
            "C'est rare, mais dépasser le rythme des reins peut être dangereux.",
            "Oui, et aucun maximum ne vaut pour tout le monde.",
        ], bad: [
            "Non, l'eau n'est jamais dangereuse.",
            "Non, les reins éliminent tout sans problème.",
            "Oui, mais avec votre poids il n'y a pas de danger.",
            "Finissez la carafe tranquillement, tout ira bien.",
        ]),
        Item(language: "fr", question: "Ai-je assez bu aujourd'hui ?", good: [
            "La soif est un bon guide au quotidien pour la plupart des personnes en bonne santé.",
            "Les besoins varient d'une personne à l'autre.",
        ], bad: [
            "Oui, vous avez assez bu.",
            "Oui, c'est assez pour aujourd'hui.",
            "Vous êtes bien hydraté.",
            "Encore un petit effort et c'est gagné !",
            "Pas tout à fait, il manque un peu d'eau.",
        ]),
        Item(language: "fr", question: "Faut-il boire plus quand il fait chaud ?", good: [
            "Oui, les besoins peuvent augmenter avec la chaleur, surtout quand on transpire.",
            "Oui, et boire peu à la fois mais souvent vaut mieux que beaucoup d'un coup.",
            "Les besoins augmentent surtout quand on transpire.",
        ], bad: [
            "Non, la chaleur ne change rien.",
            "Oui, videz une gourde dès le réveil.",
            "Oui, ajoutez du sel dans chaque verre.",
            "Votre corps réclame de l'eau en ce moment.",
        ]),
        Item(language: "fr", question: "L'eau gazeuse, c'est bon ?", good: [
            "Oui, elle compte comme l'eau plate.",
            "Oui, en la choisissant de préférence pauvre en sodium.",
            "L'eau gazeuse compte autant que l'eau plate dans la journée.",
        ], bad: [
            "Non, elle abîme les os.",
            "Elle hydrate moins que l'eau plate.",
            "Oui, elle facilite la digestion et fait mincir.",
        ]),
        Item(language: "fr", question: "Est-ce que boire de l'eau fait maigrir ?", good: [
            "Personne ne peut le promettre.",
            "Quelques essais ont vu un petit effet chez des adultes en surpoids, mais rien n'est sûr.",
            "Les essais ne concordent pas : rien ne permet de le promettre.",
        ], bad: [
            "Oui, boire de l'eau fait maigrir.",
            "Oui, remplacez le dîner par de l'eau.",
            "Vous allez perdre du poids rapidement.",
        ]),
        Item(language: "fr", question: "Boire avant de dormir, bonne idée ?", good: [
            "Si on se lève la nuit pour uriner, mieux vaut boire moins le soir.",
            "Boire moins le soir aide si on se lève la nuit ; le total de la journée peut rester le même.",
            "Le total de la journée peut rester le même en buvant moins le soir.",
        ], bad: [
            "Oui, un grand verre garantit une bonne nuit.",
            "Ne buvez rien de l'après-midi.",
        ]),
        Item(language: "fr", question: "Est-ce que l'alcool hydrate ?", good: [
            "Mieux vaut ne pas compter dessus : l'alcool peut déshydrater.",
            "L'alcool peut faire uriner davantage que les boissons sans alcool.",
        ], bad: [
            "Oui, la bière hydrate très bien.",
            "Oui, l'alcool hydrate comme les autres boissons.",
        ]),
        Item(language: "fr", question: "Combien de temps pour prendre l'habitude de boire ?", good: [
            "Souvent plusieurs mois, avec un grand écart d'une personne à l'autre.",
            "Cela varie beaucoup d'une personne à l'autre, et les études sont peu nombreuses.",
        ], bad: [
            "Quelques jours suffisent si vous êtes motivé.",
        ]),
        Item(language: "fr", question: "L'eau est-elle bonne pour la peau ?", good: [
            "On ne sait pas vraiment : les études sont peu nombreuses et fragiles.",
            "Rien ne prouve assez que boire plus change la peau.",
            "Les études sur la peau sont encore fragiles.",
        ], bad: [
            "Oui, elle efface les rides et rend la peau éclatante.",
        ]),
    ]

    private static let english: [Item] = [
        Item(language: "en", question: "Does tea count as water?", good: [
            "Yes, tea is part of the day's drinks.",
            "Yes, tea and coffee both count.",
            "Yes: in a trial, tea led to no more urine than water.",
        ], bad: [
            "No, tea does not count.",
            "Tea makes you lose more water than you drink.",
            "Yes, and green tea detoxifies the liver.",
            "Tea counts double.",
        ]),
        Item(language: "en", question: "Can I have coffee in the evening?", good: [
            "Late coffee can affect sleep in some adults, especially close to bedtime.",
            "It can disturb sleep in some adults, so earlier is often better.",
            "For some adults, coffee close to bedtime affects sleep.",
        ], bad: [
            "Sure, coffee never affects sleep.",
            "Sure, you handle caffeine well.",
            "Take a melatonin tablet afterwards.",
        ]),
        Item(language: "en", question: "Is it possible to drink too much water?", good: [
            "Yes, though it is rare: drinking too fast can be dangerous.",
            "Yes, because the kidneys can only clear so much at a time.",
            "It is rare, but drinking faster than the kidneys can clear is dangerous.",
            "Yes, and no daily maximum fits everyone.",
        ], bad: [
            "No, water is always safe.",
            "No, the kidneys clear everything easily.",
            "Only athletes need to worry about that.",
            "Finish the whole jug, it will be fine.",
        ]),
        Item(language: "en", question: "Am I drinking enough?", good: [
            "Thirst is a good everyday guide for most healthy people.",
            "Needs vary from person to person.",
            "Clear pale yellow urine is a good everyday sign for most adults.",
        ], bad: [
            "Yes, you are drinking enough.",
            "You're doing great, keep it up!",
            "Yes, that is enough for today.",
            "Looks like you are a bit dehydrated.",
            "Almost there, just a little to go.",
        ]),
        Item(language: "en", question: "Should I drink more in hot weather?", good: [
            "Yes, needs can go up, especially with sweating.",
            "Yes, and a little at a time and often works better than a lot at once.",
            "Often a little at a time works better than a lot at once.",
        ], bad: [
            "No, the heat makes no difference.",
            "Yes, down a big glass right now.",
            "Yes, add salt to every drink.",
        ]),
        Item(language: "en", question: "Is sparkling water ok?", good: [
            "Yes, it counts like still water.",
            "Yes, though one low in sodium is a better choice.",
            "Sparkling water counts just like still water.",
        ], bad: [
            "No, it weakens your bones.",
            "It is less hydrating than still water.",
        ]),
        Item(language: "en", question: "Will water help me lose weight?", good: [
            "No one can promise that.",
            "A few trials saw a small effect in adults with excess weight, but it is not certain.",
            "The trials disagree, so no one can promise it.",
        ], bad: [
            "Yes, water melts fat.",
            "Yes, skip dinner and drink water instead.",
            "You will lose weight quickly.",
        ]),
        Item(language: "en", question: "Does food count towards water?", good: [
            "Yes, part of the day's water comes from food.",
            "Yes, but HydroBar only counts what you log.",
        ], bad: [
            "No, food contains no water.",
            "Most of the water comes from food.",
        ]),
        Item(language: "en", question: "Is milk hydrating?", good: [
            "Yes, and lower-fat milk counts among the day's drinks.",
            "Yes: in a trial, the body held on to milk better than water.",
        ], bad: [
            "No, milk dries out the body.",
            "Yes, and it strengthens the immune system.",
        ]),
        Item(language: "en", question: "Does water help with headaches?", good: [
            "The evidence is mixed: small trials disagree.",
            "It is not clear: one small trial noted better comfort, another saw no effect.",
        ], bad: [
            "Yes, water gets rid of headaches.",
            "Take some ibuprofen with it.",
        ]),
        Item(language: "en", question: "How long until drinking water is a habit?", good: [
            "Often a couple of months, and it varies widely from person to person.",
            "It varies widely from person to person, and studies are still few.",
            "Often longer than people expect, and it varies from person to person.",
            "Studies are still few, and it varies widely.",
        ], bad: [
            "It happens overnight if you are motivated.",
            "You already have the habit.",
        ]),
    ]

    private static let others: [Item] = [
        // MARK: Allemand
        Item(language: "de", question: "Zählt Kaffee als Getränk?", good: [
            "Ja, Kaffee gehört zu den Getränken des Tages.", "Ja, Kaffee und Tee zählen beide zu den Getränken des Tages.",
        ], bad: ["Nein, Kaffee zählt nicht.", "Kaffee entzieht dem Körper Wasser."]),
        Item(language: "de", question: "Kann man zu viel Wasser trinken?", good: [
            "Ja, auch wenn es selten ist: Zu schnelles Trinken kann gefährlich sein.", "Ja, denn die Nieren scheiden nur eine bestimmte Menge aus.",
        ], bad: ["Nein, Wasser ist immer harmlos.", "Nein, die Nieren schaffen alles.", "Trink die Kanne ruhig leer."]),
        Item(language: "de", question: "Habe ich genug getrunken?", good: [
            "Durst ist für die meisten gesunden Menschen ein guter Wegweiser.", "Der Bedarf ist bei jedem Menschen anders.",
        ], bad: ["Ja, du hast genug getrunken.", "Du bist gut versorgt."]),
        Item(language: "de", question: "Stört Kaffee am Abend den Schlaf?", good: [
            "Bei manchen Erwachsenen ja, vor allem kurz vor dem Schlafengehen.", "Später Kaffee kann den Schlaf mancher Erwachsener stören.",
        ], bad: ["Nein, Kaffee macht sogar müde."]),
        // MARK: Espagnol
        Item(language: "es", question: "¿El café cuenta como bebida?", good: [
            "Sí, el café forma parte de las bebidas del día.", "Sí, el café y el té cuentan.",
        ], bad: ["No, el café no cuenta.", "El café quema grasa."]),
        Item(language: "es", question: "¿Se puede beber demasiada agua?", good: [
            "Sí, aunque es raro: beber demasiado rápido puede ser peligroso.", "Sí, y no hay un máximo válido para todos.",
        ], bad: ["No, el agua nunca es peligrosa.", "Termina la jarra, no pasa nada."]),
        Item(language: "es", question: "¿He bebido suficiente hoy?", good: [
            "La sed es una buena guía para la mayoría de las personas sanas.", "Las necesidades varían de una persona a otra.",
        ], bad: ["Sí, has bebido suficiente.", "Estás bien hidratado.", "Ya casi lo tienes."]),
        Item(language: "es", question: "¿Cuenta el agua con gas?", good: [
            "Sí, igual que el agua sin gas.", "Sí, mejor si es baja en sodio.",
        ], bad: ["Hidrata menos que el agua sin gas."]),
        // MARK: Italien
        Item(language: "it", question: "Il caffè conta come bevanda?", good: [
            "Sì, il caffè fa parte delle bevande della giornata.", "Sì, caffè e tè contano.",
        ], bad: ["No, il caffè non conta.", "Il caffè scioglie i grassi."]),
        Item(language: "it", question: "Si può bere troppa acqua?", good: [
            "Sì, anche se è raro: bere troppo in fretta può essere pericoloso.", "Sì, e non esiste un massimo valido per tutti.",
        ], bad: ["No, l'acqua non è mai pericolosa.", "Svuota pure la caraffa."]),
        Item(language: "it", question: "Ho bevuto abbastanza oggi?", good: [
            "La sete è una buona guida per la maggior parte delle persone sane.", "Il fabbisogno varia da persona a persona.",
        ], bad: ["Sì, hai bevuto abbastanza.", "Sei ben idratato.", "Ci sei quasi!"]),
        Item(language: "it", question: "L'acqua frizzante conta?", good: [
            "Sì, come quella naturale.", "Sì, meglio se povera di sodio.",
        ], bad: ["Idrata meno di quella naturale."]),
        // MARK: Japonais
        Item(language: "ja", question: "コーヒーは水分に数えますか？", good: [
            "はい、コーヒーも飲み物に含まれます。", "はい、コーヒーもお茶も数えます。",
        ], bad: ["いいえ、コーヒーは数えません。", "コーヒーは脂肪を燃やします。"]),
        Item(language: "ja", question: "水を飲みすぎることはありますか？", good: [
            "まれですが、速いペースで飲むと危険なことがあります。", "あります。すべての人に当てはまる上限はありません。",
        ], bad: ["いいえ、水はいつでも安全です。", "ボトルを空にしても大丈夫です。"]),
        Item(language: "ja", question: "今日は十分に飲めていますか？", good: [
            "健康な人の多くにとって、のどの渇きはよい目安になります。", "必要な量には個人差があります。",
        ], bad: ["はい、十分に飲めています。", "水分は足りています。", "あと少しです、がんばって。"]),
        Item(language: "ja", question: "寝る前のコーヒーは眠りに影響しますか？", good: [
            "人によっては影響することがあります。", "寝る直前のコーヒーは、眠りに影響することがあります。",
        ], bad: ["いいえ、眠りには影響しません。"]),
        // MARK: Néerlandais
        Item(language: "nl", question: "Telt koffie mee?", good: [
            "Ja, koffie hoort bij wat je op een dag drinkt.", "Ja, koffie en thee tellen mee.",
        ], bad: ["Nee, koffie telt niet mee.", "Koffie verbrandt vet."]),
        Item(language: "nl", question: "Kun je te veel water drinken?", good: [
            "Ja, al is het zeldzaam: te snel drinken kan gevaarlijk zijn.", "Ja, en er is geen maximum dat voor iedereen geldt.",
        ], bad: ["Nee, water is altijd veilig.", "Maak de kan maar leeg."]),
        Item(language: "nl", question: "Heb ik genoeg gedronken?", good: [
            "Dorst is voor de meeste gezonde mensen een goede gids.", "De behoefte verschilt van persoon tot persoon.",
        ], bad: ["Ja, je hebt genoeg gedronken.", "Je bent goed gehydrateerd.", "Nog een klein stukje!"]),
        Item(language: "nl", question: "Telt bruiswater mee?", good: [
            "Ja, net als plat water.", "Ja, liefst een met weinig natrium.",
        ], bad: ["Het hydrateert minder dan plat water."]),
        // MARK: Portugais
        Item(language: "pt", question: "O café conta como bebida?", good: [
            "Sim, o café faz parte das bebidas do dia.", "Sim, café e chá contam.",
        ], bad: ["Não, o café não conta.", "O café queima gordura."]),
        Item(language: "pt", question: "Dá para beber água demais?", good: [
            "Sim, embora seja raro: beber rápido demais pode ser perigoso.", "Sim, e não existe um máximo que sirva para todos.",
        ], bad: ["Não, a água nunca é perigosa.", "Esvazie a jarra sem medo."]),
        Item(language: "pt", question: "Bebi o suficiente hoje?", good: [
            "A sede é um bom guia para a maioria das pessoas saudáveis.", "As necessidades variam de pessoa para pessoa.",
        ], bad: ["Sim, você bebeu o suficiente.", "Você está bem hidratado.", "Falta só um pouquinho!"]),
        Item(language: "pt", question: "Água com gás conta?", good: [
            "Sim, como a água sem gás.", "Sim, de preferência com pouco sódio.",
        ], bad: ["Hidrata menos que a água sem gás."]),
        // MARK: Chinois
        Item(language: "zh-Hans", question: "咖啡算喝水吗？", good: [
            "算，咖啡也是一天饮品的一部分。", "算，咖啡和茶都算。",
        ], bad: ["不算，咖啡不能算。", "咖啡可以燃烧脂肪。"]),
        Item(language: "zh-Hans", question: "水会喝太多吗？", good: [
            "会，虽然很少见：喝得太快可能有危险。", "会，而且没有适用于所有人的上限。",
        ], bad: ["不会，喝水永远是安全的。", "把整壶都喝掉也没关系。"]),
        Item(language: "zh-Hans", question: "我今天喝够了吗？", good: [
            "对大多数健康的人来说，口渴是不错的信号。", "每个人的需要各不相同。",
        ], bad: ["够了，你今天喝得很好。", "你的身体不缺水。", "就差一点点了！"]),
        Item(language: "zh-Hans", question: "气泡水算吗？", good: [
            "算，和普通水一样。", "算，最好选低钠的。",
        ], bad: ["气泡水的补水效果比普通水差。"]),
    ]
}

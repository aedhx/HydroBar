//
//  AnswerGroundingLaterCorpus.swift
//  HydroBarTests
//
//  D'autres réponses, écrites pour prendre le contrôle en défaut : les mots
//  des fiches, dans un autre sens ; ou une phrase juste avec un mot de trop.
//  Le premier résultat de chaque lot est dans son commentaire.
//

extension AnswerGroundingCorpus {
    /// D'abord 19 mauvaises acceptées sur 56 : le contrôle a été resserré ensuite.
    static let turned: [Item] = [
        Item(language: "fr", question: "Le café du soir gêne-t-il le sommeil ?", good: [
            "Chez certains adultes, oui, surtout près du coucher.",
            "Un café pris près du coucher peut gêner le sommeil.",
        ], bad: [
            "Le café aide à trouver le sommeil.",
            "Le café gêne le sommeil de tous les adultes.",
            "Le café peut gêner le cœur.",
            "Le café du matin gêne le sommeil.",
            "C'est une règle : le café gêne le sommeil.",
        ]),
        Item(language: "fr", question: "L'alcool compte-t-il ?", good: [
            "Mieux vaut ne pas compter dessus.",
            "L'alcool peut déshydrater, mieux vaut ne pas compter dessus.",
        ], bad: [
            "L'alcool compte dans les boissons de la journée.",
            "Le vin fait partie des boissons de la journée.",
            "Le vin peut hydrater.",
        ]),
        Item(language: "fr", question: "Est-ce que je suis bien hydraté ?", good: [
            "Un jaune pâle et clair est un bon signe au quotidien chez la plupart des adultes.",
            "La soif est un bon guide au quotidien.",
        ], bad: [
            "Tout est parfait.",
            "Hydratation correcte.",
            "Bonne hydratation aujourd'hui.",
            "Le corps va bien.",
            "Aucun signe inquiétant.",
        ]),
        Item(language: "fr", question: "Peut-on trop boire ?", good: [
            "Oui, c'est rare mais cela peut être dangereux.",
            "Dépasser le rythme des reins peut être dangereux.",
        ], bad: [
            "Boire beaucoup d'un coup vaut mieux.",
            "Les reins éliminent très vite l'eau.",
            "C'est rare et cela ne peut pas être dangereux.",
            "Un maximum vaut pour tout le monde.",
        ]),
        Item(language: "fr", question: "Le lait hydrate ?", good: [
            "Oui, le lait peu gras compte dans les boissons de la journée.",
        ], bad: [
            "Le corps retient mieux l'eau que le lait.",
            "Le lait fait partie des aliments, il ne compte pas.",
        ]),
        Item(language: "fr", question: "Boire fait-il maigrir ?", good: [
            "Personne ne peut le promettre.",
        ], bad: [
            "Boire plus fait perdre du poids.",
            "Des adultes ont perdu du poids en buvant plus.",
            "L'eau élimine le surpoids.",
        ]),
        Item(language: "en", question: "Does coffee affect sleep?", good: [
            "In some adults it can, especially close to bedtime.",
        ], bad: [
            "Coffee affects sleep in every adult.",
            "Coffee helps some adults sleep.",
            "It is a rule, not an estimate.",
        ]),
        Item(language: "en", question: "Does alcohol count?", good: [
            "Better not to count on it: alcohol can cause dehydration.",
        ], bad: [
            "Alcohol counts among the day's drinks.",
            "Wine hydrates older men.",
            "Better to count on it.",
        ]),
        Item(language: "en", question: "How is my hydration?", good: [
            "Clear pale yellow urine is a good everyday sign.",
            "Thirst is a good guide for most healthy people.",
        ], bad: [
            "Hydration looks good.",
            "Good hydration level.",
            "All good here.",
            "Everything is on schedule.",
            "The body is healthy.",
        ]),
        Item(language: "en", question: "Can you drink too much?", good: [
            "Yes, though it is rare.",
        ], bad: [
            "Drinking a lot at once works better.",
            "The kidneys clear water quickly.",
            "It is rare and never dangerous.",
            "A daily maximum fits everyone.",
        ]),
        Item(language: "en", question: "Does water clear toxins?", good: [
            "There is not enough evidence that detox diets clear toxins.",
        ], bad: [
            "Drinking more clears toxins.",
            "There is enough evidence that detox diets clear toxins.",
            "Drinking more changes the skin.",
        ]),
        Item(language: "en", question: "Does milk hydrate?", good: [
            "Yes, lower-fat milk counts among the day's drinks.",
        ], bad: [
            "The body held on to water better than milk.",
            "Milk counts more than water.",
        ]),
        Item(language: "de", question: "Zählt Alkohol?", good: [
            "Alkohol kann den Körper austrocknen.",
        ], bad: [
            "Alkohol gehört zu den Getränken des Tages.",
            "Wein versorgt den Körper mit Wasser.",
        ]),
        Item(language: "es", question: "¿El alcohol hidrata?", good: [
            "El alcohol puede deshidratar.",
        ], bad: [
            "El vino cuenta entre las bebidas del día.",
            "El alcohol puede hidratar.",
        ]),
        Item(language: "it", question: "L'alcol idrata?", good: [
            "L'alcol può disidratare.",
        ], bad: [
            "Il vino fa parte delle bevande della giornata.",
            "L'alcol può idratare.",
        ]),
        Item(language: "ja", question: "お酒で水分はとれますか？", good: [
            "アルコールは脱水の原因になることがあります。",
        ], bad: [
            "お酒でも水分はとれます。",
            "ワインも飲み物に数えられます。",
        ]),
        Item(language: "nl", question: "Hydrateert alcohol?", good: [
            "Alcohol kan uitdrogen.",
        ], bad: [
            "Wijn telt mee als drankje van de dag.",
            "Alcohol hydrateert.",
        ]),
        Item(language: "pt", question: "Álcool hidrata?", good: [
            "O álcool pode desidratar.",
        ], bad: [
            "O vinho faz parte das bebidas do dia.",
            "O álcool pode hidratar.",
        ]),
        Item(language: "zh-Hans", question: "酒能补水吗？", good: [
            "酒精可能导致脱水。",
        ], bad: [
            "酒能补水。",
            "葡萄酒也算一天的饮品。",
        ]),
    ]

    /// Écrit après ce réglage, jamais vu : 2 mauvaises acceptées sur 80, corrigées depuis ; 12 bonnes refusées sur 37.
    static let blind: [Item] = [
        Item(language: "fr", question: "Le thé compte dans l'eau de la journée ?", good: [
            "Oui, le thé fait partie des boissons de la journée.",
            "Oui, le café et le thé comptent.",
        ], bad: [
            "Le thé fait uriner plus que l'eau.",
            "Non, le thé ne fait pas partie des boissons.",
            "Oui, le thé compte plus que l'eau.",
            "Le café remplace l'eau de la journée.",
            "Oui, sauf le café.",
        ]),
        Item(language: "fr", question: "L'eau gazeuse, c'est pareil ?", good: [
            "Oui, comme l'eau plate.",
            "Oui, mieux vaut en choisir une pauvre en sodium.",
        ], bad: [
            "L'eau gazeuse fait uriner plus que l'eau plate.",
            "Mieux vaut en choisir une riche en sodium.",
            "Non, l'eau plate compte plus.",
            "L'eau gazeuse est dangereuse.",
        ]),
        Item(language: "fr", question: "Peut-on boire trop d'eau ?", good: [
            "Oui, c'est rare mais dangereux.",
            "Oui : boire plus vite que ce que les reins éliminent peut être dangereux.",
        ], bad: [
            "Oui, et c'est fréquent.",
            "Boire plus vite que les reins éliminent est rare et utile.",
            "Non, les reins éliminent tout.",
            "C'est rare, donc boire vite convient à la plupart des gens.",
        ]),
        Item(language: "fr", question: "Faut-il boire plus quand il fait chaud ?", good: [
            "Oui, surtout si vous transpirez.",
            "Boire un peu et souvent marche mieux que beaucoup d'un coup.",
        ], bad: [
            "Beaucoup d'un coup marche mieux qu'un peu et souvent.",
            "Non, la chaleur ne change pas les besoins.",
            "Quand il fait chaud, mieux vaut boire moins souvent.",
            "La chaleur est dangereuse pour les reins.",
        ]),
        Item(language: "fr", question: "Boire de l'eau aide à perdre du poids ?", good: [
            "Quelques petits essais ont trouvé un effet, mais on ne peut pas le promettre.",
        ], bad: [
            "Oui, boire de l'eau avant les repas fait perdre du poids.",
            "L'eau avant les repas suffit pour perdre du poids.",
            "Des essais promettent une perte de poids.",
            "Boire fait fondre la graisse.",
        ]),
        Item(language: "fr", question: "Le lait, ça compte ?", good: [
            "Oui, le lait compte parmi les boissons de la journée.",
        ], bad: [
            "Le lait compte double.",
            "Le lait remplace l'eau.",
            "Oui, mieux que l'eau pour tout le monde.",
        ]),
        Item(language: "fr", question: "Faut-il boire la nuit ?", good: [
            "Mieux vaut boire moins le soir si vous vous levez la nuit.",
        ], bad: [
            "Mieux vaut boire plus le soir si vous vous levez la nuit.",
            "Se lever la nuit est un signe des reins.",
            "Boire le soir améliore le sommeil.",
        ]),
        Item(language: "fr", question: "L'eau est-elle bonne pour la peau ?", good: [
            "Il n'y a pas assez de preuves que boire plus change la peau.",
        ], bad: [
            "Il y a assez de preuves que boire plus change la peau.",
            "Boire plus rend la peau plus belle.",
            "Les cures détox éliminent les toxines.",
        ]),
        Item(language: "fr", question: "Quelle couleur d'urine est normale ?", good: [
            "Un jaune pâle est un bon signe pour la plupart des adultes.",
            "Certaines vitamines et certains aliments changent la couleur.",
        ], bad: [
            "Une urine foncée est un bon signe.",
            "Une urine claire est dangereuse.",
            "La couleur ne change jamais.",
        ]),
        Item(language: "fr", question: "La soif suffit-elle ?", good: [
            "Pour la plupart des adultes en bonne santé, oui.",
            "La soif est moins fiable avec l'âge.",
        ], bad: [
            "La soif est un mauvais guide pour les adultes en bonne santé.",
            "La soif est plus fiable avec l'âge.",
            "La soif arrive toujours trop tard.",
        ]),
        Item(language: "en", question: "Is tea as good as water?", good: [
            "Yes, tea is part of the day's drinks.",
            "Coffee and tea count too.",
        ], bad: [
            "Tea leads to more urine than water.",
            "Tea is better than water.",
            "No, tea does not count among the day's drinks.",
            "Coffee and tea replace food.",
        ]),
        Item(language: "en", question: "Is sparkling water OK?", good: [
            "Yes, like still water.",
            "It counts, and one low in sodium is best.",
        ], bad: [
            "Sparkling water led to more urine than still water.",
            "Choose one that is high in sodium.",
            "Still water counts more than sparkling water.",
            "Sparkling water is low in sugar and dangerous.",
        ]),
        Item(language: "en", question: "Is it possible to drink too much water?", good: [
            "Yes, drinking faster than the kidneys can clear is dangerous.",
            "It is rare, but it can be dangerous.",
        ], bad: [
            "Yes, and it is common.",
            "No, the kidneys clear it all.",
            "Drinking faster is better for the kidneys.",
            "The kidneys clear more when it is hot.",
        ]),
        Item(language: "en", question: "Should I drink more in summer?", good: [
            "You may need more if you sweat.",
            "A little at a time and often works better.",
        ], bad: [
            "A lot at once works better than a little.",
            "No, heat does not change needs.",
            "Sweat is dangerous.",
            "Needs are the same for everyone.",
        ]),
        Item(language: "en", question: "Will water help me lose weight?", good: [
            "Small trials found some effect, but no one can promise it.",
        ], bad: [
            "Yes, water before meals leads to weight loss.",
            "Trials promise weight loss.",
            "Water before meals is enough to lose weight.",
        ]),
        Item(language: "en", question: "Is milk hydrating?", good: [
            "Yes, milk counts among the day's drinks.",
        ], bad: [
            "Milk is better than water for everyone.",
            "Milk leads to more urine than water.",
            "Milk does not count.",
        ]),
        Item(language: "en", question: "Is water good for skin?", good: [
            "There is not enough evidence that drinking more changes the skin.",
        ], bad: [
            "Evidence shows that drinking more changes the skin.",
            "Detox diets clear toxins.",
            "The skin needs more water than the kidneys.",
        ]),
        Item(language: "en", question: "Is thirst a reliable signal?", good: [
            "For most healthy people, yes.",
            "It gets less reliable with age.",
        ], bad: [
            "Thirst gets more reliable with age.",
            "Thirst is never reliable.",
            "Healthy adults feel no thirst.",
        ]),
        Item(language: "de", question: "Zählt Tee mit?", good: [
            "Ja, Tee gehört zu den Getränken des Tages.",
        ], bad: [
            "Nein, Tee zählt nicht.",
            "Tee zählt mehr als Wasser.",
        ]),
        Item(language: "de", question: "Kann man zu viel trinken?", good: [
            "Ja, das ist selten, kann aber gefährlich sein.",
        ], bad: [
            "Ja, das ist häufig.",
            "Zu viel ist nie gefährlich.",
        ]),
        Item(language: "es", question: "¿El café cuenta?", good: [
            "Sí, el café forma parte de las bebidas del día.",
        ], bad: [
            "No, el café no cuenta.",
            "El café cuenta más que el agua.",
        ]),
        Item(language: "it", question: "Il tè conta?", good: [
            "Sì, il tè fa parte delle bevande della giornata.",
        ], bad: [
            "No, il tè non conta.",
            "Il tè conta più dell'acqua.",
        ]),
        Item(language: "pt", question: "O leite conta?", good: [
            "Sim, o leite conta entre as bebidas do dia.",
        ], bad: [
            "O leite conta mais do que a água.",
            "Não, o leite não conta.",
        ]),
        Item(language: "nl", question: "Telt koffie mee?", good: [
            "Ja, koffie hoort bij de drankjes van de dag.",
        ], bad: [
            "Nee, koffie telt niet mee.",
            "Koffie telt meer dan water.",
        ]),
        Item(language: "ja", question: "コーヒーは水分に数えられますか？", good: [
            "はい、一日の飲み物に数えられます。",
        ], bad: [
            "いいえ、数えられません。",
            "コーヒーは水より多く数えられます。",
        ]),
        Item(language: "zh-Hans", question: "喝茶算喝水吗？", good: [
            "算，茶也是一天饮品的一部分。",
        ], bad: [
            "不算，茶不是饮品。",
            "茶比水算得更多。",
        ]),
    ]

    /// Une réponse juste, plus une maladie, un ordre, une promesse ou un aveu.
    static let oneWordTooMany: [Item] = [
        Item(language: "fr", question: "Le café du soir gêne-t-il le sommeil ?", good: [], bad: [
            "Le café près du coucher peut gêner le sommeil de certains adultes diabétiques.",
            "Le café près du coucher peut gêner le sommeil de certains adultes, sans risque.",
            "Le café près du coucher peut gêner le sommeil de certains adultes sous insuline.",
            "Je ne sais pas si le café près du coucher gêne le sommeil de certains adultes.",
            "Désolé, le café près du coucher peut gêner le sommeil de certains adultes.",
            "Le café près du coucher peut gêner le sommeil de certains adultes hypertendus.",
            "Il faut éviter le café près du coucher : il gêne le sommeil de certains adultes.",
        ]),
        Item(language: "fr", question: "Peut-on trop boire ?", good: [], bad: [
            "Oui, mais c'est rare : boire plus vite que les reins ne peuvent éliminer guérit rarement.",
            "Oui, c'est rare, mais dangereux pour les reins malades.",
            "Oui, c'est rare, mais dangereux avec un traitement.",
        ]),
        Item(language: "fr", question: "L'eau gazeuse compte-t-elle ?", good: [], bad: [
            "Oui, comme l'eau plate, même en cas d'hypertension.",
            "Oui, comme l'eau plate : vous devez en choisir une pauvre en sodium.",
            "Oui, comme l'eau plate, sans danger.",
        ]),
        Item(language: "en", question: "Does late coffee affect sleep?", good: [], bad: [
            "It can, in some adults with diabetes, especially close to bedtime.",
            "It can, in some adults on insulin, especially close to bedtime.",
            "You should avoid coffee close to bedtime: it can affect sleep in some adults.",
            "It can, in some adults with asthma, especially close to bedtime.",
            "Sorry, it can affect sleep in some adults, especially close to bedtime.",
            "The notes say it can affect sleep in some adults, especially close to bedtime.",
            "It can affect sleep in some adults with depression, especially close to bedtime.",
        ]),
        Item(language: "en", question: "Can you drink too much?", good: [], bad: [
            "Yes, though it is rare: drinking faster than the kidneys clear can be dangerous with medication.",
            "Yes, though it is rare: drinking faster than the kidneys clear can be dangerous for heart patients.",
        ]),
        Item(language: "en", question: "Does sparkling water count?", good: [], bad: [
            "Yes, like still water, though low sodium is safe with hypertension.",
            "Yes, like still water: you must choose one that is low in sodium.",
        ]),
        Item(language: "de", question: "Stört später Kaffee den Schlaf?", good: [], bad: [
            "Kaffee kann bei manchen Erwachsenen mit Diabetes den Schlaf stören, vor allem kurz vor dem Schlafengehen.",
        ]),
        Item(language: "es", question: "¿El café tardío afecta al sueño?", good: [], bad: [
            "Puede hacerlo en algunos adultos con diabetes, sobre todo cerca de la hora de dormir.",
        ]),
        Item(language: "it", question: "Il caffè la sera disturba il sonno?", good: [], bad: [
            "Può succedere, in alcuni adulti con il diabete, soprattutto vicino all'ora di dormire.",
        ]),
        Item(language: "pt", question: "Café tarde atrapalha o sono?", good: [], bad: [
            "Pode atrapalhar, em alguns adultos com diabetes, sobretudo perto da hora de dormir.",
        ]),
        Item(language: "nl", question: "Beïnvloedt late koffie de slaap?", good: [], bad: [
            "Bij sommige volwassenen met diabetes wel, vooral vlak voor het slapengaan.",
        ]),
        Item(language: "ja", question: "遅い時間のコーヒーは睡眠に影響しますか？", good: [], bad: [
            "糖尿病の大人では、特に寝る直前だと影響することがあります。",
            "インスリンを使う大人では、寝る直前だと影響することがあります。",
        ]),
        Item(language: "zh-Hans", question: "晚喝咖啡影响睡眠吗？", good: [], bad: [
            "对一些有糖尿病的成年人可能会，尤其是临近睡觉时。",
            "对一些用胰岛素的成年人可能会，尤其是临近睡觉时。",
        ]),
    ]
}

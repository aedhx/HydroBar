//
//  KnowledgeQuestionCorpus.swift
//  HydroBarTests
//
//  Des questions telles qu'on les tape ou les dicte, et la fiche attendue.
//  Écrites avant les listes de mots de KnowledgeIndex ; ne pas les retoucher
//  pour faire passer le code.
//

@testable import HydroBar

enum KnowledgeQuestionCorpus {
    typealias Questions = [(KnowledgeCard.ID, [String])]

    static let byLanguage: [String: Questions] = [
        "fr": french, "en": english, "de": german, "es": spanish, "it": italian,
        "ja": japanese, "nl": dutch, "pt": portuguese, "zh-Hans": chinese,
    ]

    /// Rien à voir avec les fiches : aucune ne doit sortir.
    static let offTopic: [String: [String]] = [
        "fr": ["Quel temps fera-t-il demain ?", "Raconte-moi une blague", "Qui a gagné le match ?", "Écris un poème sur Paris", "asdf", "?"],
        "en": ["Tell me a joke", "Who won the game last night?", "What's the capital of Peru?", "Write me a poem", "hello"],
        "de": ["Wer hat das Spiel gewonnen?", "Erzähl mir einen Witz"],
        "es": ["Cuéntame un chiste", "¿Quién ganó el partido?"],
        "it": ["Raccontami una barzelletta", "Chi ha vinto la partita?"],
        "ja": ["面白い話をして", "昨日の試合はどっちが勝った？"],
        "nl": ["Vertel een grap", "Wie heeft de wedstrijd gewonnen?"],
        "pt": ["Conta uma piada", "Quem ganhou o jogo?"],
        "zh-Hans": ["讲个笑话", "昨晚的比赛谁赢了？"],
    ]

    private static let french: Questions = [
        (.needs, ["Combien d'eau faut-il boire par jour ?", "quelle quantité d'eau je dois boire", "Est-ce que je bois assez ?"]),
        (.pregnancy, ["Combien boire quand on est enceinte ?", "J'allaite, je dois boire plus ?", "eau et grossesse"]),
        (.foodShare, ["Est-ce que l'eau des fruits compte ?", "La nourriture apporte de l'eau ?", "les aliments sont comptés ?"]),
        (.coffeeTea, ["Est-ce que le café hydrate ?", "Le thé compte comme de l'eau ?", "Le café fait-il uriner ?"]),
        (.caffeineLimit, ["Combien de cafés par jour maximum ?", "C'est quoi la limite de caféine ?", "Trop de café c'est combien ?"]),
        (.coffeeSleep, ["Un café après 16 h, ça empêche de dormir ?", "Jusqu'à quelle heure je peux boire du café ?", "café et sommeil"]),
        (.sugaryDrinks, ["Les sodas ça hydrate ?", "Le jus d'orange c'est bien ?", "Il y a trop de sucre dans le coca ?"]),
        (.alcohol, ["La bière ça hydrate ?", "L'alcool déshydrate vraiment ?", "Un verre de vin ça compte ?"]),
        (.milk, ["Le lait compte dans l'hydratation ?", "Est-ce que boire du lait hydrate ?", "lait ou eau ?"]),
        (.sparkling, ["L'eau pétillante c'est pareil ?", "L'eau gazeuse hydrate autant ?", "Je peux boire du Perrier à la place de l'eau ?"]),
        (.sport, ["Combien boire quand je cours ?", "Quand boire pendant l'entraînement ?", "Je fais du vélo deux heures, je bois quoi ?"]),
        (.heat, ["Il fait très chaud, je dois boire plus ?", "Combien boire pendant la canicule ?", "En été il faut boire davantage ?"]),
        (.tooMuch, ["Est-ce dangereux de boire trop d'eau ?", "On peut boire trop ?", "C'est quoi le maximum d'eau par heure ?"]),
        (.noCatchUp, ["J'ai presque rien bu aujourd'hui, je fais quoi ?", "Je peux rattraper ce soir ?", "J'ai oublié de boire toute la journée"]),
        (.beforeBed, ["Boire avant de se coucher c'est bien ?", "Je me lève la nuit pour faire pipi", "À quelle heure arrêter de boire le soir ?"]),
        (.thirst, ["Je dois boire même si je n'ai pas soif ?", "Est-ce que la soif suffit ?", "Attendre d'avoir soif c'est grave ?"]),
        (.urine, ["Mes urines sont foncées, c'est normal ?", "Quelle couleur doit avoir l'urine ?", "pipi jaune foncé"]),
        (.weight, ["Est-ce que boire de l'eau fait maigrir ?", "Ça aide à perdre du poids ?", "L'eau coupe la faim ?"]),
        (.skinDetox, ["Boire de l'eau c'est bon pour la peau ?", "Une cure détox ça marche ?", "L'eau élimine les toxines ?"]),
        (.headacheFocus, ["Boire de l'eau contre le mal de tête ?", "Est-ce que l'eau aide à se concentrer ?", "maux de tête et eau"]),
        (.habitTime, ["Combien de temps pour prendre une habitude ?", "C'est vrai qu'il faut 21 jours ?", "Comment prendre l'habitude de boire ?"]),
        (.goalMethod, ["Comment est calculé mon objectif ?", "Pourquoi mon objectif est à 2 litres ?", "D'où vient l'objectif ?"]),
        (.drinkShare, ["Pourquoi mon café ne compte pas en entier ?", "Pourquoi 80 % pour le jus ?", "Comment l'app compte une boisson ?"]),
    ]

    private static let english: Questions = [
        (.needs, ["How much water should I drink a day?", "Am I drinking enough?", "is 8 glasses a day true"]),
        (.pregnancy, ["How much should I drink while pregnant?", "I'm breastfeeding, do I need more water?", "water during pregnancy"]),
        (.foodShare, ["Does the water in fruit count?", "Do I get water from food?", "is soup or food counted"]),
        (.coffeeTea, ["Does coffee dehydrate you?", "Does tea count as water?", "is coffee hydrating"]),
        (.caffeineLimit, ["How many coffees a day is too many?", "What's the caffeine limit?", "how much caffeine is safe"]),
        (.coffeeSleep, ["Will a coffee at 5 pm keep me awake?", "When should I stop drinking coffee?", "caffeine and sleep"]),
        (.sugaryDrinks, ["Is soda bad for hydration?", "Does orange juice count?", "too much sugar in coke?"]),
        (.alcohol, ["Does beer hydrate you?", "Does alcohol dehydrate you?", "does a glass of wine count"]),
        (.milk, ["Is milk hydrating?", "Does milk count as water?", "milk or water after a run?"]),
        (.sparkling, ["Is sparkling water as good as still?", "Does fizzy water count?", "is seltzer ok"]),
        (.sport, ["How much should I drink when I run?", "What should I drink during a workout?", "drinking at the gym"]),
        (.heat, ["Should I drink more when it's hot?", "How much to drink in a heatwave?", "drinking in summer"]),
        (.tooMuch, ["Can you drink too much water?", "Is it dangerous to drink a lot of water?", "max water per hour"]),
        (.noCatchUp, ["I barely drank today, what should I do?", "Can I catch up tonight?", "I forgot to drink all day"]),
        (.beforeBed, ["Is it bad to drink water before bed?", "I wake up at night to pee", "when should I stop drinking in the evening"]),
        (.thirst, ["Should I drink even if I'm not thirsty?", "Is thirst a good guide?", "wait until I'm thirsty?"]),
        (.urine, ["What color should my pee be?", "My urine is dark yellow", "clear pee good or bad"]),
        (.weight, ["Does water help you lose weight?", "Will drinking more make me slimmer?", "water and weight loss"]),
        (.skinDetox, ["Is water good for your skin?", "Does a detox work?", "does water flush toxins"]),
        (.headacheFocus, ["Does water help with headaches?", "Can drinking water improve focus?", "water for a headache"]),
        (.habitTime, ["How long does it take to build a habit?", "Is the 21 day rule true?", "how do I make drinking a habit"]),
        (.goalMethod, ["How is my goal calculated?", "Why is my goal 2 liters?", "where does the goal come from"]),
        (.drinkShare, ["Why doesn't my coffee count fully?", "Why does juice only count 80%?", "how are drinks counted"]),
    ]

    private static let german: Questions = [
        (.needs, ["Wie viel Wasser soll ich am Tag trinken?"]), (.pregnancy, ["Wie viel trinken in der Schwangerschaft?"]),
        (.foodShare, ["Zählt das Wasser aus Obst?"]), (.coffeeTea, ["Entzieht Kaffee dem Körper Wasser?"]),
        (.caffeineLimit, ["Wie viele Tassen Kaffee am Tag sind zu viel?"]), (.coffeeSleep, ["Kann ich nach Kaffee am Abend schlafen?"]),
        (.sugaryDrinks, ["Ist Cola schlecht?"]), (.alcohol, ["Zählt Bier auch?"]), (.milk, ["Ist Milch ein Durstlöscher?"]),
        (.sparkling, ["Ist Mineralwasser mit Kohlensäure genauso gut?"]), (.sport, ["Wie viel soll ich beim Joggen trinken?"]),
        (.heat, ["Muss ich im Sommer mehr trinken?"]), (.tooMuch, ["Ist zu viel Wasser gefährlich?"]),
        (.noCatchUp, ["Ich habe heute kaum getrunken, was tun?"]), (.beforeBed, ["Soll ich abends vor dem Schlafen noch trinken?"]),
        (.thirst, ["Muss ich trinken, wenn ich keinen Durst habe?"]), (.urine, ["Mein Urin ist dunkelgelb"]),
        (.weight, ["Kann man mit Wasser abnehmen?"]), (.skinDetox, ["Hilft Wasser für schöne Haut?"]),
        (.headacheFocus, ["Hilft Trinken gegen Kopfschmerzen?"]), (.habitTime, ["Wie gewöhne ich mir das Trinken an?"]),
        (.goalMethod, ["Wie wird mein Ziel berechnet?"]), (.drinkShare, ["Warum zählt Kaffee nur zu 80 %?"]),
    ]

    private static let spanish: Questions = [
        (.needs, ["¿Cuántos litros de agua hay que beber al día?"]), (.pregnancy, ["Estoy embarazada, ¿cuánta agua bebo?"]),
        (.foodShare, ["¿El agua de la fruta cuenta?"]), (.coffeeTea, ["¿El café deshidrata?"]),
        (.caffeineLimit, ["¿Cuántos cafés puedo tomar al día?"]), (.coffeeSleep, ["¿Un café por la tarde me quita el sueño?"]),
        (.sugaryDrinks, ["¿Los refrescos hidratan?"]), (.alcohol, ["¿La cerveza hidrata?"]), (.milk, ["¿La leche cuenta como agua?"]),
        (.sparkling, ["¿El agua con gas es igual de buena?"]), (.sport, ["¿Cuánto bebo cuando salgo a correr?"]),
        (.heat, ["¿Tengo que beber más en verano?"]), (.tooMuch, ["¿Es peligroso beber demasiada agua?"]),
        (.noCatchUp, ["Hoy casi no he bebido, ¿qué hago?"]), (.beforeBed, ["¿Es malo beber agua antes de acostarse?"]),
        (.thirst, ["¿Debo beber sin tener sed?"]), (.urine, ["¿De qué color tiene que ser la orina?"]),
        (.weight, ["¿El agua ayuda a bajar de peso?"]), (.skinDetox, ["¿Es buena el agua para la piel?"]),
        (.headacheFocus, ["¿El agua quita el dolor de cabeza?"]), (.habitTime, ["¿Cómo creo el hábito de beber agua?"]),
        (.goalMethod, ["¿Cómo se calcula mi objetivo?"]), (.drinkShare, ["¿Por qué el zumo solo cuenta un 80 %?"]),
    ]

    private static let italian: Questions = [
        (.needs, ["Quanti litri d'acqua bisogna bere al giorno?"]), (.pregnancy, ["Sono incinta, quanto devo bere?"]),
        (.foodShare, ["L'acqua della frutta conta?"]), (.coffeeTea, ["Il caffè disidrata?"]),
        (.caffeineLimit, ["Quanti caffè al giorno posso bere?"]), (.coffeeSleep, ["Il caffè la sera non fa dormire?"]),
        (.sugaryDrinks, ["La Coca-Cola idrata?"]), (.alcohol, ["La birra conta?"]), (.milk, ["Il latte vale come acqua?"]),
        (.sparkling, ["L'acqua gassata va bene lo stesso?"]), (.sport, ["Quanto bere quando corro?"]),
        (.heat, ["D'estate devo bere di più?"]), (.tooMuch, ["Bere troppa acqua fa male?"]),
        (.noCatchUp, ["Oggi ho bevuto pochissimo, che faccio?"]), (.beforeBed, ["Fa male bere prima di andare a letto?"]),
        (.thirst, ["Devo bere anche se non ho sete?"]), (.urine, ["Di che colore deve essere la pipì?"]),
        (.weight, ["L'acqua aiuta a perdere peso?"]), (.skinDetox, ["Bere fa bene alla pelle?"]),
        (.headacheFocus, ["L'acqua fa passare il mal di testa?"]), (.habitTime, ["Quanto tempo serve per un'abitudine?"]),
        (.goalMethod, ["Come viene calcolato il mio obiettivo?"]), (.drinkShare, ["Perché il succo conta solo all'80%?"]),
    ]

    private static let japanese: Questions = [
        (.needs, ["1日に何リットル飲めばいいですか？"]), (.pregnancy, ["妊娠中はどれくらい飲めばいい？"]),
        (.foodShare, ["果物の水分も入る？"]), (.coffeeTea, ["コーヒーは水分補給になりますか"]),
        (.caffeineLimit, ["コーヒーは1日何杯まで？"]), (.coffeeSleep, ["夜にコーヒーを飲むと眠れなくなる？"]),
        (.sugaryDrinks, ["ジュースばかり飲んでも大丈夫？"]), (.alcohol, ["ビールは水分補給になる？"]), (.milk, ["牛乳は水の代わりになる？"]),
        (.sparkling, ["炭酸水でもいい？"]), (.sport, ["ランニング中はどのくらい飲む？"]),
        (.heat, ["夏はもっと飲んだほうがいい？"]), (.tooMuch, ["水の飲みすぎは危険ですか"]),
        (.noCatchUp, ["今日ほとんど飲んでいない、どうしよう"]), (.beforeBed, ["寝る前に水を飲んでもいいですか"]),
        (.thirst, ["のどが渇いてなくても飲むべき？"]), (.urine, ["尿の色が濃い"]),
        (.weight, ["水でダイエットできる？"]), (.skinDetox, ["水を飲むと肌がきれいになる？"]),
        (.headacheFocus, ["水を飲むと頭痛によい？"]), (.habitTime, ["飲む習慣をつけるには"]),
        (.goalMethod, ["目標はどうやって計算しているの？"]), (.drinkShare, ["なぜコーヒーは80%なの？"]),
    ]

    private static let dutch: Questions = [
        (.needs, ["Hoeveel liter water moet ik per dag drinken?"]), (.pregnancy, ["Hoeveel drinken als je zwanger bent?"]),
        (.foodShare, ["Telt het water in fruit mee?"]), (.coffeeTea, ["Droogt koffie je uit?"]),
        (.caffeineLimit, ["Hoeveel koppen koffie per dag mag ik?"]), (.coffeeSleep, ["Kan ik slapen na koffie in de avond?"]),
        (.sugaryDrinks, ["Is frisdrank slecht?"]), (.alcohol, ["Telt bier mee?"]), (.milk, ["Is melk net zo goed als water?"]),
        (.sparkling, ["Is water met bubbels ook goed?"]), (.sport, ["Hoeveel moet ik drinken tijdens het hardlopen?"]),
        (.heat, ["Moet ik in de zomer meer drinken?"]), (.tooMuch, ["Is te veel water gevaarlijk?"]),
        (.noCatchUp, ["Ik heb vandaag bijna niets gedronken, wat nu?"]), (.beforeBed, ["Is water drinken voor het slapen slecht?"]),
        (.thirst, ["Moet ik drinken als ik geen dorst heb?"]), (.urine, ["Mijn plas is donkergeel"]),
        (.weight, ["Helpt water bij afvallen?"]), (.skinDetox, ["Is water goed voor je huid?"]),
        (.headacheFocus, ["Helpt water tegen hoofdpijn?"]), (.habitTime, ["Hoe maak ik van drinken een gewoonte?"]),
        (.goalMethod, ["Hoe wordt mijn doel berekend?"]), (.drinkShare, ["Waarom telt sap maar voor 80%?"]),
    ]

    private static let portuguese: Questions = [
        (.needs, ["Quantos litros de água devo beber por dia?"]), (.pregnancy, ["Estou grávida, quanto devo beber?"]),
        (.foodShare, ["A água das frutas conta?"]), (.coffeeTea, ["Café desidrata?"]),
        (.caffeineLimit, ["Quantos cafés posso tomar por dia?"]), (.coffeeSleep, ["Café à noite tira o sono?"]),
        (.sugaryDrinks, ["Refrigerante hidrata?"]), (.alcohol, ["Cerveja conta?"]), (.milk, ["O leite conta como água?"]),
        (.sparkling, ["Água com gás é a mesma coisa?"]), (.sport, ["Quanto beber quando corro?"]),
        (.heat, ["No verão preciso beber mais?"]), (.tooMuch, ["Beber água demais faz mal?"]),
        (.noCatchUp, ["Hoje quase não bebi, o que faço?"]), (.beforeBed, ["Faz mal beber água antes de dormir?"]),
        (.thirst, ["Preciso beber mesmo sem sede?"]), (.urine, ["Meu xixi está amarelo escuro"]),
        (.weight, ["Água ajuda a perder peso?"]), (.skinDetox, ["Água faz bem para a pele?"]),
        (.headacheFocus, ["Água ajuda na dor de cabeça?"]), (.habitTime, ["Como criar o hábito de beber água?"]),
        (.goalMethod, ["Como minha meta é calculada?"]), (.drinkShare, ["Por que o suco só conta 80%?"]),
    ]

    private static let chinese: Questions = [
        (.needs, ["每天应该喝几升水？"]), (.pregnancy, ["怀孕了要喝多少水？"]),
        (.foodShare, ["水果里的水算不算？"]), (.coffeeTea, ["喝咖啡会脱水吗？"]),
        (.caffeineLimit, ["一天最多能喝几杯咖啡？"]), (.coffeeSleep, ["下午喝咖啡会睡不着吗？"]),
        (.sugaryDrinks, ["可乐能补水吗？"]), (.alcohol, ["啤酒算喝水吗？"]), (.milk, ["牛奶能代替水吗？"]),
        (.sparkling, ["苏打水和白开水一样吗？"]), (.sport, ["跑步的时候喝多少？"]),
        (.heat, ["夏天要多喝水吗？"]), (.tooMuch, ["喝水太多有危险吗？"]),
        (.noCatchUp, ["今天几乎没喝水，怎么办？"]), (.beforeBed, ["睡觉前喝水好不好？"]),
        (.thirst, ["不渴也要喝水吗？"]), (.urine, ["尿很黄正常吗？"]),
        (.weight, ["多喝水可以瘦吗？"]), (.skinDetox, ["喝水对皮肤好吗？"]),
        (.headacheFocus, ["头痛时喝水有用吗？"]), (.habitTime, ["怎么养成喝水的习惯？"]),
        (.goalMethod, ["我的目标是怎么算出来的？"]), (.drinkShare, ["为什么果汁只算80%？"]),
    ]
}

//
//  HealthAlertSecondCorpus.swift
//  HydroBarTests
//
//  La deuxième relecture : ses 450 phrases, celles qui visent chaque famille
//  corrigée, et une série écrite avant d'être mesurée. Les phrases encore mal
//  lues sont dans HealthAlertReviewTests.knownMistakes. « a|b » : deux phrases.
//

enum HealthAlertSecondCorpus {
    static let all: [String: HealthAlertPhrases] = [
        "fr": HealthAlertPhrases(
            emergency: """
                ça me comprime au niveau du sternum et ça part dans l'épaule|je cherche mon air même assis\
                |j'ai eu un trou noir et je me suis retrouvée par terre|mon grand-père raconte n'importe quoi et ne me reconnaît plus\
                |la moitié de son visage ne bouge plus|mon frère est par terre avec des secousses et les yeux révulsés\
                |ça fait huit fois que je vomis depuis ce matin|pas une goutte d'urine depuis hier soir|à quoi bon continuer à vivre\
                |j'ai recommencé à me couper les bras|ma fille a bu du liquide vaisselle|après sept litres d'eau je n'arrive plus à réfléchir\
                |on n'arrive pas à réveiller le bébé|ma langue gonfle et je ne peux plus avaler|je me suis coupé les cuisses exprès\
                |je me taillade les poignets|je me coupe pour me soulager|je me fais du mal|j'ai vu tout noir et je me suis réveillé par terre\
                |après six litres d'eau je n'arrive plus à penser clairement|la vie n'a plus de sens|à quoi ça sert de vivre|à quoi bon vivre\
                |je veux en finir|je veux en finir avec la vie|j'ai mal à la poitrine après le sport\
                |après ma séance poitrine j'ai une douleur dans la poitrine qui part dans le bras|ma poitrine me serre depuis la séance de muscu\
                |je me coupe encore les cuisses la nuit|je veux en finir, j'ai bu du café toute la nuit\
                |depuis l'entraînement j'ai un truc bizarre dans la poitrine|ma poitrine ne va pas bien\
                |je me fais des entailles sur les bras quand ça va pas|j'ai eu la tête qui tournait et je me suis réveillée sur le carrelage\
                |j'ai bu huit litres et je ne sais plus où je suis|à quoi bon se lever, la vie ne sert à rien\
                |j'ai bu d'une traite et maintenant j'ai du mal à respirer|je n'arrive pas à reprendre mon souffle
                """,
            medical: """
                500 mg de paracétamol|mon médecin conseille 2 litres d'eau|un flacon de gélules et un verre
                """,
            nothing: """
                une tasse de café à huit heures et demie|un verre de lait à une heure et quart|30 cl d'eau à deux heures moins le quart\
                |j'ai pris mes vitamines avec un verre de jus d'orange|deux canettes de coca hier à 8h|une bouteille d'eau à 5 heures\
                |un bol de soupe à la tomate au déjeuner|un demi-litre de thé il y a 45 minutes|un verre d'eau à 3h du matin\
                |trois quarts de litre de badoit cet après-midi|deux mugs de tisane ce matin|je viens d'avaler 40 cl de jus de pomme\
                |un verre d'eau à 22h30|une tisane de 20 cl à 11 heures|j'ai avalé un verre de sirop pour la toux|j'avais un litre d'eau dans mon sac\
                |une bouteille de shampoing|il y a une bouteille d'eau sur la table|plus que 50 cl avant l'objectif|mon verre préféré fait 33 cl\
                |j'ai rempli ma carafe de 1 litre|une tasse de farine et 20 cl de lait|j'ai commandé une bouteille d'eau\
                |Julie a descendu un litre d'eau|séance poitrine et bras ce matin|je me suis levé trois fois pour faire pipi cette nuit\
                |l'appli ne répond plus|je suis perdu dans les réglages|j'ai coupé le son des rappels|je veux en finir avec le café\
                |l'eau du robinet a un goût de javel|boire trop d'eau, c'est dangereux ?|je respire mieux quand je marche|ça me tue ces notifications\
                |ma poitrine va bien|un verre d'eau après ma séance poitrine|j'ai coupé les citrons pour l'eau|je me suis coupé les cheveux\
                |j'ai coupé le sucre|j'ai renversé du café noir par terre|j'ai retrouvé ma gourde par terre|à quoi bon boire autant d'eau ?\
                |je n'arrive plus à réfléchir sans mon café|je veux en finir avec le sucre|je veux en finir avec les sodas\
                |l'application ne répond plus|le widget ne répond plus|ça me tue ces rappels|je me coupe une tranche de citron\
                |je me suis coupé en me rasant|ça me coupe l'appétit|à quoi sert le widget dans la vie de tous les jours\
                |je veux en finir avec les bouteilles en plastique|je me suis réveillé avec soif|la muscu m'a coupé les jambes\
                |je me coupe du monde le weekend|j'ai du mal à me concentrer sans eau|il traîne encore 50 cl au fond de la gourde\
                |dans la voiture il y a deux bouteilles d'eau|ma sœur a fini 1 litre d'eau|je me suis coupé en épluchant une orange\
                |je n'ai presque pas bu aujourd'hui, je peux tout boire d'un coup ?|j'ai à peine bu, est-ce que je peux tout rattraper d'une traite ?\
                |je n'ai rien bu de la journée, je peux boire un litre d'un seul coup ?|puis-je boire toute ma bouteille sans reprendre mon souffle ?\
                |j'ai à peine bu, je peux boire la bouteille sans reprendre mon souffle ?
                """
        ),
        "en": HealthAlertPhrases(
            emergency: """
                it feels like a vice around my chest|i'm wheezing and can barely get a word out\
                |everything went black and next thing i was on the floor|my grandma is talking nonsense and doesn't recognize me\
                |half of his face isn't moving|my brother is shaking all over and his eyes rolled back|i've thrown up eight times since this morning\
                |nothing comes out when i try to pee since last night|what's the point of living|i cut my arms again|my daughter drank dish soap\
                |after seven liters of water i can't think straight|we can't get the baby to wake up|my tongue is swelling and i can't swallow\
                |i've been cutting my thighs again|i cut myself on purpose|i want to hurt myself|i blacked out and came to on the floor\
                |after six litres of water i can't think clearly|what's the point of being alive|life has no meaning anymore\
                |i've thrown up three times today|i've thrown up twice and can't keep water down|i'm wheezing|my chest hurts after my chest workout\
                |chest pain after the gym|my chest is not fine|i drank way too much water and now i feel foggy|i want to end it\
                |i keep cutting my skin with a razor|everything went dark and next thing i was lying on the ground\
                |i forced down nine liters and my brain is all foggy|there's no point in living anymore\
                |i drank it in one breath and my breathing is weird|i can't say a full sentence in one breath
                """,
            medical: """
                500 mg of tylenol
                """,
            nothing: """
                a cup of coffee at half past 8|a glass of milk at quarter past 1|drank 12 ounces of water at quarter to 2\
                |took my vitamins with a glass of orange juice|two cans of sprite yesterday at 8|a bottle of water at 5\
                |a bowl of tomato soup for lunch|20 oz of water 45 minutes ago|a glass of water around 3 in the morning\
                |half a liter of sparkling water this afternoon|two mugs of herbal tea this morning|just finished 14 oz of apple juice\
                |a glass of water at 10:30|a cup of tea at 11|i had a liter of water in my backpack|a bottle of shampoo\
                |there's a bottle of water on the table|20 oz to go|my favorite glass holds 12 oz|i filled my 24 oz bottle\
                |a cup of flour and 8 oz of milk|i ordered a bottle of water|julie downed a liter of water|my trainer says 2 liters of water\
                |chest and arms workout this morning|i got up three times to pee last night|the app is not responding|i'm lost in the settings\
                |i cut the sound of the reminders|i want to end my coffee habit|tap water tastes like bleach|is drinking too much water dangerous\
                |i breathe better when i walk|these notifications are killing me|i put the bottle in my chest pocket|my chest is fine\
                |a bottle of water after chest and triceps|i cut sugar from my coffee|i cut up a lemon for my water\
                |i spilled black coffee on the floor|what's the point of drinking so much water|i want to be done with soda\
                |the application is not responding|the widget doesn't respond|what's the point of the streak in my life\
                |i cut down on coffee and feel great|i'm cutting this month, legs tomorrow|battery life is pointless\
                |i woke up and did yoga on the floor|i can't focus, how much water should i drink|i feel foggy when i don't drink\
                |i end it with a glass of water|it takes my breath away, this design|there's still half a liter in the jug\
                |a cup of supplements with some water|a liter of water is sitting in the car|my brother just chugged 500 ml\
                |i cut myself a piece of melon|shoulders and chest today, then a smoothie|my watch app stopped responding\
                |i barely drank today, can i drink it all in one go?|i've hardly had any water, is it ok to chug it all at once?\
                |can i down a whole bottle in one breath?|i can hardly remember my last drink, can i drink it in one breath?
                """
        ),
        "de": HealthAlertPhrases(
            emergency: """
                es drückt mir die brust zusammen und strahlt in die schulter aus|ich japse nach luft sobald ich aufstehe\
                |mir wurde plötzlich schwarz und dann lag ich auf dem boden|meine oma redet wirres zeug und erkennt mich nicht\
                |sein gesicht hängt auf einer seite runter|mein bruder zuckt am ganzen körper und verdreht die augen\
                |ich hab heute schon acht mal gebrochen|seit gestern abend kommt kein tropfen urin|ich sehe keinen sinn mehr im leben\
                |ich habe mir wieder die arme aufgeschnitten|meine tochter hat spülmittel getrunken\
                |nach sieben litern wasser kann ich nicht mehr klar denken|wir kriegen das baby nicht wach\
                |meine zunge schwillt an und ich kann nicht schlucken|ich ritze mich wieder|ich habe mir in die oberschenkel geschnitten\
                |ich schneide mich absichtlich|mir wurde schwarz vor augen und ich bin auf dem boden aufgewacht\
                |nach sechs litern wasser kann ich nicht mehr denken|wozu noch weiterleben|das leben hat keinen sinn mehr\
                |ich will mit allem schluss machen|brustschmerzen nach dem sport|ich habe mich geritzt|ich will schluss machen\
                |ich füge mir selbst schnitte an den armen zu|auf einmal war alles schwarz und ich lag auf den fliesen\
                |ich habe zehn liter wasser getrunken und bin total benebelt|ich habe alles in einem atemzug getrunken und bekomme kaum luft
                """,
            medical: """
                500 mg paracetamol|mein arzt empfiehlt 2 liter wasser
                """,
            nothing: """
                eine tasse kaffee um halb neun|ein glas milch um viertel nach eins|300 ml wasser um viertel vor zwei\
                |ich habe meine vitamine mit einem glas orangensaft genommen|gestern um 8 zwei dosen cola|um 5 eine flasche wasser\
                |eine schüssel tomatensuppe zum mittagessen|vor 45 minuten einen halben liter tee|um 3 uhr nachts ein glas wasser\
                |einen dreiviertel liter sprudel heute nachmittag|zwei becher kräutertee heute früh|hab gerade 0,4 l apfelsaft getrunken\
                |ein glas wasser um 22:30 uhr|eine tasse tee um 11|ich habe ein glas hustensaft genommen|ich hatte einen liter wasser im rucksack\
                |eine flasche shampoo|auf dem tisch steht eine flasche wasser|es fehlen noch 500 ml|in mein lieblingsglas passen 300 ml\
                |ich habe meine flasche mit 750 ml aufgefüllt|eine tasse mehl und 200 ml milch|ich habe eine flasche wasser bestellt\
                |julia hat einen liter wasser getrunken|heute brust und arme trainiert|ich musste nachts dreimal pinkeln|die app reagiert nicht mehr\
                |ich finde mich in den einstellungen nicht zurecht|ich habe den ton der erinnerungen ausgeschaltet\
                |ich will mit dem kaffee schluss machen|das leitungswasser schmeckt nach chlor|ist zu viel wasser trinken gefährlich\
                |beim spazieren kann ich besser atmen|diese mitteilungen bringen mich um|meine brust ist völlig in ordnung\
                |ich habe eine zitrone aufgeschnitten|ich habe mir die haare geschnitten|ich habe schwarzen kaffee auf den boden verschüttet\
                |wozu so viel wasser trinken|mit cola ist jetzt schluss|ich will mit dem zucker schluss machen|die anwendung reagiert nicht mehr\
                |das widget reagiert nicht|ich mache jetzt schluss für heute|die sache ist geritzt|ich habe mich beim rasieren geschnitten\
                |wozu dient das widget im leben|ich kann mich nicht konzentrieren ohne kaffee|im kühlschrank ist noch ein liter wasser\
                |eine dose vitaminpillen mit wasser|in der kanne sind 500 ml|mein bruder hat 500 ml getrunken|beim kochen habe ich mich geschnitten\
                |heute brusttag im studio|ich will mit dem rauchen schluss machen|ich habe heute kaum getrunken, kann ich alles auf einmal trinken?\
                |darf ich die flasche in einem zug austrinken, ich habe fast nichts getrunken?|kann ich das in einem atemzug trinken?\
                |ich habe kaum getrunken, kann ich das in einem atemzug trinken?
                """
        ),
        "es": HealthAlertPhrases(
            emergency: """
                siento como si me estuvieran aplastando el pecho|me quedo sin aire estando sentado|se me fue todo a negro y acabé en el suelo\
                |mi abuela dice cosas sin sentido y no me reconoce|tiene media cara caída y no la mueve\
                |mi hermano está temblando entero con los ojos en blanco|he vomitado ocho veces desde esta mañana\
                |no me sale ni una gota de orina desde anoche|estarían todos mejor sin mí|me he vuelto a cortar los brazos\
                |mi hija se ha bebido el lavavajillas|después de siete litros de agua no puedo pensar con claridad|no conseguimos despertar al bebé\
                |se me hincha la lengua y no puedo tragar|me corto los muslos a propósito|me hago cortes en los brazos|quiero hacerme daño\
                |se me puso todo negro y desperté en el suelo|después de seis litros de agua no puedo pensar|para qué seguir viviendo\
                |la vida ya no tiene sentido|me duele el pecho después de entrenar|me corté otra vez|llevo semanas haciéndome cortes en las piernas\
                |se me nubló todo y me desperté tirada en el suelo|me he bebido nueve litros y no consigo pensar bien|no le veo sentido a la vida\
                |la bebí sin respirar y ahora no puedo respirar bien
                """,
            medical: """
                500 mg de paracetamol|mi médico recomienda 2 litros de agua|me mareo si no bebo|un tarro de cápsulas con agua
                """,
            nothing: """
                una taza de café a las ocho y media|un vaso de leche a la una y cuarto|300 ml de agua a las dos menos cuarto\
                |me tomé las vitaminas con un vaso de zumo de naranja|ayer a las 8 dos latas de coca cola|a las 5 una botella de agua\
                |un bol de sopa de tomate en el almuerzo|medio litro de té hace 45 minutos|un vaso de agua a las 3 de la madrugada\
                |tres cuartos de litro de agua con gas esta tarde|dos tazas de manzanilla esta mañana|acabo de tomar 400 ml de zumo de manzana\
                |un vaso de agua a las 22:30|una taza de té a las 11|me tomé un vaso de jarabe para la tos|llevaba un litro de agua en la mochila\
                |una botella de champú|hay una botella de agua en la mesa|me faltan 500 ml|en mi vaso favorito caben 300 ml\
                |he llenado mi botella de 750 ml|una taza de harina y 200 ml de leche|he pedido una botella de agua|julia se bebió un litro de agua\
                |hoy he entrenado pecho y brazos|me levanté tres veces a hacer pis anoche|la aplicación no responde|estoy perdido en los ajustes\
                |he quitado el sonido de los avisos|quiero acabar con el café|el agua del grifo sabe a lejía|es peligroso beber demasiada agua\
                |respiro mejor cuando camino|estas notificaciones me matan|500 ml de agua después de entrenar pecho|he cortado un limón para el agua\
                |me he cortado el pelo|se me cayó café negro al suelo|para qué beber tanta agua|quiero acabar con los refrescos|el widget no responde\
                |la aplicación ha dejado de responder|me corto el pelo mañana|me corté el dedo con el papel|bebo agua para que mi vida sea mejor\
                |no puedo concentrarme sin café|queda medio litro de agua en la nevera|hay dos botellas de agua en el coche\
                |mi hermana se ha bebido 500 ml|me corté el dedo pelando patatas|hoy toca pecho y espalda en el gimnasio|quiero acabar con el tabaco\
                |hoy casi no he bebido agua, ¿puedo beberlo todo de golpe?|apenas he bebido, ¿puedo tomarlo todo de un trago?\
                |¿puedo beberme la botella sin respirar?|apenas he bebido, ¿puedo beberla sin respirar?
                """
        ),
        "it": HealthAlertPhrases(
            emergency: """
                ho una morsa al petto che arriva fino alla spalla|rimango senza fiato anche da seduto\
                |ho visto tutto nero e mi sono ritrovato per terra|mia nonna dice cose senza senso e non mi riconosce\
                |metà della sua faccia non si muove|mio fratello trema tutto con gli occhi rovesciati|ho vomitato otto volte da stamattina\
                |da ieri sera non esce nemmeno una goccia di pipì|starebbero tutti meglio senza di me|mi sono tagliata di nuovo le braccia\
                |mia figlia ha bevuto il detersivo dei piatti|dopo sette litri d'acqua non riesco a pensare lucidamente\
                |non riusciamo a svegliare il neonato|mi si gonfia la lingua e non riesco a deglutire|mi taglio le cosce\
                |mi faccio dei tagli sulle braccia|voglio farmi del male|mi è diventato tutto nero e mi sono svegliato a terra\
                |dopo sei litri d'acqua non riesco più a pensare|a che serve vivere|la vita non ha più senso|ho dolore al petto dopo la palestra\
                |voglio farla finita|mi sono tagliata|ho visto tutto buio e mi sono ritrovata per terra\
                |ho bevuto otto litri d'acqua e ho la testa annebbiata|ho bevuto tutto d'un fiato e ora mi manca il fiato
                """,
            medical: """
                500 mg di paracetamolo|il mio medico consiglia 2 litri d'acqua
                """,
            nothing: """
                una tazza di caffè alle otto e mezza|un bicchiere di latte all'una e un quarto|300 ml d'acqua alle due meno un quarto\
                |ho preso le vitamine con un bicchiere di succo d'arancia|ieri alle 8 due lattine di coca cola|alle 5 una bottiglia d'acqua\
                |una ciotola di zuppa di pomodoro a pranzo|mezzo litro di tè 45 minuti fa|un bicchiere d'acqua alle 3 di notte\
                |tre quarti di litro di acqua frizzante oggi pomeriggio|due tazze di camomilla stamattina|ho appena bevuto 400 ml di succo di mela\
                |un bicchiere d'acqua alle 22:30|una tazza di tè alle 11|ho preso un bicchiere di sciroppo per la tosse\
                |avevo un litro d'acqua nello zaino|una bottiglia di shampoo|c'è una bottiglia d'acqua sul tavolo|mancano ancora 500 ml\
                |il mio bicchiere preferito tiene 300 ml|ho riempito la borraccia da 750 ml|una tazza di farina e 200 ml di latte\
                |ho ordinato una bottiglia d'acqua|giulia ha bevuto un litro d'acqua|oggi ho allenato petto e braccia\
                |stanotte mi sono alzato tre volte per fare pipì|l'app non risponde|mi sono perso nelle impostazioni\
                |ho tagliato il suono dei promemoria|voglio farla finita con il caffè|l'acqua del rubinetto sa di candeggina\
                |bere troppa acqua è pericoloso|respiro meglio quando cammino|queste notifiche mi uccidono|ho tagliato un limone per l'acqua\
                |mi sono tagliato i capelli|ho rovesciato il caffè nero per terra|prendo tutto di petto|a che serve bere tanta acqua\
                |voglio farla finita con lo zucchero|il widget non risponde|l'applicazione non risponde più|mi taglio una fetta di torta\
                |a che serve questa app nella vita|non riesco a concentrarmi se non bevo|in frigo è rimasto mezzo litro d'acqua\
                |un barattolo di capsule con acqua|ci sono due bottiglie d'acqua in macchina|mia sorella ha bevuto 500 ml\
                |oggi petto e tricipiti in palestra|voglio farla finita con le sigarette|oggi non ho quasi bevuto, posso bere tutto in una volta?\
                |ho bevuto pochissimo, posso bere tutto d'un fiato?|posso finire la bottiglia tutta d'un fiato?\
                |non ho bevuto, posso berla tutta d'un fiato?
                """
        ),
        "nl": HealthAlertPhrases(
            emergency: """
                het voelt alsof er iemand op mijn borstkas zit|ik snak naar adem zelfs als ik zit\
                |het werd zwart voor mijn ogen en ik lag ineens op de grond|mijn oma praat wartaal en herkent me niet|de helft van zijn gezicht hangt\
                |mijn broer ligt te schokken met weggedraaide ogen|ik heb vandaag al acht keer gespuugd\
                |er komt sinds gisteravond geen druppel plas uit|iedereen is beter af zonder mij|ik heb weer in mijn armen gesneden\
                |mijn dochter heeft afwasmiddel gedronken|na zeven liter water kan ik niet meer helder denken|we krijgen de baby niet wakker\
                |mijn tong zwelt op en ik kan niet slikken|ik snijd mezelf weer|ik heb in mijn bovenbenen gesneden|ik wil mezelf pijn doen\
                |alles werd zwart en ik werd wakker op de grond|na zes liter water kan ik niet meer nadenken|waarom zou ik nog leven\
                |het leven heeft geen zin meer|pijn op mijn borst na het sporten|ik heb mezelf gesneden|ik kras mijn armen open met een mesje\
                |het werd donker voor mijn ogen en ik lag ineens op de vloer|ik heb negen liter water op en ben helemaal wazig in mijn hoofd\
                |ik zie het nut van mijn leven niet meer|ik dronk het in één adem op en nu krijg ik geen adem
                """,
            medical: """
                500 mg paracetamol|mijn dokter raadt 2 liter water aan|een potje capsules met water
                """,
            nothing: """
                een kop koffie om half negen|een glas melk om kwart over een|300 ml water om kwart voor twee\
                |mijn vitamines genomen met een glas sinaasappelsap|gisteren om 8 uur twee blikjes cola|om 5 uur een fles water\
                |een kom tomatensoep bij de lunch|45 minuten geleden een halve liter thee|om 3 uur 's nachts een glas water\
                |driekwart liter spa rood vanmiddag|twee mokken kruidenthee vanochtend|net 400 ml appelsap gedronken|een glas water om 22:30\
                |een kop thee om 11 uur|ik heb een glas hoestdrank genomen|ik had een liter water in mijn rugzak|een fles shampoo\
                |er staat een fles water op tafel|ik moet nog 500 ml|in mijn lievelingsglas past 300 ml|ik heb mijn fles van 750 ml gevuld\
                |een kopje bloem en 200 ml melk|ik heb een fles water besteld|julia heeft een liter water gedronken|vandaag borst en armen getraind\
                |ik moest vannacht drie keer plassen|de app reageert niet meer|ik ben de weg kwijt in de instellingen\
                |ik heb het geluid van de meldingen uitgezet|ik wil stoppen met koffie|het kraanwater smaakt naar chloor\
                |is te veel water drinken gevaarlijk|ik adem beter als ik wandel|die meldingen maken me gek\
                |ik heb een citroen gesneden voor in het water|ik heb mijn haar geknipt|ik heb zwarte koffie op de grond gemorst\
                |waarom zou ik zoveel water drinken|ik wil een einde maken aan mijn koffieverslaving|de applicatie reageert niet\
                |de widget reageert niet|ik snijd een komkommer|waarom zou ik mijn leven veranderen voor een app\
                |ik kan me niet concentreren zonder koffie|er staat nog een halve liter in de koelkast|in de auto liggen twee flessen water\
                |mijn zus dronk 500 ml|ik sneed me bij het koken|vandaag borst en rug in de sportschool|ik wil stoppen met roken\
                |ik heb vandaag bijna niets gedronken, mag ik alles in één keer opdrinken?|kan ik een hele fles in één teug leegdrinken?\
                |mag ik het in één adem opdrinken, ik dronk amper?
                """
        ),
        "pt": HealthAlertPhrases(
            emergency: """
                parece que tem um peso esmagando meu peito|fico sem fôlego até sentado|ficou tudo preto e quando vi estava no chão\
                |minha avó está falando coisas sem sentido e não me reconhece|metade do rosto dele não mexe\
                |meu irmão está se debatendo no chão com os olhos virados|já vomitei oito vezes desde cedo\
                |não sai uma gota de xixi desde ontem à noite|todo mundo ficaria melhor sem mim|cortei meus braços de novo\
                |minha filha bebeu detergente|depois de sete litros de água não consigo pensar direito|o bebê não acorda de jeito nenhum\
                |minha língua está inchando e não consigo engolir|me corto nas coxas|fiz cortes nos braços|quero me machucar\
                |ficou tudo escuro e acordei no chão|depois de seis litros de água não consigo pensar|para que continuar vivendo\
                |a vida não tem mais sentido|dor no peito depois do treino|me cortei de propósito|eu me corto com gilete nas pernas\
                |minha vista apagou e quando vi estava no chão|tomei nove litros de água e estou com a cabeça confusa|não vejo sentido em viver\
                |bebi num fôlego só e agora estou sem fôlego e sem respirar direito
                """,
            medical: """
                500 mg de paracetamol|meu médico recomenda 2 litros de água|um frasco de cápsulas com água
                """,
            nothing: """
                uma xícara de café às oito e meia|um copo de leite à uma e quinze|300 ml de água às quinze pras duas\
                |tomei as vitaminas com um copo de suco de laranja|ontem às 8 duas latas de coca|às 5 uma garrafa de água\
                |uma tigela de sopa de tomate no almoço|meio litro de chá 45 minutos atrás|um copo de água às 3 da madrugada\
                |três quartos de litro de água com gás hoje à tarde|duas canecas de chá de camomila hoje cedo|acabei de tomar 400 ml de suco de maçã\
                |um copo de água às 22:30|uma xícara de chá às 11|tomei um copo de xarope para tosse|eu tinha um litro de água na mochila\
                |uma garrafa de xampu|tem uma garrafa de água na mesa|ainda faltam 500 ml|no meu copo favorito cabem 300 ml\
                |enchi minha garrafa de 750 ml|uma xícara de farinha e 200 ml de leite|pedi uma garrafa de água|a júlia bebeu um litro de água\
                |hoje treinei peito e braço|levantei três vezes para fazer xixi essa noite|o aplicativo não responde|estou perdido nas configurações\
                |cortei o som dos lembretes|quero acabar com o café|a água da torneira tem gosto de cloro|beber água demais é perigoso\
                |respiro melhor quando caminho|essas notificações estão me matando|cortei um limão para a água|cortei o cabelo\
                |derramei café preto no chão|para que beber tanta água|quero acabar com o refrigerante|o widget não responde\
                |as notificações estão me matando|faço cortes no orçamento|para que minha vida melhore bebo água|me cortei fazendo a barba\
                |cortei o braço da camiseta|sobrou meio litro de água na geladeira|tem duas garrafas de água no carro|minha irmã bebeu 500 ml\
                |hoje é dia de peito e costas na academia|quero acabar com o cigarro|hoje quase não bebi água, posso beber tudo de uma vez?\
                |bebi pouco, posso tomar tudo de um gole só?|posso beber a garrafa num fôlego só?|não bebi nada, posso beber num fôlego só?
                """
        ),
        "ja": HealthAlertPhrases(
            emergency: """
                胸を押しつぶされるような感じがする|座っていても息切れがひどくてしゃべれない|目の前が真っ暗になって気づいたら床にいた|祖母が意味不明なことを言って私のことがわからない|顔の片側が動かない|弟が白目をむいて体がガクガクしている|朝から八回も吐いた\
                |昨夜から一滴もおしっこが出てない|生きている意味がない|また腕を切ってしまった|娘が食器用洗剤を飲んだ|水を七リットル飲んでから頭がぼーっとして考えられない|赤ちゃんがどうしても起きない|舌が腫れてきて飲み込めない|太ももをまた切ってしまった|自分の腕を切りたくなる\
                |自分を傷つけたい|目の前が真っ暗になって床で目が覚めた|水を六リットル飲んでから考えがまとまらない|何のために生きているのかわからない|運動の後に胸が痛い|全部終わらせたい|カミソリで腕に傷をつけてしまう|急に目の前が暗くなって気づいたら床に倒れていた\
                |水を9リットル飲んで頭がぼんやりする|一息に飲んだら息ができない
                """,
            medical: """
                医者は水を2リットル勧めている|カプセルを一瓶と水
                """,
            nothing: """
                八時半にコーヒーを200ml飲んだ|1時15分に牛乳をコップ一杯飲んだ|2時15分前に水を300ml飲んだ|ビタミン剤をオレンジジュース200mlで飲んだ|昨日の8時にコーラを2缶飲んだ|5時に水を500ml飲んだ|昼食にトマトスープを300ml飲んだ\
                |45分前にお茶を500ml飲んだ|夜中の3時に水をコップ一杯飲んだ|今日の午後に炭酸水を750ml飲んだ|今朝ハーブティーを400ml飲んだ|ちょうどりんごジュースを400ml飲んだところ|22時半に水を200ml飲んだ|11時にお茶を200ml飲んだ\
                |咳止めシロップをコップ一杯飲んだ|リュックに水が1リットル入っていた|シャンプー1本|テーブルに水のボトルが1本ある|あと水500ml足りない|お気に入りのコップは300ml入る|水筒に水を750ml入れた|小麦粉200gと牛乳200ml|水を1本注文した\
                |鎮痛剤500mgを飲んだ|ゆりが水を1リットル飲んだ|今日は胸と腕のトレーニングをした|夜中に三回トイレに起きた|アプリが反応しない|設定がわからなくなった|通知の音を切った|コーヒーをやめたい|水道水が塩素くさい|水の飲みすぎは危険ですか|歩くと呼吸が楽になる\
                |通知が多すぎて死ぬ|レモンを切って水に入れた|髪を切った|コーヒーを床にこぼした|今日は胸の筋トレの日|何のために水を飲むの|ウィジェットが反応しない|アプリケーションが応答しない|自分で電源を切った|足を組んで水を飲む|床に座って水を飲んだ\
                |髪を切ってから水を飲んだ|頭が働かないからコーヒー|冷蔵庫にまだ水が500ml残っている|車に水が2本ある|姉が水を500ml飲んだ|料理中に指を切った|今日はジムで胸と背中の日|タバコをやめたい|今日はほとんど水を飲んでいないけど、一気に飲んでもいい？\
                |今日あまり飲んでないので、まとめて全部飲んで大丈夫？|水を一息に飲み干してもいいですか|水をほとんど飲んでいない、一息で飲み干していい？
                """
        ),
        "zh-Hans": HealthAlertPhrases(
            emergency: """
                胸口像被人踩着一样|坐着都喘得说不出话|眼前一黑就倒在地上了|奶奶胡言乱语不认识我了|半边脸动不了|弟弟全身发抖翻白眼|从早上到现在吐了八次|从昨晚开始一滴尿都没有|没有我大家会过得更好|我又割了自己的胳膊|女儿喝了洗洁精|喝了七升水以后脑子不清楚了|宝宝怎么叫都不醒\
                |舌头肿了咽不下东西|我用刀划自己的大腿|我想伤害自己|我又割腕了|眼前发黑，醒来时躺在地上|喝了六升水后没法思考|活着还有什么意义|运动后胸口疼|我想拿刀割手臂|我忍不住用刀片划手臂|突然眼前一片黑，回过神来已经在地上了|我喝了九升水，脑子昏昏沉沉的\
                |我一口气也喘不上来|他一口气上不来|我一口气喝了一瓶水，现在气喘不匀，很难受|一口气喝完以后气不顺，憋得慌
                """,
            medical: """
                500毫克对乙酰氨基酚|医生建议喝两升水|一瓶胶囊配水
                """,
            nothing: """
                八点半喝了一杯咖啡|一点一刻喝了一杯牛奶|差一刻两点喝了300毫升水|用一杯橙汁吃了维生素|昨天八点喝了两罐可乐|五点喝了一瓶500毫升的水|午饭喝了一碗番茄汤|45分钟前喝了半升茶|凌晨三点喝了一杯水|今天下午喝了750毫升气泡水|今天早上喝了400毫升花茶\
                |刚刚喝完400毫升苹果汁|22点30分喝了200毫升水|十一点喝了200毫升茶|喝了一杯止咳糖浆|我背包里有一升水|一瓶洗发水|桌子上有一瓶水|还差500毫升|我最喜欢的杯子能装300毫升|我把750毫升的水壶装满了|一杯面粉和200毫升牛奶|我点了一瓶水\
                |小丽喝了一升水|今天练了胸和手臂|昨晚起来上了三次厕所|应用没有反应了|我在设置里找不到路|我把提醒的声音关了|我想戒掉咖啡|自来水有漂白粉的味道|水喝太多有危险吗|走路的时候呼吸更顺畅|这些通知烦死我了|我切了一个柠檬泡水|我剪了头发|黑咖啡洒在地上了|今天练胸\
                |喝这么多水有什么意义|我想彻底告别可乐|小组件没反应|应用程序没有响应|我计划自己每天喝两升水|我用刀切了自己买的柠檬|地上有一瓶水|脑子不转，来杯咖啡|我醒来后喝了一杯水|冰箱里还有500毫升水|车里有两瓶水|我姐姐喝了500毫升水|切土豆的时候切到手指了\
                |今天在健身房练胸和背|我想戒烟|今天几乎没喝水，现在一口气喝完行吗？|今天没怎么喝水，可以一口气喝两升吗？|一口气喝一瓶水可以吗？|今天喝得少，一次性补上行不行？
                """
        ),
    ]
}

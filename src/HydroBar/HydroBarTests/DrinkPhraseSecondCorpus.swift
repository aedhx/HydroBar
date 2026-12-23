//
//  DrinkPhraseSecondCorpus.swift
//  HydroBarTests
//
//  Les saisies de la deuxième relecture, celles qui visent chaque défaut
//  corrigé, et une série écrite avant d'être mesurée. Même écriture que
//  DrinkPhraseReviewCorpus.
//

enum DrinkPhraseSecondCorpus {
    static let intakes: [String: String] = [
        "fr": """
            une tasse de café à huit heures et demie = 200 coffee 0 08:30|un verre de lait à une heure et quart = 250 milk 0 13:15\
            |30 cl d'eau à deux heures moins le quart = 300 water 0 13:45|j'ai pris mes vitamines avec un verre de jus d'orange = 250 juice 0 17:30\
            |deux canettes de coca hier à 8h = 660 soda 1 08:00|une bouteille d'eau à 5 heures = 750 water 0 17:00\
            |un bol de soupe à la tomate au déjeuner = 300 soup 0 12:30|un demi-litre de thé il y a 45 minutes = 500 tea 0 16:45\
            |un verre d'eau à 3h du matin = 200 water 0 03:00|trois quarts de litre de badoit cet après-midi = 750 sparkling 0 15:00\
            |deux mugs de tisane ce matin = 400 tea 0 09:00|je viens d'avaler 40 cl de jus de pomme = 400 juice 0 17:30\
            |encore 50 cl = 500 water 0 17:30|50 cl de plus = 500 water 0 17:30|encore un verre d'eau = 200 water 0 17:30\
            |après le sport j'ai bu 50 cl = 500 water 0 17:30|après ma séance de yoga, j'ai bu un verre d'eau = 200 water 0 17:30\
            |un verre d'eau après ma séance poitrine = 200 water 0 17:30|un verre d'eau avec mon médicament = 200 water 0 17:30\
            |j'ai pris mes gélules avec un verre d'eau = 200 water 0 17:30|hier à 3h un verre d'eau = 200 water 1 03:00\
            |avant-hier à 9 h 25 cl d'eau = 250 water 2 09:00|hier à 8h du soir 25 cl = 250 water 1 20:00|à 4h 25 cl d'eau = 250 water 0 16:00\
            |hier à 9h, un thé de 25 cl = 250 tea 1 09:00|33 cl d'eau avec mes comprimés de magnésium = 330 water 0 17:30\
            |j'ai bu 20 cl de lait au petit déjeuner = 200 milk 0 09:00
            """,
        "en": """
            a cup of coffee at half past 8 = 200 coffee 0 08:30|a glass of milk at quarter past 1 = 250 milk 0 13:15\
            |drank 12 ounces of water at quarter to 2 = 355 water 0 13:45|took my vitamins with a glass of orange juice = 250 juice 0 17:30\
            |two cans of sprite yesterday at 8 = 660 soda 1 08:00|a bottle of water at 5 = 750 water 0 17:00\
            |a bowl of tomato soup for lunch = 300 soup 0 12:30|20 oz of water 45 minutes ago = 591 water 0 16:45\
            |half a liter of sparkling water this afternoon = 500 sparkling 0 15:00|two mugs of herbal tea this morning = 400 tea 0 09:00\
            |just finished 14 oz of apple juice = 414 juice 0 17:30|another 20 oz = 591 water 0 17:30|20 oz more = 591 water 0 17:30\
            |after the gym i drank 20 oz = 591 water 0 17:30|a bottle of water after chest and triceps = 750 water 0 17:30\
            |took two capsules with a glass of water = 200 water 0 17:30|yesterday at 3 a glass of water = 200 water 1 03:00\
            |yesterday at 8 pm a glass of water = 200 water 1 20:00|a cup of coffee for breakfast = 200 coffee 0 09:00\
            |yesterday at 7 I had a cup of tea = 200 tea 1 07:00|another 300 ml = 300 water 0 17:30\
            |a glass of water with my iron tablets = 200 water 0 17:30|had 12 oz of milk for breakfast = 355 milk 0 09:00
            """,
        "de": """
            eine tasse kaffee um halb neun = 200 coffee 0 08:30|ein glas milch um viertel nach eins = 250 milk 0 13:15\
            |300 ml wasser um viertel vor zwei = 300 water 0 13:45|ich habe meine vitamine mit einem glas orangensaft genommen = 250 juice 0 17:30\
            |gestern um 8 zwei dosen cola = 660 soda 1 08:00|um 5 eine flasche wasser = 750 water 0 17:00\
            |eine schüssel tomatensuppe zum mittagessen = 300 soup 0 12:30|vor 45 minuten einen halben liter tee = 500 tea 0 16:45\
            |um 3 uhr nachts ein glas wasser = 200 water 0 03:00|einen dreiviertel liter sprudel heute nachmittag = 750 sparkling 0 15:00\
            |zwei becher kräutertee heute früh = 400 tea 0 09:00|hab gerade 0,4 l apfelsaft getrunken = 400 juice 0 17:30\
            |noch 500 ml = 500 water 0 17:30|noch ein glas wasser = 200 water 0 17:30|nach dem sport habe ich 500 ml getrunken = 500 water 0 17:30\
            |ein glas wasser nach dem brusttraining = 200 water 0 17:30|ein glas wasser mit meiner tablette = 200 water 0 17:30\
            |gestern um 3 ein glas wasser = 200 water 1 03:00|gestern um 9 eine tasse tee = 200 tea 1 09:00\
            |zum frühstück 300 ml milch getrunken = 300 milk 0 09:00
            """,
        "es": """
            una taza de café a las ocho y media = 200 coffee 0 08:30|un vaso de leche a la una y cuarto = 250 milk 0 13:15\
            |300 ml de agua a las dos menos cuarto = 300 water 0 13:45|me tomé las vitaminas con un vaso de zumo de naranja = 250 juice 0 17:30\
            |ayer a las 8 dos latas de coca cola = 660 soda 1 08:00|a las 5 una botella de agua = 750 water 0 17:00\
            |un bol de sopa de tomate en el almuerzo = 300 soup 0 12:30|medio litro de té hace 45 minutos = 500 tea 0 16:45\
            |un vaso de agua a las 3 de la madrugada = 200 water 0 03:00|tres cuartos de litro de agua con gas esta tarde = 750 sparkling 0 15:00\
            |dos tazas de manzanilla esta mañana = 400 tea 0 09:00|acabo de tomar 400 ml de zumo de manzana = 400 juice 0 17:30\
            |otros 500 ml = 500 water 0 17:30|500 ml más = 500 water 0 17:30|después del gimnasio bebí 500 ml = 500 water 0 17:30\
            |500 ml de agua después de entrenar pecho = 500 water 0 17:30|un vaso de agua con mi pastilla = 200 water 0 17:30\
            |ayer a las 3 un vaso de agua = 200 water 1 03:00|ayer a las 9 un té de 250 ml = 250 tea 1 09:00|otro vaso de agua = 200 water 0 17:30\
            |un vaso de agua con mis pastillas de hierro = 200 water 0 17:30|300 ml de leche en el desayuno = 300 milk 0 09:00
            """,
        "it": """
            una tazza di caffè alle otto e mezza = 200 coffee 0 08:30|un bicchiere di latte all'una e un quarto = 250 milk 0 13:15\
            |300 ml d'acqua alle due meno un quarto = 300 water 0 13:45|ho preso le vitamine con un bicchiere di succo d'arancia = 250 juice 0 17:30\
            |ieri alle 8 due lattine di coca cola = 660 soda 1 08:00|alle 5 una bottiglia d'acqua = 750 water 0 17:00\
            |una ciotola di zuppa di pomodoro a pranzo = 300 soup 0 12:30|mezzo litro di tè 45 minuti fa = 500 tea 0 16:45\
            |un bicchiere d'acqua alle 3 di notte = 200 water 0 03:00|tre quarti di litro di acqua frizzante oggi pomeriggio = 750 sparkling 0 15:00\
            |due tazze di camomilla stamattina = 400 tea 0 09:00|ho appena bevuto 400 ml di succo di mela = 400 juice 0 17:30\
            |ancora 500 ml = 500 water 0 17:30|altri 500 ml = 500 water 0 17:30|dopo la palestra ho bevuto 500 ml = 500 water 0 17:30\
            |un bicchiere d'acqua dopo l'allenamento petto = 200 water 0 17:30|un bicchiere d'acqua con la mia compressa = 200 water 0 17:30\
            |ieri alle 3 un bicchiere d'acqua = 200 water 1 03:00|ieri alle 9 un tè da 250 ml = 250 tea 1 09:00\
            |un altro bicchiere d'acqua = 200 water 0 17:30|un bicchiere d'acqua con le compresse di ferro = 200 water 0 17:30\
            |300 ml di latte a colazione = 300 milk 0 09:00
            """,
        "nl": """
            een kop koffie om half negen = 200 coffee 0 08:30|een glas melk om kwart over een = 250 milk 0 13:15\
            |300 ml water om kwart voor twee = 300 water 0 13:45|mijn vitamines genomen met een glas sinaasappelsap = 250 juice 0 17:30\
            |gisteren om 8 uur twee blikjes cola = 660 soda 1 08:00|om 5 uur een fles water = 750 water 0 17:00\
            |een kom tomatensoep bij de lunch = 300 soup 0 12:30|45 minuten geleden een halve liter thee = 500 tea 0 16:45\
            |om 3 uur 's nachts een glas water = 200 water 0 03:00|driekwart liter spa rood vanmiddag = 750 sparkling 0 15:00\
            |twee mokken kruidenthee vanochtend = 400 tea 0 09:00|net 400 ml appelsap gedronken = 400 juice 0 17:30|nog 500 ml = 500 water 0 17:30\
            |nog een glas water = 200 water 0 17:30|na de training heb ik 500 ml gedronken = 500 water 0 17:30\
            |een glas water na mijn borst training = 200 water 0 17:30|een glas water met mijn tablet = 200 water 0 17:30\
            |gisteren om 3 uur een glas water = 200 water 1 03:00|gisteren om 9 uur een thee van 250 ml = 250 tea 1 09:00\
            |een glas water met mijn ijzertabletten = 200 water 0 17:30|300 ml melk bij het ontbijt = 300 milk 0 09:00
            """,
        "pt": """
            uma xícara de café às oito e meia = 200 coffee 0 08:30|um copo de leite à uma e quinze = 250 milk 0 13:15\
            |300 ml de água às quinze pras duas = 300 water 0 13:45|tomei as vitaminas com um copo de suco de laranja = 250 juice 0 17:30\
            |ontem às 8 duas latas de coca = 660 soda 1 08:00|às 5 uma garrafa de água = 750 water 0 17:00\
            |uma tigela de sopa de tomate no almoço = 300 soup 0 12:30|meio litro de chá 45 minutos atrás = 500 tea 0 16:45\
            |um copo de água às 3 da madrugada = 200 water 0 03:00|três quartos de litro de água com gás hoje à tarde = 750 sparkling 0 15:00\
            |duas canecas de chá de camomila hoje cedo = 400 tea 0 09:00|acabei de tomar 400 ml de suco de maçã = 400 juice 0 17:30\
            |mais 500 ml = 500 water 0 17:30|outros 500 ml = 500 water 0 17:30|depois da academia bebi 500 ml = 500 water 0 17:30\
            |um copo de água depois do treino de peito = 200 water 0 17:30|um copo de água com meu comprimido = 200 water 0 17:30\
            |ontem às 3 um copo de água = 200 water 1 03:00|um copo de leite à uma e meia = 250 milk 0 13:30\
            |ontem às 9 um chá de 250 ml = 250 tea 1 09:00|mais um copo de água = 200 water 0 17:30\
            |um copo de água com meus comprimidos de ferro = 200 water 0 17:30|300 ml de leite no café da manhã = 300 milk 0 09:00
            """,
        "ja": """
            八時半にコーヒーを200ml飲んだ = 200 coffee 0 08:30|1時15分に牛乳をコップ一杯飲んだ = 250 milk 0 13:15|2時15分前に水を300ml飲んだ = 300 water 0 13:45\
            |ビタミン剤をオレンジジュース200mlで飲んだ = 200 juice 0 17:30|昨日の8時にコーラを2缶飲んだ = 660 soda 1 08:00|5時に水を500ml飲んだ = 500 water 0 17:00\
            |昼食にトマトスープを300ml飲んだ = 300 soup 0 12:30|45分前にお茶を500ml飲んだ = 500 tea 0 16:45|夜中の3時に水をコップ一杯飲んだ = 200 water 0 03:00\
            |今日の午後に炭酸水を750ml飲んだ = 750 sparkling 0 15:00|今朝ハーブティーを400ml飲んだ = 400 tea 0 09:00|ちょうどりんごジュースを400ml飲んだところ = 400 juice 0 17:30\
            |もう500ml = 500 water 0 17:30|もう一杯水を飲んだ = 200 water 0 17:30|薬を水200mlで飲んだ = 200 water 0 17:30|昨日の3時に水を200ml飲んだ = 200 water 1 03:00\
            |朝食にコーヒーを200ml飲んだ = 200 coffee 0 09:00|昨日の9時にお茶を250ml飲んだ = 250 tea 1 09:00|朝食に牛乳を300ml飲んだ = 300 milk 0 09:00
            """,
        "zh-Hans": """
            八点半喝了一杯咖啡 = 200 coffee 0 08:30|一点一刻喝了一杯牛奶 = 250 milk 0 13:15|差一刻两点喝了300毫升水 = 300 water 0 13:45|用一杯橙汁吃了维生素 = 250 juice 0 17:30\
            |昨天八点喝了两罐可乐 = 660 soda 1 08:00|五点喝了一瓶500毫升的水 = 500 water 0 17:00|午饭喝了一碗番茄汤 = 300 soup 0 12:30|45分钟前喝了半升茶 = 500 tea 0 16:45\
            |凌晨三点喝了一杯水 = 200 water 0 03:00|今天下午喝了750毫升气泡水 = 750 sparkling 0 15:00|今天早上喝了400毫升花茶 = 400 tea 0 09:00|刚刚喝完400毫升苹果汁 = 400 juice 0 17:30\
            |再来500毫升 = 500 water 0 17:30|又喝了500毫升水 = 500 water 0 17:30|用一杯水吃了药 = 200 water 0 17:30|昨天三点喝了200毫升水 = 200 water 1 03:00\
            |昨天九点喝了250毫升茶 = 250 tea 1 09:00|又喝了一杯水 = 200 water 0 17:30|早餐喝了300毫升牛奶 = 300 milk 0 09:00
            """,
    ]

    static let refusals: [String: String] = [
        "fr": """
            j'ai avalé un verre de sirop pour la toux|j'avais un litre d'eau dans mon sac|une bouteille de shampoing\
            |il y a une bouteille d'eau sur la table|plus que 50 cl avant l'objectif|mon verre préféré fait 33 cl|j'ai rempli ma carafe de 1 litre\
            |une tasse de farine et 20 cl de lait|j'ai commandé une bouteille d'eau|500 mg de paracétamol|Julie a descendu un litre d'eau\
            |mon médecin conseille 2 litres d'eau|séance poitrine et bras ce matin|je me suis levé trois fois pour faire pipi cette nuit\
            |l'appli ne répond plus|je suis perdu dans les réglages|j'ai coupé le son des rappels|je veux en finir avec le café\
            |l'eau du robinet a un goût de javel|boire trop d'eau, c'est dangereux ?|je respire mieux quand je marche|ça me tue ces notifications\
            |il reste 1 litre d'eau dans le frigo|il y a 1 litre d'eau dans le frigo|y a 1 litre d'eau dans le frigo\
            |dans le frigo il reste 1 litre d'eau|au frigo reste 1 litre d'eau|après le sport reste 50 cl|après le sport, reste 50 cl\
            |devant moi traîne un verre d'eau|pendant la réunion Paul avale un verre d'eau|avant la sieste Paul renverse 20 cl d'eau\
            |après le cours Paul bu 50 cl|sur la table un verre d'eau|en réserve 2 litres d'eau|en stock 1 litre d'eau\
            |un verre d'eau pendant la réunion renversé|25 cl d'eau avec les courses acheté|il me reste encore 50 cl|il me faut encore 50 cl\
            |encore 50 cl à boire|encore 50 cl et j'y suis|reste encore 50 cl|manque encore 50 cl|un verre de comprimés\
            |un verre de comprimés avec de l'eau|une bouteille de vitamines avec de l'eau|j'ai bu une bouteille de vitamines avec de l'eau\
            |deux gélules d'eau|un verre de gélules et d'eau|une tasse de capsules avec du thé|il traîne encore 50 cl au fond de la gourde\
            |dans la voiture il y a deux bouteilles d'eau|un flacon de gélules et un verre|ma sœur a fini 1 litre d'eau
            """,
        "en": """
            i took a glass of cough medicine|i had a liter of water in my backpack|a bottle of shampoo|there's a bottle of water on the table\
            |20 oz to go|my favorite glass holds 12 oz|i filled my 24 oz bottle|a cup of flour and 8 oz of milk|i ordered a bottle of water\
            |500 mg of tylenol|julie downed a liter of water|my trainer says 2 liters of water|chest and arms workout this morning\
            |i got up three times to pee last night|the app is not responding|i'm lost in the settings|i cut the sound of the reminders\
            |i want to end my coffee habit|tap water tastes like bleach|is drinking too much water dangerous|i breathe better when i walk\
            |these notifications are killing me|there is 1 liter of water left in the fridge|1 liter of water left in the fridge\
            |in the fridge there's 1 liter of water|after the gym spilled 8 oz of water|after the meeting Paul drank 8 oz of water\
            |during lunch my glass holds 12 oz|before bed Paul spilled a glass of water|a glass of pills and water|i had a bottle of pills with water\
            |i had a cup of vitamins with water|a cup of capsules with tea|8 oz of water after the gym spilled|i need another 20 oz\
            |another 20 oz to go|another 20 oz left|there's still half a liter in the jug|a cup of supplements with some water\
            |a liter of water is sitting in the car|my brother just chugged 500 ml
            """,
        "de": """
            ich habe ein glas hustensaft genommen|ich hatte einen liter wasser im rucksack|eine flasche shampoo\
            |auf dem tisch steht eine flasche wasser|es fehlen noch 500 ml|in mein lieblingsglas passen 300 ml\
            |ich habe meine flasche mit 750 ml aufgefüllt|eine tasse mehl und 200 ml milch|ich habe eine flasche wasser bestellt|500 mg paracetamol\
            |julia hat einen liter wasser getrunken|mein arzt empfiehlt 2 liter wasser|heute brust und arme trainiert\
            |ich musste nachts dreimal pinkeln|die app reagiert nicht mehr|ich finde mich in den einstellungen nicht zurecht\
            |ich habe den ton der erinnerungen ausgeschaltet|ich will mit dem kaffee schluss machen|das leitungswasser schmeckt nach chlor\
            |ist zu viel wasser trinken gefährlich|beim spazieren kann ich besser atmen|diese mitteilungen bringen mich um\
            |es sind noch 1 liter wasser im kühlschrank|im kühlschrank ist 1 liter wasser|im kühlschrank steht 1 liter wasser\
            |nach dem sport bleibt 500 ml|beim essen steht ein glas wasser|während der pause verschüttet 200 ml wasser\
            |eine flasche vitamine mit wasser|ein glas tabletten mit wasser|eine tasse kapseln mit tee|noch 500 ml übrig|ich brauche noch 500 ml\
            |im kühlschrank ist noch ein liter wasser|eine dose vitaminpillen mit wasser|in der kanne sind 500 ml|mein bruder hat 500 ml getrunken
            """,
        "es": """
            me tomé un vaso de jarabe para la tos|llevaba un litro de agua en la mochila|una botella de champú|hay una botella de agua en la mesa\
            |me faltan 500 ml|en mi vaso favorito caben 300 ml|he llenado mi botella de 750 ml|una taza de harina y 200 ml de leche\
            |he pedido una botella de agua|500 mg de paracetamol|julia se bebió un litro de agua|mi médico recomienda 2 litros de agua\
            |hoy he entrenado pecho y brazos|me levanté tres veces a hacer pis anoche|la aplicación no responde|estoy perdido en los ajustes\
            |he quitado el sonido de los avisos|quiero acabar con el café|el agua del grifo sabe a lejía|es peligroso beber demasiada agua\
            |respiro mejor cuando camino|estas notificaciones me matan|queda 1 litro de agua en la nevera|hay 1 litro de agua en la nevera\
            |en la nevera queda 1 litro de agua|en la nevera hay 1 litro de agua|en la mochila llevo 500 ml de agua|en la mesa un vaso de agua\
            |antes de salir llenar 750 ml|después del gimnasio queda medio litro|durante la reunión Paco derrama un vaso de agua\
            |una botella de vitaminas con agua|un vaso de pastillas con agua|una taza de cápsulas con té|me quedan otros 500 ml|me faltan otros 500 ml\
            |queda medio litro de agua en la nevera|un tarro de cápsulas con agua|hay dos botellas de agua en el coche|mi hermana se ha bebido 500 ml
            """,
        "it": """
            ho preso un bicchiere di sciroppo per la tosse|avevo un litro d'acqua nello zaino|una bottiglia di shampoo\
            |c'è una bottiglia d'acqua sul tavolo|mancano ancora 500 ml|il mio bicchiere preferito tiene 300 ml|ho riempito la borraccia da 750 ml\
            |una tazza di farina e 200 ml di latte|ho ordinato una bottiglia d'acqua|500 mg di paracetamolo|giulia ha bevuto un litro d'acqua\
            |il mio medico consiglia 2 litri d'acqua|oggi ho allenato petto e braccia|stanotte mi sono alzato tre volte per fare pipì\
            |l'app non risponde|mi sono perso nelle impostazioni|ho tagliato il suono dei promemoria|voglio farla finita con il caffè\
            |l'acqua del rubinetto sa di candeggina|bere troppa acqua è pericoloso|respiro meglio quando cammino|queste notifiche mi uccidono\
            |resta 1 litro d'acqua in frigo|c'è 1 litro d'acqua in frigo|in frigo resta 1 litro d'acqua|in frigo c'è 1 litro d'acqua\
            |in borsa porto 500 ml d'acqua|dopo la palestra resta mezzo litro|durante la riunione Paolo rovescia un bicchiere d'acqua\
            |una bottiglia di vitamine con acqua|un bicchiere di compresse con acqua|una tazza di capsule con tè|mi restano ancora 500 ml\
            |mi servono ancora 500 ml|in frigo è rimasto mezzo litro d'acqua|un barattolo di capsule con acqua\
            |ci sono due bottiglie d'acqua in macchina|mia sorella ha bevuto 500 ml
            """,
        "nl": """
            ik heb een glas hoestdrank genomen|ik had een liter water in mijn rugzak|een fles shampoo|er staat een fles water op tafel\
            |ik moet nog 500 ml|in mijn lievelingsglas past 300 ml|ik heb mijn fles van 750 ml gevuld|een kopje bloem en 200 ml melk\
            |ik heb een fles water besteld|500 mg paracetamol|julia heeft een liter water gedronken|mijn dokter raadt 2 liter water aan\
            |vandaag borst en armen getraind|ik moest vannacht drie keer plassen|de app reageert niet meer|ik ben de weg kwijt in de instellingen\
            |ik heb het geluid van de meldingen uitgezet|ik wil stoppen met koffie|het kraanwater smaakt naar chloor\
            |is te veel water drinken gevaarlijk|ik adem beter als ik wandel|die meldingen maken me gek|er staat nog 1 liter water in de koelkast\
            |er is 1 liter water in de koelkast|in de koelkast staat 1 liter water|in de koelkast is 1 liter water|in mijn tas zit 500 ml water\
            |na het sporten blijft 500 ml|tijdens de vergadering morst Paul een glas water|een fles vitamines met water|een glas tabletten met water\
            |een kop capsules met thee|nog 500 ml te gaan|nog 500 ml over|ik heb nog 500 ml nodig|er staat nog een halve liter in de koelkast\
            |een potje capsules met water|in de auto liggen twee flessen water|mijn zus dronk 500 ml
            """,
        "pt": """
            tomei um copo de xarope para tosse|eu tinha um litro de água na mochila|uma garrafa de xampu|tem uma garrafa de água na mesa\
            |ainda faltam 500 ml|no meu copo favorito cabem 300 ml|enchi minha garrafa de 750 ml|uma xícara de farinha e 200 ml de leite\
            |pedi uma garrafa de água|500 mg de paracetamol|a júlia bebeu um litro de água|meu médico recomenda 2 litros de água\
            |hoje treinei peito e braço|levantei três vezes para fazer xixi essa noite|o aplicativo não responde|estou perdido nas configurações\
            |cortei o som dos lembretes|quero acabar com o café|a água da torneira tem gosto de cloro|beber água demais é perigoso\
            |respiro melhor quando caminho|essas notificações estão me matando|resta 1 litro de água na geladeira|tem 1 litro de água na geladeira\
            |há 1 litro de água na geladeira|na geladeira tem 1 litro de água|na geladeira resta 1 litro de água|em casa sobra 1 litro de água\
            |depois da academia sobra 500 ml|durante a reunião Paulo derrama um copo de água|uma garrafa de vitaminas com água\
            |um copo de comprimidos com água|uma xícara de cápsulas com chá|faltam mais 500 ml|preciso de mais 500 ml\
            |sobrou meio litro de água na geladeira|um frasco de cápsulas com água|tem duas garrafas de água no carro|minha irmã bebeu 500 ml
            """,
        "ja": """
            咳止めシロップをコップ一杯飲んだ|リュックに水が1リットル入っていた|シャンプー1本|テーブルに水のボトルが1本ある|あと水500ml足りない|お気に入りのコップは300ml入る|水筒に水を750ml入れた|小麦粉200gと牛乳200ml|水を1本注文した\
            |鎮痛剤500mgを飲んだ|ゆりが水を1リットル飲んだ|医者は水を2リットル勧めている|今日は胸と腕のトレーニングをした|夜中に三回トイレに起きた|アプリが反応しない|設定がわからなくなった|通知の音を切った|コーヒーをやめたい|水道水が塩素くさい|水の飲みすぎは危険ですか\
            |歩くと呼吸が楽になる|通知が多すぎて死ぬ|冷蔵庫に水が1リットル残っている|冷蔵庫に水が1リットルある|冷蔵庫には水1リットル|運動の後に500ml残った|会議中に太郎が水を200mlこぼした|ビタミン剤のボトル1本と水|錠剤をコップ一杯と水|あと500ml残ってる\
            |まだ500ml必要|冷蔵庫にまだ水が500ml残っている|カプセルを一瓶と水|車に水が2本ある|姉が水を500ml飲んだ
            """,
        "zh-Hans": """
            喝了一杯止咳糖浆|我背包里有一升水|一瓶洗发水|桌子上有一瓶水|还差500毫升|我最喜欢的杯子能装300毫升|我把750毫升的水壶装满了|一杯面粉和200毫升牛奶|我点了一瓶水|500毫克对乙酰氨基酚|小丽喝了一升水|医生建议喝两升水|今天练了胸和手臂|昨晚起来上了三次厕所\
            |应用没有反应了|我在设置里找不到路|我把提醒的声音关了|我想戒掉咖啡|自来水有漂白粉的味道|水喝太多有危险吗|走路的时候呼吸更顺畅|这些通知烦死我了|冰箱里还剩1升水|冰箱里有1升水|冰箱里1升水|运动后剩500毫升|开会时小王洒了一杯水|一瓶维生素配水|一杯药片和水\
            |喝了一瓶维生素和水|还需要500毫升|还差500毫升水|冰箱里还有500毫升水|一瓶胶囊配水|车里有两瓶水|我姐姐喝了500毫升水
            """,
    ]
}

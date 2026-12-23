//
//  DrinkPhraseReviewCorpus.swift
//  HydroBarTests
//
//  Les saisies de la relecture, puis deux séries écrites avant d'être
//  mesurées. Mercredi 23 décembre 2026, 17 h 30, Paris ; touches d'eau de 200,
//  500 et 750 ml. « phrase = ml boisson jours-en-arrière heure » ; « ? » : la
//  quantité manque. « a|b » : deux phrases.
//

enum DrinkPhraseReviewCorpus {
    static let intakes: [String: String] = [
        "fr": """
            j'ai bu un grand verre d'eau ce matin = 200 water 0 09:00|je viens de finir ma gourde de 75 cl = 750 water 0 17:30\
            |deux cafés ce matin = ? coffee 0 09:00|un expresso à 14h = 40 coffee 0 14:00|une canette de coca à midi = 330 soda 0 12:30\
            |un demi-litre d'eau = 500 water 0 17:30|j'ai pris une grande tasse de tisane hier soir = 200 tea 1 20:00\
            |33cl de perrier = 330 sparkling 0 17:30|un litre et demi d'eau aujourd'hui = 1500 water 0 17:30\
            |un bol de soupe hier soir = 300 soup 1 20:00|verre de lait = 250 milk 0 17:30\
            |j'ai descendu une bouteille d'eau après le sport = 750 water 0 17:30|note un jus d'orange de 20 cl s'il te plaît = 200 juice 0 17:30\
            |trois verres d'eau = 600 water 0 17:30|1,5 L d'eau hier = 1500 water 1 12:00|ajoute 300 ml = 300 water 0 17:30\
            |j'ai bu deux tasses de thé vert il y a une heure = 400 tea 0 16:30|un quart de litre de lait = 250 milk 0 17:30\
            |j'me suis enfilé un verre d'eau gazeuse y'a dix minutes = 250 sparkling 0 17:20|cinquante centilitres d'eau à 8h30 = 500 water 0 08:30\
            |un café au lait dans un bol ce matin = 300 coffee 0 09:00|un verre d'eau avec mon médicament = 200 water 0 17:30\
            |j'ai bu un verre d'eau à trois heures et quart = 200 water 0 15:15|un verre d'eau à quatre heures moins le quart = 200 water 0 15:45\
            |la moitié d'une bouteille d'eau de 1,5 l = 750 water 0 17:30|2 x 25 cl d'eau = 500 water 0 17:30\
            |un verre d'eau vers 4 heures = 200 water 0 16:00|un verre d'eau cette nuit = 200 water 0 03:00|1.250 l d'eau = 1250 water 0 17:30\
            |vers deux heures et quart un café de 20 cl = 200 coffee 0 14:15|bu 33 cl d'eau à cinq heures moins dix = 330 water 0 16:50\
            |hier soir à 2h un verre d'eau = 200 water 0 02:00|un thé de 30 cl à 5h moins le quart = 300 tea 0 16:45\
            |j'ai descendu une bouteille de 50 cl à midi et demi = 500 water 0 12:30|25 cl d'eau à 11h = 250 water 0 11:00\
            |à 3h du matin j'ai bu 20 cl = 200 water 0 03:00|la nuit dernière j'ai bu 50 cl d'eau = 500 water 0 03:00\
            |un grand café de 30 cl vers 8 heures = 300 coffee 0 08:00|trois gorgées d'eau à l'instant = 60 water 0 17:30\
            |j'ai fini la bouteille de 1,5 l hier soir = 1500 water 1 20:00|une tisane de 25 cl à 22h hier = 250 tea 1 22:00\
            |40 cl d'eau pendant le déjeuner = 400 water 0 12:30
            """,
        "en": """
            just had a glass of water = 200 water 0 17:30|had a can of coke at lunch = 330 soda 0 12:30\
            |16 oz of water this morning = 473 water 0 09:00|i drank half a liter of water = 500 water 0 17:30\
            |two cups of coffee this morning = 400 coffee 0 09:00|8 ounces of milk = 237 milk 0 17:30|log 500ml = 500 water 0 17:30\
            |a shot of espresso at 2pm = 40 coffee 0 14:00|finished my 24 oz bottle = 710 water 0 17:30\
            |a bowl of chicken soup last night = 300 soup 1 20:00|pint of water = 473 water 0 17:30|had some tea an hour ago = ? tea 0 16:30\
            |twenty ounces of iced tea = 591 tea 0 17:30|drank 1.5 liters yesterday = 1500 water 1 12:00\
            |i chugged a bottle of water after the gym = 750 water 0 17:30|put me down for a cup of green tea at 10:30 = 200 tea 0 10:30\
            |a quarter liter of orange juice = 250 juice 0 17:30|33 cl of sparkling water = 330 sparkling 0 17:30\
            |had a mug of hot tea before bed last night = 200 tea 1 20:00|12 oz of sprite = 355 soda 0 17:30\
            |drank a couple glasses of water = 400 water 0 17:30|a glass of water with my medication = 200 water 0 17:30\
            |a glass of water at quarter past 3 = 200 water 0 15:15|a cup of tea at ten to four = 200 tea 0 15:50\
            |half a cup of coffee = 100 coffee 0 17:30|two and a half cups of tea = 500 tea 0 17:30|two 8 oz glasses of water = 473 water 0 17:30\
            |a glass of water at 3:15 = 200 water 0 15:15|a glass of water at quarter to five = 200 water 0 16:45\
            |drank 300 ml at twenty past two = 300 water 0 14:20|had a coffee of 200 ml at ten past 9 = 200 coffee 0 09:10\
            |last night at 1 I drank 250 ml = 250 water 0 01:00|a cup of tea at 5 to 4 = 200 tea 0 15:55|300 ml of juice at 11 = 300 juice 0 11:00\
            |drank 200 ml at 3 in the morning = 200 water 0 03:00|last night I drank 500 ml of water = 500 water 1 20:00\
            |finished the 1.5 l bottle last night = 1500 water 1 20:00|an herbal tea, 250 ml, yesterday at 10 pm = 250 tea 1 22:00\
            |400 ml of water at lunch = 400 water 0 12:30|drank a 500 ml bottle at half past one = 500 water 0 13:30
            """,
        "de": """
            ich hab grad ein glas wasser getrunken = 200 water 0 17:30|einen halben liter wasser = 500 water 0 17:30\
            |eine tasse kaffee heute morgen = 200 coffee 0 09:00|zwei gläser apfelschorle heute mittag = 500 juice 0 12:30\
            |ne dose cola = 330 soda 0 17:30|0,3 l sprudel = 300 sparkling 0 17:30|gestern abend eine schüssel suppe = 300 soup 1 20:00\
            |eine flasche wasser nach dem sport = 750 water 0 17:30|drei tassen grünen tee = 600 tea 0 17:30\
            |anderthalb liter wasser gestern = 1500 water 1 12:00|um 8 uhr 200 ml milch = 200 milk 0 08:00\
            |vor zwei stunden 250 ml orangensaft = 250 juice 0 15:30|trag 400 ml ein = 400 water 0 17:30\
            |einen espresso um halb drei = 40 coffee 0 14:30|ein viertelliter milch = 250 milk 0 17:30\
            |fünfhundert milliliter wasser = 500 water 0 17:30|hab nen tee getrunken = ? tea 0 17:30|ein glas leitungswasser = 200 water 0 17:30\
            |eine große tasse kräutertee heute nachmittag = 200 tea 0 15:00|einen schluck wasser = 20 water 0 17:30\
            |einen milchkaffee, 300 ml = 300 coffee 0 17:30|um viertel nach drei ein glas wasser = 200 water 0 15:15\
            |um viertel vor vier ein glas wasser = 200 water 0 15:45|um zehn nach drei ein glas wasser = 200 water 0 15:10\
            |um fünf vor halb vier ein glas wasser = 200 water 0 15:25|um drei viertel vier ein glas wasser = 200 water 0 15:45\
            |um 4 ein glas wasser = 200 water 0 16:00|ein großes glas wasser um zwei = 200 water 0 14:00\
            |um viertel nach zwei 200 ml kaffee getrunken = 200 coffee 0 14:15|um zehn vor fünf 330 ml wasser getrunken = 330 water 0 16:50\
            |gestern abend um 2 ein glas wasser = 200 water 0 02:00|um viertel vor fünf 300 ml tee = 300 tea 0 16:45\
            |um halb eins eine flasche wasser mit 500 ml getrunken = 500 water 0 12:30|250 ml wasser um 11 uhr = 250 water 0 11:00\
            |nachts um 3 habe ich 200 ml getrunken = 200 water 0 03:00|letzte nacht habe ich 500 ml wasser getrunken = 500 water 0 03:00\
            |ein großer kaffee mit 300 ml gegen 8 = 300 coffee 0 08:00|gestern abend die 1,5 l flasche ausgetrunken = 1500 water 1 20:00\
            |kräutertee 250 ml gestern um 22 uhr = 250 tea 1 22:00|400 ml wasser beim mittagessen = 400 water 0 12:30\
            |um halb zwei 500 ml getrunken = 500 water 0 13:30
            """,
        "es": """
            me acabo de beber un vaso de agua = 200 water 0 17:30|un café con leche esta mañana = ? coffee 0 09:00\
            |una lata de coca cola a mediodía = 330 soda 0 12:30|medio litro de agua = 500 water 0 17:30\
            |dos vasos de zumo de naranja = 500 juice 0 17:30|una taza de té a las cinco = 200 tea 0 17:00\
            |litro y medio de agua ayer = 1500 water 1 12:00|33 cl de agua con gas = 330 sparkling 0 17:30|un tazón de sopa anoche = 300 soup 1 20:00\
            |apunta 250 ml = 250 water 0 17:30|me tomé una botella de agua después de correr = 750 water 0 17:30\
            |hace media hora 300 ml de agua = 300 water 0 17:00|un cortado de 60 ml = 60 coffee 0 17:30|tres tazas de café hoy = 600 coffee 0 17:30\
            |cuarto de litro de leche = 250 milk 0 17:30|he bebido agua = ? water 0 17:30|un sorbo de agua = 20 water 0 17:30\
            |doscientos mililitros de té verde = 200 tea 0 17:30|a las 4 de la tarde un vaso de agua = 200 water 0 16:00\
            |una manzanilla esta tarde = ? tea 0 15:00|a las tres y cuarto un vaso de agua = 200 water 0 15:15\
            |a las cuatro menos cuarto un vaso de agua = 200 water 0 15:45|a las tres y diez un vaso de agua = 200 water 0 15:10\
            |once vasos de agua = 2200 water 0 17:30|hace un rato un vaso de agua = 200 water 0 17:30\
            |a las dos y cuarto bebí 200 ml de café = 200 coffee 0 14:15|a las cinco menos diez bebí 330 ml = 330 water 0 16:50\
            |anoche a las 2 un vaso de agua = 200 water 0 02:00|a las cinco menos cuarto 300 ml de té = 300 tea 0 16:45\
            |a las doce y media una botella de agua de 500 ml = 500 water 0 12:30|250 ml de agua a las 11 = 250 water 0 11:00\
            |a las 3 de la madrugada bebí 200 ml = 200 water 0 03:00|anoche bebí 500 ml de agua = 500 water 1 20:00\
            |un café grande de 300 ml sobre las 8 = 300 coffee 0 08:00|una infusión de 250 ml ayer a las 22 = 250 tea 1 22:00\
            |400 ml de agua en la comida = 400 water 0 12:30|a la una y media bebí 500 ml = 500 water 0 13:30
            """,
        "it": """
            ho appena bevuto un bicchiere d'acqua = 200 water 0 17:30|un caffè espresso stamattina = 40 coffee 0 09:00\
            |mezzo litro d'acqua = 500 water 0 17:30|una lattina di coca cola a pranzo = 330 soda 0 12:30|due tazze di tè = 400 tea 0 17:30\
            |un litro e mezzo d'acqua ieri = 1500 water 1 12:00|una scodella di minestra ieri sera = 300 soup 1 20:00\
            |250 ml di latte = 250 milk 0 17:30|segna 400 ml = 400 water 0 17:30|un bicchiere di succo d'arancia alle 8 = 250 juice 0 08:00\
            |una bottiglia d'acqua dopo la palestra = 750 water 0 17:30|un'ora fa 200 ml d'acqua = 200 water 0 16:30\
            |acqua frizzante 33 cl = 330 sparkling 0 17:30|un tè caldo oggi pomeriggio = ? tea 0 15:00|tre bicchieri d'acqua = 600 water 0 17:30\
            |trecento millilitri di tisana = 300 tea 0 17:30|un sorso d'acqua = 20 water 0 17:30|un quarto di litro di latte = 250 milk 0 17:30\
            |un cappuccino da 180 ml = 180 coffee 0 17:30|alle 16 un bicchiere d'acqua = 200 water 0 16:00\
            |mi sono scolato una bottiglietta d'acqua = 500 water 0 17:30|alle tre e un quarto un bicchiere d'acqua = 200 water 0 15:15\
            |alle quattro meno un quarto un bicchiere d'acqua = 200 water 0 15:45|alle tre e dieci un bicchiere d'acqua = 200 water 0 15:10\
            |alle 4 un bicchiere d'acqua = 200 water 0 16:00|poco fa un bicchiere d'acqua = 200 water 0 17:30\
            |alle due e un quarto ho bevuto 200 ml di caffè = 200 coffee 0 14:15|alle cinque meno dieci ho bevuto 330 ml = 330 water 0 16:50\
            |ieri sera alle 2 un bicchiere d'acqua = 200 water 0 02:00|alle cinque meno un quarto 300 ml di tè = 300 tea 0 16:45\
            |a mezzogiorno e mezzo una bottiglia d'acqua da 500 ml = 500 water 0 12:30|250 ml d'acqua alle 11 = 250 water 0 11:00\
            |alle 3 di notte ho bevuto 200 ml = 200 water 0 03:00|stanotte ho bevuto 500 ml d'acqua = 500 water 0 03:00\
            |un caffè grande da 300 ml verso le 8 = 300 coffee 0 08:00|una tisana da 250 ml ieri alle 22 = 250 tea 1 22:00\
            |400 ml d'acqua a pranzo = 400 water 0 12:30|all'una e mezza ho bevuto 500 ml = 500 water 0 13:30
            """,
        "nl": """
            ik heb net een glas water gedronken = 200 water 0 17:30|een halve liter water = 500 water 0 17:30\
            |kopje koffie vanochtend = 200 coffee 0 09:00|blikje cola bij de lunch = 330 soda 0 12:30|twee koppen thee = 400 tea 0 17:30\
            |anderhalve liter water gisteren = 1500 water 1 12:00|gisteravond een kom soep = 300 soup 1 20:00|glaasje melk = 250 milk 0 17:30\
            |zet er 300 ml bij = 300 water 0 17:30|om 8 uur een glas sinaasappelsap = 250 juice 0 08:00\
            |een flesje spa rood van een halve liter = 500 sparkling 0 17:30|een uur geleden 250 ml water = 250 water 0 16:30\
            |drie glazen water = 600 water 0 17:30|een slok water = 20 water 0 17:30|vanmiddag een mok thee = 200 tea 0 15:00\
            |tweehonderd milliliter karnemelk = 200 milk 0 17:30|een fles water na het sporten = 750 water 0 17:30|koffie gedronken = ? coffee 0 17:30\
            |een espresso om half drie = 40 coffee 0 14:30|33 cl bruiswater = 330 sparkling 0 17:30|een kwart liter melk = 250 milk 0 17:30\
            |om kwart over drie een glas water = 200 water 0 15:15|om kwart voor vier een glas water = 200 water 0 15:45\
            |om tien over drie een glas water = 200 water 0 15:10|om vijf voor half vier een glas water = 200 water 0 15:25\
            |om tien over half vier een glas water = 200 water 0 15:40|om 4 uur een glas water = 200 water 0 16:00\
            |om kwart over twee 200 ml koffie gedronken = 200 coffee 0 14:15|om tien voor vijf 330 ml gedronken = 330 water 0 16:50\
            |gisteravond om 2 uur een glas water = 200 water 0 02:00|om kwart voor vijf 300 ml thee = 300 tea 0 16:45\
            |om half een een fles water van 500 ml = 500 water 0 12:30|250 ml water om 11 uur = 250 water 0 11:00\
            |'s nachts om 3 uur 200 ml gedronken = 200 water 0 03:00|vannacht heb ik 500 ml water gedronken = 500 water 0 03:00\
            |een grote koffie van 300 ml rond 8 uur = 300 coffee 0 08:00|kruidenthee 250 ml gisteren om 22 uur = 250 tea 1 22:00\
            |400 ml water bij de lunch = 400 water 0 12:30|om half twee 500 ml gedronken = 500 water 0 13:30
            """,
        "pt": """
            acabei de beber um copo d'água = 200 water 0 17:30|meio litro de água = 500 water 0 17:30|um cafezinho hoje de manhã = ? coffee 0 09:00\
            |uma lata de refrigerante no almoço = 330 soda 0 12:30|duas xícaras de chá = 400 tea 0 17:30\
            |um litro e meio de água ontem = 1500 water 1 12:00|ontem à noite uma tigela de sopa = 300 soup 1 20:00|copo de leite = 250 milk 0 17:30\
            |anota 300 ml = 300 water 0 17:30|um copo de suco de laranja às 8 = 250 juice 0 08:00|350 ml de água com gás = 350 sparkling 0 17:30\
            |uma hora atrás bebi 250 ml de água = 250 water 0 16:30|três copos de água = 600 water 0 17:30|um gole de água = 20 water 0 17:30\
            |hoje à tarde uma caneca de chá = 200 tea 0 15:00|duzentos mililitros de leite = 200 milk 0 17:30\
            |uma garrafa de água depois da academia = 750 water 0 17:30|tomei um chá = ? tea 0 17:30\
            |há duas horas um sumo de 25 cl = 250 juice 0 15:30|um quarto de litro de leite = 250 milk 0 17:30\
            |um expresso às 14h30 = 40 coffee 0 14:30|às três e quinze um copo de água = 200 water 0 15:15\
            |às quinze para as quatro um copo de água = 200 water 0 15:45|às 4 um copo de água = 200 water 0 16:00\
            |um copo d'água agorinha = 200 water 0 17:30|um copo americano de água = 200 water 0 17:30\
            |às duas e quinze bebi 200 ml de café = 200 coffee 0 14:15|dez para as cinco bebi 330 ml = 330 water 0 16:50\
            |ontem à noite às 2 um copo de água = 200 water 0 02:00|às quinze para as cinco 300 ml de chá = 300 tea 0 16:45\
            |ao meio dia e meia uma garrafa de água de 500 ml = 500 water 0 12:30|250 ml de água às 11 = 250 water 0 11:00\
            |às 3 da madrugada bebi 200 ml = 200 water 0 03:00|ontem à noite bebi 500 ml de água = 500 water 1 20:00\
            |um café grande de 300 ml por volta das 8 = 300 coffee 0 08:00|uma infusão de 250 ml ontem às 22 = 250 tea 1 22:00\
            |400 ml de água no almoço = 400 water 0 12:30|às 13:30 bebi 500 ml = 500 water 0 13:30
            """,
        "ja": """
            水を一杯飲んだ = 200 water 0 17:30|コップ2杯の水 = 400 water 0 17:30|今朝コーヒーを200ml飲んだ = 200 coffee 0 09:00|お昼にコーラを1缶 = 330 soda 0 12:30\
            |水500ミリリットル = 500 water 0 17:30|ペットボトル1本の水を飲んだ = 500 water 0 17:30|昨日の夜スープを1杯飲んだ = 300 soup 1 20:00|8時に牛乳200ml = 200 milk 0 08:00\
            |1時間前に緑茶を250ml = 250 tea 0 16:30|午後3時にオレンジジュースを300ml = 300 juice 0 15:00|炭酸水350ml = 350 sparkling 0 17:30\
            |昨日水を1.5リットル飲んだ = 1500 water 1 12:00|お茶飲んだ = ? tea 0 17:30|麦茶を三百ミリ = 300 tea 0 17:30|エスプレッソを飲んだ = 40 coffee 0 17:30\
            |水を0.5リットル = 500 water 0 17:30|白湯を200cc = 200 water 0 17:30|さっき水飲んだ = ? water 0 17:30|コーヒー2杯 = 400 coffee 0 17:30\
            |三十分前に水を二百ml = 200 water 0 17:00|４００ｍｌ記録して = 400 water 0 17:30|3時15分に水を200ml飲んだ = 200 water 0 15:15|4時に水を200ml飲んだ = 200 water 0 16:00\
            |夜中に水を200ml飲んだ = 200 water 0 03:00|昼ごはんのときお茶を200ml飲んだ = 200 tea 0 12:30|水を二杯飲みました = 400 water 0 17:30|味噌汁を一杯飲んだ = 300 soup 0 17:30\
            |2時15分にコーヒーを200ml飲んだ = 200 coffee 0 14:15|5時10分前に水を330ml飲んだ = 330 water 0 16:50|昨日の夜2時に水を200ml飲んだ = 200 water 0 02:00\
            |4時45分にお茶300ml = 300 tea 0 16:45|12時半に水を500ml飲んだ = 500 water 0 12:30|11時に水250ml = 250 water 0 11:00|夜中の3時に200ml飲んだ = 200 water 0 03:00\
            |昨日の夜水を500ml飲んだ = 500 water 1 20:00|8時ごろコーヒーを300ml飲んだ = 300 coffee 0 08:00|昨日22時にハーブティー250ml = 250 tea 1 22:00\
            |昼食の時に水を400ml飲んだ = 400 water 0 12:30|1時半に水を500ml飲んだ = 500 water 0 13:30
            """,
        "zh-Hans": """
            我刚喝了一杯水 = 200 water 0 17:30|半升水 = 500 water 0 17:30|早上喝了一杯咖啡 = 200 coffee 0 09:00|中午一罐可乐 = 330 soda 0 12:30|两杯绿茶 = 400 tea 0 17:30\
            |昨天喝了一升半水 = 1500 water 1 12:00|昨晚一碗汤 = 300 soup 1 20:00|250毫升牛奶 = 250 milk 0 17:30|记录300毫升 = 300 water 0 17:30\
            |八点喝了一杯橙汁 = 250 juice 0 08:00|三百毫升苏打水 = 300 sparkling 0 17:30|一个小时前喝了两百毫升水 = 200 water 0 16:30|三杯水 = 600 water 0 17:30\
            |一口水 = 20 water 0 17:30|下午三点喝了200ml茶 = 200 tea 0 15:00|喝了茶 = ? tea 0 17:30|一瓶矿泉水 = 750 water 0 17:30|半小时前一杯温水 = 200 water 0 17:00\
            |五百ml白开水 = 500 water 0 17:30|一杯拿铁350毫升 = 350 coffee 0 17:30|三点一刻喝了一杯水 = 200 water 0 15:15|四点喝了一杯水 = 200 water 0 16:00\
            |半夜喝了一杯水 = 200 water 0 03:00|吃午饭的时候喝了一杯水 = 200 water 0 12:30|喝了二百五十毫升水 = 250 water 0 17:30|喝了1.5L水 = 1500 water 0 17:30\
            |喝了一斤水 = 500 water 0 17:30|两点一刻喝了200毫升咖啡 = 200 coffee 0 14:15|差十分五点喝了330毫升水 = 330 water 0 16:50|昨晚两点喝了200毫升水 = 200 water 0 02:00\
            |四点三刻喝了300毫升茶 = 300 tea 0 16:45|十二点半喝了500毫升水 = 500 water 0 12:30|11点喝了250毫升水 = 250 water 0 11:00|半夜三点喝了200毫升水 = 200 water 0 03:00\
            |昨晚喝了500毫升水 = 500 water 1 20:00|8点左右喝了300毫升咖啡 = 300 coffee 0 08:00|昨天22点喝了250毫升花草茶 = 250 tea 1 22:00|午饭时喝了400毫升水 = 400 water 0 12:30\
            |一点半喝了500毫升水 = 500 water 0 13:30
            """,
    ]

    static let refusals: [String: String] = [
        "fr": """
            je vais prendre un café|tu crois que 2 litres c'est trop ?|j'ai pas bu d'eau de la journée|mon fils a bu un verre de lait\
            |un café et un verre d'eau|il faut que je boive 2 litres|j'ai couru 5 km ce matin|j'ai fait cuire 500 g de pâtes dans un litre d'eau\
            |un verre de vin rouge au dîner|une bière de 50 cl|demain je bois 3 litres|j'aurais dû boire un verre d'eau|j'ai renversé un verre d'eau\
            |j'ai pris un verre hier soir avec des amis|un café avec un verre d'eau|un verre d'eau après 2 cafés|on a bu 2 litres d'eau\
            |j'ai vidé un verre d'eau dans le lavabo|il me reste 50 cl|j'ai acheté une bouteille d'eau|un litre d'eau avant ce soir|je bois 2 litres\
            |un verre d'eau pour Léa|ma gourde fait 75 cl|j'ai bu entre 1 et 2 litres|j'ai deux bouteilles de 1 litre au frigo\
            |j'ai encore 40 cl dans ma gourde|j'ai un café de 20 cl sur mon bureau|une bouteille de sirop pour la toux\
            |j'ai pris un verre avec mes collègues|il me reste 30 cl|ma tasse fait 25 cl|j'ai avalé un tube de cachets\
            |j'ai une carafe de 1 litre et demi à la maison|j'ai toujours 1 litre d'eau dans mon sac|j'ai acheté 6 bouteilles de 1,5 l\
            |un flacon de 25 cl de parfum|avec 1 litre d'eau on fait deux cafés|j'ai renversé 20 cl d'eau|mon verre contient 30 cl\
            |j'ai pris un pot avec un copain|3 cuillères de sirop de 5 ml|la bouteille de 50 cl est vide
            """,
        "en": """
            should i drink a glass of water|i'm gonna drink a liter tonight|my daughter drank a cup of milk|i didn't drink any water today\
            |coffee and a glass of orange juice|how much is 8 oz in ml|i ran 3 miles|i should've had a bottle of water\
            |my wife had two glasses of water|a glass of red wine with dinner|a pint of beer|i spilled a glass of water\
            |boil a liter of water for the pasta|remind me to drink 500 ml|i had a glass last night with friends|a coffee with a glass of water\
            |i bought a bottle of water|i have 20 oz left|a glass of water for my son|i have a 24 oz bottle|between 8 and 10 oz of water\
            |a glass of water every hour|i missed my glass of water|half my bottle spilled|i almost drank a liter\
            |i have two 1 liter bottles in the fridge|i still have 400 ml in my flask|i've got a 500 ml bottle|i have a cup of coffee on my desk\
            |took a bottle of cough syrup|had a glass with my coworkers|my cup is 250 ml|swallowed a cup of pills|i have a 1.5 liter pitcher at home\
            |i always have 1 liter of water in my bag|i bought 6 bottles of 1.5 l|a 250 ml bottle of perfume|i spilled 200 ml of water\
            |my glass holds 300 ml|had a pint with a buddy|3 spoons of syrup of 5 ml|the 500 ml bottle is empty|i have 3 glasses in the cupboard
            """,
        "de": """
            soll ich noch ein glas wasser trinken|ich werde heute abend einen liter trinken|mein mann hat ein glas wasser getrunken\
            |ich habe heute noch nichts getrunken|einen kaffee und ein glas wasser|wie viel ist ein glas|ich bin 10 kilometer gelaufen\
            |ich wollte eine flasche wasser trinken|ein glas rotwein zum essen|ein halber liter bier|erinner mich an 500 ml wasser\
            |ich koche zwei liter wasser für die nudeln|ich habe gestern abend ein glas mit freunden getrunken|ein kaffee mit einem glas wasser\
            |ich habe eine flasche wasser gekauft|wir haben zwei liter getrunken|ich habe fast einen liter getrunken|jeden tag zwei liter wasser\
            |noch 500 ml übrig|ein glas wasser für meinen sohn|ich habe zwei 1 liter flaschen im kühlschrank\
            |ich habe noch 400 ml in meiner trinkflasche|ich habe einen 500 ml becher|ich hab eine tasse kaffee vor mir\
            |eine flasche hustensaft genommen|ein glas mit meinen kollegen getrunken|meine tasse fasst 250 ml|ein glas tabletten geschluckt\
            |ich habe zu hause eine 1,5 l karaffe|ich habe immer 1 liter wasser in der tasche|ich habe 6 flaschen mit 1,5 l gekauft\
            |eine 250 ml flasche parfüm|ich habe 200 ml wasser verschüttet|mein glas fasst 300 ml|habe ich heute 2 liter getrunken\
            |3 löffel sirup mit 5 ml|die 500 ml flasche ist leer|mit freunden ein glas getrunken
            """,
        "es": """
            debería beber más agua|voy a beber un litro esta noche|mi hermana ha bebido un vaso de agua|no he bebido nada hoy\
            |un café y un vaso de agua|cuántos ml tiene un vaso|he corrido 8 kilómetros|quiero beber dos litros al día\
            |una copa de vino tinto en la cena|una cerveza de 33 cl|se me ha caído un vaso de agua|pon un litro de agua a hervir para la pasta\
            |tomé un vaso con amigos anoche|un café con un vaso de agua|he comprado una botella de agua|hemos bebido dos litros|casi bebo un litro\
            |me quedan 500 ml|un vaso de agua para mi hijo|cada día dos litros de agua|tengo dos botellas de 1 litro en la nevera\
            |todavía tengo 400 ml en la cantimplora|tengo un vaso de 500 ml|tengo una taza de café en la mesa|una botella de jarabe para la tos\
            |he tomado un vaso con mis compañeros|mi taza es de 250 ml|me tomé un frasco de pastillas|tengo una jarra de 1,5 l en casa\
            |siempre llevo 1 litro de agua|he comprado 6 botellas de 1,5 l|un frasco de perfume de 250 ml|he derramado 200 ml de agua\
            |en mi vaso caben 300 ml|3 cucharadas de jarabe de 5 ml|la botella de 500 ml está vacía|bebí un vaso con unos amigos
            """,
        "it": """
            dovrei bere di più|stasera bevo un litro|mia figlia ha bevuto un bicchiere di latte|oggi non ho bevuto niente\
            |un caffè e un bicchiere d'acqua|quanti ml ci sono in una tazza|ho corso 10 km|vorrei un bicchiere d'acqua\
            |un bicchiere di vino rosso a cena|una birra media da 40 cl|ho rovesciato un bicchiere d'acqua|metti a bollire due litri d'acqua\
            |ho preso un bicchiere ieri sera con amici|un caffè con un bicchiere d'acqua|ho comprato una bottiglia d'acqua|abbiamo bevuto due litri\
            |ho quasi bevuto un litro|mi mancano 500 ml|un bicchiere d'acqua per mio figlio|ogni giorno due litri d'acqua\
            |ho due bottiglie da 1 litro in frigo|ho ancora 400 ml nella borraccia|ho un bicchiere da 500 ml|ho una tazza di caffè sulla scrivania\
            |una bottiglia di sciroppo per la tosse|ho bevuto un bicchiere con i colleghi|la mia tazza è da 250 ml|ho preso un flacone di pastiglie\
            |ho una caraffa da 1,5 l a casa|ho sempre 1 litro d'acqua in borsa|ho comprato 6 bottiglie da 1,5 l|una bottiglia di profumo da 250 ml\
            |ho rovesciato 200 ml d'acqua|nel mio bicchiere ci stanno 300 ml|3 cucchiai di sciroppo da 5 ml|la bottiglia da 500 ml è vuota\
            |ho bevuto un bicchiere con amici
            """,
        "nl": """
            moet ik nog een glas water drinken|ik ga vanavond een liter drinken|mijn zoon heeft een glas melk gedronken|ik heb vandaag niks gedronken\
            |een koffie en een glas water|hoeveel ml zit er in een kopje|ik heb 10 kilometer gelopen|ik wil twee liter per dag drinken\
            |een glas rode wijn bij het eten|een biertje van 33 cl|ik heb een glas water omgegooid|kook twee liter water voor de pasta\
            |gisteravond een glas gedronken met vrienden|een koffie met een glas water|ik heb een fles water gekocht|we hebben twee liter gedronken\
            |ik heb bijna een liter gedronken|ik moet nog 500 ml|een glas water voor mijn zoon|elke dag twee liter water\
            |ik heb twee flessen van 1 liter in de koelkast|ik heb nog 400 ml in mijn bidon|ik heb een beker van 500 ml|ik heb een kop koffie voor me\
            |een fles hoestsiroop genomen|een glas gedronken met mijn collega's|mijn kop is 250 ml|een potje pillen geslikt\
            |ik heb thuis een karaf van 1,5 l|ik heb altijd 1 liter water in mijn tas|ik heb 6 flessen van 1,5 l gekocht|een flesje parfum van 250 ml\
            |ik heb 200 ml water gemorst|in mijn glas past 300 ml|3 lepels siroop van 5 ml|de fles van 500 ml is leeg|een glas gedronken met vrienden
            """,
        "pt": """
            será que devo beber mais um copo de água|vou beber um litro hoje à noite|minha filha bebeu um copo de leite|não bebi nada hoje\
            |um café e um copo de água|quantos ml tem um copo|corri 10 km|quero beber dois litros por dia|uma taça de vinho tinto no jantar\
            |uma cerveja de 600 ml|derrubei um copo de água|ferva dois litros de água para o macarrão|tomei um copo com amigos ontem à noite\
            |um café com um copo de água|comprei uma garrafa de água|a gente bebeu dois litros|quase bebi um litro|faltam 500 ml\
            |um copo de água para meu filho|todo dia dois litros de água|tenho duas garrafas de 1 litro na geladeira|ainda tenho 400 ml na garrafa\
            |tenho um copo de 500 ml|tenho uma xícara de café na mesa|uma garrafa de xarope para tosse|tomei um copo com meus colegas\
            |minha xícara tem 250 ml|tomei um frasco de comprimidos|tenho uma jarra de 1,5 l em casa|sempre levo 1 litro de água na bolsa\
            |comprei 6 garrafas de 1,5 l|um frasco de perfume de 250 ml|derramei 200 ml de água|no meu copo cabem 300 ml|3 colheres de xarope de 5 ml\
            |a garrafa de 500 ml está vazia|tomei um copo com amigos
            """,
        "ja": """
            水を飲んだほうがいい？|今夜1リットル飲むつもり|娘が牛乳を200ml飲んだ|今日は水を飲んでいない|コーヒーと水を一杯ずつ|コップ一杯は何ml|5キロ走った|水を飲みたい|赤ワインを一杯飲んだ|ビール500ml|水を一杯こぼした|パスタ用に水2リットルを沸かす\
            |夫がコーヒーを200ml飲んだ|友達と一杯飲んだ|昨日の夜一杯やった|水を買った|水を200ml飲めなかった|水を500ml残した|毎日水を2リットル飲む|息子に水を200mlあげた|水を200ml飲もうと思う|水を200ml飲むのを忘れた|水を200ml飲んだら教えて\
            |水を200ml飲むべき|冷蔵庫に1リットルのボトルが2本ある|水筒にまだ400ml残っている|500mlのコップを持っている|机の上にコーヒーが一杯ある|咳止めシロップを1本飲んだ|同僚と一杯飲んだ|私のカップは250mlです|薬を一瓶飲んだ\
            |家に1.5リットルのボトルがある|いつも水を1リットル持ち歩いている|1.5リットルのボトルを6本買った|250mlの香水|水を200mlこぼした|このコップには300ml入る|シロップを5ml飲んだ|500mlのボトルは空です
            """,
        "zh-Hans": """
            我该喝多少水|今晚我要喝一升水|我女儿喝了一杯牛奶|今天没喝水|一杯咖啡和一杯水|一杯是多少毫升|跑了五公里|我想喝水|晚饭喝了一杯红酒|一瓶啤酒500毫升|打翻了一杯水|烧两升水煮面|我老公喝了一杯咖啡|昨晚和朋友喝了一杯|买了500毫升水|我们喝了两升水\
            |忘了喝200毫升水|每天喝两升水|给儿子喝了200毫升水|喝完200毫升水提醒我|如果喝了200毫升水|打算喝200毫升水|应该喝200毫升水|水洒了200毫升|冰箱里有两瓶1升的水|我水壶里还有400毫升|我有一个500毫升的杯子|桌上有一杯咖啡|喝了一瓶止咳糖浆\
            |和同事喝了一杯|我的杯子是250毫升|吃了一瓶药片|家里有一个1.5升的水壶|我包里总有1升水|我买了6瓶1.5升的水|一瓶250毫升的香水|我洒了200毫升水|我的杯子能装300毫升|喝了5毫升糖浆|500毫升的瓶子空了
            """,
    ]
}

//
//  DrinkPhraseThirdCorpus.swift
//  HydroBarTests
//
//  Les saisies de la troisième relecture, puis « après le sport, un verre
//  d'eau ». Même écriture que DrinkPhraseReviewCorpus.
//

enum DrinkPhraseThirdCorpus {
    static let intakes: [String: String] = [
        "fr": """
            un grand café de 25 cl vers 10h = 250 coffee 0 10:00|après la course j'ai bu 75 cl d'eau = 750 water 0 17:30\
            |hier à 7h une tasse de thé = 200 tea 1 07:00|deux verres de jus de tomate ce midi = 500 juice 0 12:30\
            |avant-hier à 18h 50 cl d'eau = 500 water 2 18:00|bu 15 cl de lait il y a deux heures = 150 milk 0 15:30\
            |j'ai pris mon comprimé avec un verre d'eau = 200 water 0 17:30|hier soir à 9h un bol de bouillon = 300 soup 1 21:00\
            |après le sport un verre d'eau = 200 water 0 17:30|après la gym un verre d'eau = 200 water 0 17:30\
            |après la course un verre d'eau = 200 water 0 17:30|après la séance un verre d'eau = 200 water 0 17:30\
            |après ma séance de yoga 50 cl d'eau = 500 water 0 17:30|après le sport, 50 cl = 500 water 0 17:30\
            |avant le sport un verre d'eau = 200 water 0 17:30|hier après la course une bouteille d'eau = 750 water 1 12:00\
            |après le sport à 16h un demi-litre d'eau = 500 water 0 16:00
            """,
        "en": """
            after my run i drank 25 oz of water = 739 water 0 17:30|yesterday at 7 a cup of tea = 200 tea 1 07:00\
            |two glasses of tomato juice at noon = 500 juice 0 12:30|yesterday at 6 pm 16 oz of water = 473 water 1 18:00\
            |drank 5 oz of milk two hours ago = 148 milk 0 15:30|i took my pill with a glass of water = 200 water 0 17:30\
            |a bowl of broth last night at 9 = 300 soup 1 21:00|after the gym a glass of water = 200 water 0 17:30\
            |after my run 20 oz of water = 591 water 0 17:30|after yoga a cup of tea = 200 tea 0 17:30\
            |after the workout half a liter of water = 500 water 0 17:30|before my run a glass of water = 200 water 0 17:30
            """,
        "de": """
            ein großer kaffee mit 250 ml gegen 10 uhr = 250 coffee 0 10:00|nach dem laufen habe ich 750 ml wasser getrunken = 750 water 0 17:30\
            |gestern um 7 eine tasse tee = 200 tea 1 07:00|zwei gläser tomatensaft heute mittag = 500 juice 0 12:30\
            |vorgestern um 18 uhr 500 ml wasser = 500 water 2 18:00|vor zwei stunden 150 ml milch getrunken = 150 milk 0 15:30\
            |meine tablette mit einem glas wasser genommen = 200 water 0 17:30|gestern abend um 9 eine schüssel brühe = 300 soup 1 21:00\
            |nach dem sport ein glas wasser = 200 water 0 17:30|nach dem training 500 ml wasser = 500 water 0 17:30\
            |nach dem laufen eine flasche wasser = 750 water 0 17:30|vor dem sport ein glas wasser = 200 water 0 17:30
            """,
        "es": """
            un café grande de 250 ml sobre las 10 = 250 coffee 0 10:00|después de correr bebí 750 ml de agua = 750 water 0 17:30\
            |ayer a las 7 una taza de té = 200 tea 1 07:00|dos vasos de zumo de tomate a mediodía = 500 juice 0 12:30\
            |anteayer a las 18 h 500 ml de agua = 500 water 2 18:00|hace dos horas 150 ml de leche = 150 milk 0 15:30\
            |tomé mi pastilla con un vaso de agua = 200 water 0 17:30|anoche a las 9 un bol de caldo = 300 soup 1 21:00\
            |después del gimnasio un vaso de agua = 200 water 0 17:30|después de correr 500 ml de agua = 500 water 0 17:30\
            |después del deporte medio litro de agua = 500 water 0 17:30|antes de entrenar un vaso de agua = 200 water 0 17:30
            """,
        "it": """
            un caffè grande da 250 ml verso le 10 = 250 coffee 0 10:00|dopo la corsa ho bevuto 750 ml d'acqua = 750 water 0 17:30\
            |ieri alle 7 una tazza di tè = 200 tea 1 07:00|due bicchieri di succo di pomodoro a mezzogiorno = 500 juice 0 12:30\
            |l'altro ieri alle 18 mezzo litro d'acqua = 500 water 2 18:00|due ore fa 150 ml di latte = 150 milk 0 15:30\
            |ho preso la pastiglia con un bicchiere d'acqua = 200 water 0 17:30|ieri sera alle 9 una ciotola di brodo = 300 soup 1 21:00\
            |dopo lo sport un bicchiere d'acqua = 200 water 0 17:30|dopo la palestra mezzo litro d'acqua = 500 water 0 17:30\
            |dopo la corsa un bicchiere d'acqua = 200 water 0 17:30|dopo l'allenamento 500 ml d'acqua = 500 water 0 17:30
            """,
        "nl": """
            een grote koffie van 250 ml rond 10 uur = 250 coffee 0 10:00|na het hardlopen heb ik 750 ml water gedronken = 750 water 0 17:30\
            |gisteren om 7 uur een kop thee = 200 tea 1 07:00|twee glazen tomatensap vanmiddag = 500 juice 0 15:00\
            |eergisteren om 18 uur 500 ml water = 500 water 2 18:00|twee uur geleden 150 ml melk = 150 milk 0 15:30\
            |mijn pil ingenomen met een glas water = 200 water 0 17:30|gisteravond om 9 uur een kom bouillon = 300 soup 1 21:00\
            |na het sporten een glas water = 200 water 0 17:30|na de training 500 ml water = 500 water 0 17:30\
            |na het hardlopen een fles water = 750 water 0 17:30
            """,
        "pt": """
            um café grande de 250 ml por volta das 10 = 250 coffee 0 10:00|depois da corrida bebi 750 ml de água = 750 water 0 17:30\
            |ontem às 7 uma xícara de chá = 200 tea 1 07:00|dois copos de suco de tomate ao meio-dia = 500 juice 0 12:30\
            |anteontem às 18h 500 ml de água = 500 water 2 18:00|duas horas atrás 150 ml de leite = 150 milk 0 15:30\
            |tomei meu comprimido com um copo de água = 200 water 0 17:30|ontem à noite às 9 uma tigela de caldo = 300 soup 1 21:00\
            |depois do treino um copo de água = 200 water 0 17:30|depois da academia 500 ml de água = 500 water 0 17:30\
            |após a corrida um copo de água = 200 water 0 17:30
            """,
        "ja": """
            10時ごろコーヒーを250ml飲んだ = 250 coffee 0 10:00|ランニングの後に水を750ml飲んだ = 750 water 0 17:30|昨日の7時にお茶を200ml飲んだ = 200 tea 1 07:00\
            |お昼にトマトジュースを500ml飲んだ = 500 juice 0 12:30|おとといの18時に水を500ml飲んだ = 500 water 2 18:00|2時間前に牛乳を150ml飲んだ = 150 milk 0 15:30\
            |錠剤を水200mlで飲んだ = 200 water 0 17:30|昨夜9時にスープを300ml飲んだ = 300 soup 1 21:00|ジムの後に水を200ml飲んだ = 200 water 0 17:30\
            |ランニングの後に水を750ml飲んだ = 750 water 0 17:30|運動の後にコップ1杯の水 = 200 water 0 17:30|スポーツの後に水を500ml = 500 water 0 17:30
            """,
        "zh-Hans": """
            十点左右喝了250毫升咖啡 = 250 coffee 0 10:00|跑步后喝了750毫升水 = 750 water 0 17:30|昨天七点喝了200毫升茶 = 200 tea 1 07:00|中午喝了500毫升番茄汁 = 500 juice 0 12:30\
            |前天18点喝了500毫升水 = 500 water 2 18:00|两小时前喝了150毫升牛奶 = 150 milk 0 15:30|用200毫升水吃了药片 = 200 water 0 17:30|昨晚九点喝了一碗汤 = 300 soup 1 21:00\
            |运动后喝了一杯水 = 200 water 0 17:30|健身后喝了500毫升水 = 500 water 0 17:30|跑步之后一杯水 = 200 water 0 17:30
            """,
    ]

    static let refusals: [String: String] = [
        "fr": """
            sur la table il reste 50 cl d'eau|dans ma gourde il y a 75 cl|après la douche remplir 1 litre|j'ai jeté 20 cl de lait périmé\
            |un flacon de collyre de 10 ml|avant le dîner il manquait 40 cl|ma soeur m'a servi un verre d'eau|la carafe contient 1,5 l d'eau\
            |après le sport reste 50 cl|après la gym il reste 50 cl d'eau|après la douche remplir 1 litre|après le sport Paul a bu 50 cl\
            |après la course ma soeur a pris un verre d'eau|après le sport combien boire|après le sport un verre d'eau ?\
            |après la séance faut boire 50 cl|après le sport demain un verre d'eau|sport 50 cl|après le cours Paul a bu un verre d'eau\
            |après la course sac de 5 l
            """,
        "en": """
            there's 20 oz of water left on the table|my bottle has 24 oz in it|after the shower refill 32 oz|i threw out 8 oz of spoiled milk\
            |a 1 oz bottle of eye drops|before dinner i was 14 oz short|my sister poured me a glass of water|the pitcher holds 50 oz of water\
            |after the gym left 20 oz|after the shower refill 32 oz|after the gym my sister had a glass of water|after practice bring 20 oz\
            |at work two half liters at 4 and 20 oz|after my run how much water|gym 20 oz
            """,
        "de": """
            auf dem tisch stehen noch 500 ml wasser|in meiner flasche sind 750 ml|nach dem duschen 1 liter nachfüllen\
            |ich habe 200 ml saure milch weggeschüttet|ein fläschchen augentropfen mit 10 ml|vor dem abendessen fehlten 400 ml\
            |meine schwester hat mir ein glas wasser eingeschenkt|die karaffe fasst 1,5 l wasser|nach dem duschen 1 liter nachfüllen\
            |nach dem sport noch 500 ml übrig|nach dem training trank paul 500 ml|nach dem sport fehlen 500 ml
            """,
        "es": """
            en la mesa quedan 500 ml de agua|en mi botella hay 750 ml|después de la ducha rellenar 1 litro|he tirado 200 ml de leche caducada\
            |un frasco de colirio de 10 ml|antes de la cena faltaban 400 ml|mi hermana me sirvió un vaso de agua|la jarra tiene 1,5 l de agua\
            |después de la ducha rellenar 1 litro|después del gimnasio quedan 500 ml|después de correr mi hermana bebió un vaso de agua
            """,
        "it": """
            sul tavolo restano 500 ml d'acqua|nella mia borraccia ci sono 750 ml|dopo la doccia riempire 1 litro|ho buttato 200 ml di latte scaduto\
            |un flacone di collirio da 10 ml|prima di cena mancavano 400 ml|mia sorella mi ha versato un bicchiere d'acqua\
            |la caraffa contiene 1,5 l d'acqua|dopo la doccia riempire 1 litro|dopo la palestra restano 500 ml\
            |dopo la corsa mia sorella ha bevuto un bicchiere d'acqua
            """,
        "nl": """
            op tafel staat nog 500 ml water|in mijn fles zit 750 ml|na het douchen 1 liter bijvullen|ik heb 200 ml zure melk weggegooid\
            |een flesje oogdruppels van 10 ml|voor het avondeten kwam ik 400 ml tekort|mijn zus schonk me een glas water in|in de kan gaat 1,5 l water\
            |na het douchen 1 liter bijvullen|na het sporten resteert 500 ml|na de training dronk paul 500 ml
            """,
        "pt": """
            na mesa ainda tem 500 ml de água|na minha garrafa tem 750 ml|depois do banho encher 1 litro|joguei fora 200 ml de leite estragado\
            |um frasco de colírio de 10 ml|antes do jantar faltavam 400 ml|minha irmã me serviu um copo de água|a jarra tem 1,5 l de água\
            |depois do banho encher 1 litro|depois do treino sobram 500 ml|depois da corrida minha irmã bebeu um copo de água
            """,
        "ja": """
            テーブルの上に水が500ml残っている|水筒に750ml入っている|シャワーの後に1リットル補充する|腐った牛乳を200ml捨てた|目薬10mlのボトル|夕食前は400ml足りなかった|姉が水を一杯ついでくれた|ピッチャーには水が1.5リットル入る\
            |シャワーの後に1リットル補充|ジムの後に500ml残ってる|ランニングの後に娘が水を200ml飲んだ
            """,
        "zh-Hans": """
            桌上还剩500毫升水|水壶里有750毫升|洗完澡后加满1升|倒掉了200毫升变质的牛奶|一瓶10毫升眼药水|晚饭前还差400毫升|姐姐给我倒了一杯水|这个壶能装1.5升水|洗完澡后加满1升|运动后还剩500毫升|跑步后我妹妹喝了一杯水
            """,
    ]
}

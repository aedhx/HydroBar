//
//  DrinkPhraseParser+MoreWords.swift
//  HydroBarCore
//
//  Suite de `DrinkPhraseParser+Words` : japonais, néerlandais, portugais, chinois.
//

extension DrinkLexicon {
    // MARK: Néerlandais

    static let dutch = DrinkLexicon("nl", [
        .article: "een|'n|n|nog een|nog eentje", .number(0.5): "halve|de helft", .number(0.25): "kwart|een kwart", .number(0.75): "driekwart|drie kwart",
        .number(1.5): "anderhalve|anderhalf|een en een halve|een en een half", .number(2.5): "tweeënhalve|tweeënhalf|twee en een halve|twee en een half",
        .times: "keer|maal",
        .unit(1): "milliliter|milliliters|mililiter", .unit(10): "centiliter|centiliters", .unit(100): "deciliter|deciliters",
        .unit(1_000): "liter|liters|litertje",
        .ounce: "ounce|ounces", .pint: "pint|pints",
        .container(.glass): "glas|glazen|glaasje|glaasjes|waterglas", .container(.cup): "kop|kopje|koppen|kopjes|mok|mokken|beker|bekers",
        .container(.bowl): "kom|kommen|kommetje|soepkom|bord", .container(.can): "blikje|blikjes|blik|blikken", .container(.bottle): "fles|flessen",
        .container(.smallBottle): "flesje|flesjes|kleine fles|klein flesje", .container(.sip): "slok|slokken|slokje|slokjes",
        .container(.unknown): "kan|karaf|thermosfles|grote fles|pak|kannetje", .container(.flask): "bidon|drinkfles|dopper|waterfles",
        .drink("water"): "water|kraanwater|leidingwater|plat water|mineraalwater|spa blauw|kraan water",
        .drink("sparkling"): "bruisend water|spa rood|bruiswater|spuitwater|koolzuurhoudend water|water met bubbels|sodawater|water met prik",
        .drink("tea"): "thee|kruidenthee|groene thee|zwarte thee|muntthee|ijsthee|kamillethee|rooibosthee|theetje|gemberthee|matcha",
        .drink("coffee"): """
            koffie|koffies|bakkie|koffie verkeerd|filterkoffie|ijskoffie|cafeïnevrije koffie|zwarte koffie|bakkie koffie|koffietje|decafé|koffie met melk
            """,
        .drink("milk"): "melk|karnemelk|havermelk|sojamelk|amandelmelk|volle melk|halfvolle melk|magere melk|kokosmelk",
        .drink("juice"): "sap|sapje|sinaasappelsap|appelsap|jus d'orange|jus|vruchtensap|tomatensap|druivensap|verse jus",
        .drink("soda"): "frisdrank|fris|limonade|sinas|cola light|cola zero|colaatje|ice tea|cassis|tonic",
        .drink("soup"): "soep|bouillon|tomatensoep|groentesoep|kippensoep|soepje",
        .flavour: """
            groene|groen|zwarte|zwart|munt|citroen|sinaasappel|appel|honing|suiker|zonder suiker|zonder melk|gember|light|zero|vanille|komkommer|aardbei\
            |kip
            """,
        .pill: """
            medicijn|medicijnen|medicatie|pil|pillen|tablet|tabletten|vitamine|vitamines|paracetamol|antibiotica|supplement|capsule|capsules|pilletje\
            |pilletjes|tabletje|tabletjes|supplementen
            """,
        .filler: """
            ik|de|het|mijn|m'n|deze|dit|net|zojuist|daarnet|zonet|nu|al|nog|voeg|toe|toevoegen|noteer|noteren|registreer|zet|erbij|alsjeblieft|aub\
            |graag|bedankt|dank je|hoi|hallo|dus|eh|uh|nou|oké|ongeveer|circa|zo'n|maar|ook|toen|daarna|ander|andere|groot|grote|klein|kleine|koud|koude\
            |warm|warme|heet|hete|vers|verse|vol|volle|heel|hele|in totaal|totaal|samen|helemaal|uit|thuis|op kantoor|op het werk|op mijn werk\
            |in de sportschool|elk|per stuk|lekker|lekkere|ijs|ijskoud|ijskoude|extra|lauw|flink|flinke|leeg|in één keer\
            |zet er|doe er
            """,
        .link: "van|à|met elk", .and: "en|plus", .with: "met",
        .around: "na|na het|voor het slapen|voor het slapengaan|voor het eten|voor het sporten|bij|zonder",
        .drank: "gedronken|dronk ik|ik dronk|opgedronken|leeggedronken|net gedronken|gedronke|op", .had: "gehad", .took: "genomen|ingenomen|ik nam|nam ik",
        .drinking: "ik drink|drink|aan het drinken|ben aan het drinken",
        .day(0): "vandaag", .day(1): "gisteren", .day(2): "eergisteren", .dayPart(0, .morning): "vanochtend|vanmorgen|deze ochtend",
        .dayPart(0, .noon): "vanmiddag om 12 uur", .dayPart(0, .afternoon): "vanmiddag|deze middag", .dayPart(0, .evening): "vanavond|deze avond",
        .dayPart(1, .morning): "gisterochtend|gistermorgen|gisteren ochtend|gisteren morgen", .dayPart(1, .afternoon): "gistermiddag|gisteren middag",
        .dayPart(1, .evening): "gisteravond|gisteren avond|gisterenavond", .meal(.morning): "ontbijt|het ontbijt|bij het opstaan|na het opstaan",
        .meal(.noon): "tussen de middag|lunch|de lunch|het middageten|rond het middaguur", .meal(.evening): "avondeten|het avondeten|diner|het diner",
        .part(.morning): "ochtend|'s ochtends|'s morgens|s ochtends|in de ochtend", .part(.afternoon): "'s middags|s middags|in de middag|middag",
        .part(.evening): "avond|'s avonds|s avonds|in de avond", .ago: "geleden", .at: "om|rond|tegen|omstreeks",
        .minute: "min|minuut|minuten|minuutjes",
        .hour: "uur|uurtje|u|h", .hourSpan: "uren", .dayUnit: "dag|dagen", .halfTo: "half",
        .person: """
            moeder|vader|mama|papa|zoon|dochter|man|vrouw|vriend|vriendin|vrienden|broer|zus|kind|kinderen|baby|kat|hond|collega|collega's|baas|familie\
            |gezin|ouders|oma|opa|buurman|buurvrouw|partner
            """,
        .refusal(.question): "hoeveel|hoe|wat|wanneer|waarom|welke|welk|mag ik|kan ik|moet ik|is|zijn|telt",
        .refusal(.negation): "niet|geen|niks|niets|nooit|nee|nog niet|nog geen",
        .refusal(.thirdPerson): """
            hij|zij|ze|wij|we|jij|je|jullie|u heeft|heeft|hebben|hebt|had|dronk|dronken|drinkt|zijn moeder|haar|hun|ons|onze|voor|voor mijn|iemand|hem|die\
            |dat
            """,
        .refusal(.future): """
            ga|gaat|gaan|zal|zou|wil|wou|moet|moeten|drinken|te drinken|nemen|morgen|overmorgen|straks|later|binnenkort|volgende|herinner|doel|zin|nodig\
            |wilde\
            |voor vanavond|tegen vanavond
            """,
        .refusal(.otherDrink): """
            bier|biertje|biertjes|bieren|pils|pilsje|wijn|wijntje|rode wijn|witte wijn|alcohol|borrel|jenever|likeur|chocolademelk|chocomel|chocola\
            |warme chocolademelk|siroop|olie|azijn|room|yoghurt|energiedrank|energy drink|cider|glühwein|rosé|advocaat|kokoswater|milkshake
            """,
        .part(.smallHours): "'s nachts|s nachts|nacht|in de nacht|midden in de nacht",
        .dayPart(0, .smallHours): "vannacht|afgelopen nacht|vorige nacht",
        .owns: "heb",
        .lasting: "in",
        .clock(.one): "om een uur|rond een uur",
        .asks: "heb ik",
        .during: "tijdens",
        .refusal(.unclear): """
            blijft|blijven|over|staat|staan|ligt|liggen|zit|past|passen|bevat|morst|gemorst|gekocht|besteld|gevuld|bijgevuld|ingeschonken|weggegooid\
            |vergeten|tekort|koelkast|voorraad
            """,
    ])

    // MARK: Portugais

    static let portuguese = DrinkLexicon("pt", [
        .article: "um|uma|uns|umas|outro|outra|mais um|mais uma", .number(0.5): "meio|meia|metade|a metade", .number(0.25): "um quarto|quarto",
        .number(0.75): "três quartos",
        .andHalf: "e meio|e meia", .times: "vezes",
        .unit(1): "mililitro|mililitros", .unit(10): "centilitro|centilitros", .unit(100): "decilitro|decilitros", .unit(1_000): "litro|litros",
        .ounce: "onça|onças", .pint: "pint|pints|pinta",
        .container(.glass): "copo|copos|copinho|copão|copo americano|copos americanos",
        .container(.cup): "xícara|xícaras|xicara|chávena|chávenas|caneca|canecas",
        .container(.bowl): "tigela|tigelas|prato|taça de sopa",
        .container(.can): "lata|latas|latinha|latinhas", .container(.bottle): "garrafa|garrafas",
        .container(.smallBottle): "garrafinha|garrafinhas|garrafa pequena|garrafas pequenas|pequena garrafa", .container(.sip): "gole|goles|golinho|golada",
        .container(.flask): "squeeze|cantil", .container(.unknown): "jarra|garrafão|garrafa térmica|garrafa grande|jarro|caixinha|bica|bule",
        .drink("water"): "água|águas|dagua|água da torneira|água mineral|água sem gás|aguinha|água natural",
        .drink("sparkling"): "água com gás|água gaseificada|agua das pedras|dagua com gas|água mineral com gás",
        .drink("tea"): "chá|chás|infusão|infusões|chá verde|chá preto|chá gelado|chá mate|mate|chimarrão|camomila|chazinho|matcha",
        .drink("coffee"): "café|cafés|cafezinho|cafezinhos|café com leite|café preto|café coado|pingado|descafeinado|galão|meia de leite|café gelado|carioca",
        .drink("milk"): "leite|leite de amêndoas|leite de soja|leite de aveia|leite de coco|leite integral|leite desnatado|leite magro|leite meio gordo",
        .drink("juice"): "suco|sucos|sumo|sumos|suquinho|suco de laranja|sumo de laranja|suco natural",
        .drink("soda"): "refrigerante|refrigerantes|refri|refris|guaraná|limonada|gasosa|coca zero|cocacola|água tônica|água tónica",
        .drink("soup"): "sopa|sopas|caldo|canja|sopa de legumes|caldo verde|caldinho",
        .flavour: """
            verde|preto|hortelã|limão|laranja|maçã|uva|tomate|abacaxi|ananás|pêssego|pera|manga|morango|cenoura|mel|açúcar|sem açúcar|sem leite|gengibre\
            |light|zero|baunilha|maracujá|acerola|caju|melancia|frango|legumes|pepino
            """,
        .pill: """
            remédio|remédios|medicamento|medicamentos|comprimido|comprimidos|pílula|vitamina|vitaminas|antibiótico|medicação|dipirona|cápsula|cápsulas\
            |pílulas|pastilha|pastilhas|suplemento|suplementos
            """,
        .filler: """
            eu|o|a|os|meu|minha|meus|minhas|este|esta|esse|essa|ao|à|no|na|anota|anote|anotar|adiciona|adicione|adicionar|adicionei|registra|registre\
            |regista|põe|coloca|acrescenta|por favor|pf|obrigado|obrigada|oi|olá|então|bom|ah|aí|depois|também|mais|outros|outras|de mais|cerca de\
            |aproximadamente|só|apenas|grande|grandes|pequeno|pequena|pequenos|pequenas|gelado|gelada|geladinha|frio|fria|quente|quentes|morna|morno|fresco\
            |fresca|cheio|cheia|inteiro|inteira|total|no total|ao todo|todo|toda|de uma vez|cada|agora|agora mesmo|agora pouco|agora há pouco|há pouco|já\
            |em casa|no escritório|no trabalho|na academia|no ginásio|comigo|gelo|bem|belo\
            |agorinha|agorinha mesmo
            """,
        .link: "de|do|da|d'", .and: "e", .with: "com", .around: "após|antes de|antes do|antes da|depois de|depois do|depois da|sem",
        .drank: """
            bebi|eu bebi|bebido|tenho bebido|acabei de beber|terminei de beber|acabo de beber
            """,
        .had: "tomei|eu tomei|tomado|acabei de tomar|acabo de tomar",
        .drinking: "bebo|estou bebendo|estou tomando|estou a beber|estou a tomar|bebendo|tomando|tomo",
        .day(0): "hoje", .day(1): "ontem", .day(2): "anteontem|antes de ontem|antontem",
        .dayPart(0, .morning): "hoje de manhã|esta manhã|hoje cedo|hoje pela manhã|de manhã cedo",
        .dayPart(0, .afternoon): "esta tarde|hoje à tarde|hoje de tarde",
        .dayPart(0, .evening): "esta noite|hoje à noite|hoje de noite|logo à noite", .dayPart(1, .evening): "noite passada",
        .meal(.morning): "café da manhã|no café da manhã|pequeno almoço|ao pequeno almoço|ao acordar",
        .meal(.noon): "meio dia|ao meio dia|almoço|no almoço|ao almoço",
        .meal(.evening): "jantar|no jantar|ao jantar", .part(.morning): "manhã|de manhã|pela manhã|da manhã",
        .part(.afternoon): "tarde|à tarde|de tarde|da tarde", .part(.evening): "", .ago: "há|atrás|faz",
        .at: "às|por volta das|pelas|lá pelas", .minute: "min|minuto|minutos|minutinhos", .hour: "h|hora|horas", .dayUnit: "dia|dias",
        .person: """
            mãe|pai|mamãe|papai|filho|filha|filhos|marido|esposo|esposa|mulher|namorado|namorada|amigo|amiga|amigos|amigas|irmão|irmã|criança|crianças|bebê\
            |bebé|gato|cachorro|cão|colega|colegas|chefe|família|pais|avó|avô|vizinho|vizinha
            """,
        .refusal(.question): "quanto|quanta|quantos|quantas|qual|quais|quando|por que|porque|como|posso|devo|são|será|o que",
        .refusal(.negation): "não|nunca|nada|nenhum|nenhuma|nem|jamais|ainda não|n",
        .refusal(.thirdPerson): """
            ele|ela|eles|elas|nós|você|vocês|tu|a gente|bebeu|tomou|beberam|tomaram|bebemos|tomamos|toma|bebem|tomam|seu|sua|seus|suas|para|pra|pro|quem\
            |que|dele|dela|nos|te|lhe|bebia|tomava|bebeste|tomaste
            """,
        .refusal(.future): """
            vou|vai|vamos|vão|beberei|tomarei|beber|tomar|quero|queria|gostaria|preciso|tenho que|tem que|devia|deveria|amanhã|depois de amanhã|mais tarde\
            |daqui a|em breve|próximo|próxima|lembra|lembre|lembrar|meta|objetivo|vontade\
            |até hoje à noite|até à noite|até a noite|antes da noite
            """,
        .refusal(.otherDrink): """
            cerveja|cervejas|cervejinha|chope|chopp|vinho|vinhos|vinho tinto|tinto|álcool|cachaça|caipirinha|espumante|licor|sidra|batida|chocolate\
            |chocolate quente|cacau|achocolatado|xarope|óleo|azeite|vinagre|iogurte|energético|bebida energética|água de coco|água oxigenada|água sanitária\
            |vitamina de banana|imperial|fino|sangria
            """,
        .part(.night): "noite|à noite|de noite|da noite",
        .part(.dawn): "madrugada|da madrugada|de madrugada|na madrugada",
        .dayPart(0, .dawn): "esta madrugada|hoje de madrugada",
        .dayPart(0, .smallHours): "no meio da noite",
        .lasting: "em",
        .clock(.one): "à uma|à uma hora|por volta da uma",
        .clock(.halfPastNoon): "meio dia e meia|ao meio dia e meia|meio dia e meio|ao meio dia e meio",
        .during: "durante",
        .refusal(.unclear): """
            resta|restam|sobra|sobram|sobrou|falta|faltam|tem|tinha|contém|cabe|cabem|derrama|derramado|derramei|comprado|comprei|pedi|enchi|encher\
            |enchido|servido|joguei|esqueci|geladeira|frigorífico|reserva
            """,
    ])

    // MARK: Japonais

    static let japanese = DrinkLexicon("ja", [
        .half: "半", .number(0.5): "半分", .times: "回|かける", .number(0.25): "4分の1|四分の一", .number(0.75): "4分の3|四分の三",
        .number(1 / 3): "3分の1|三分の一", .number(2 / 3): "3分の2|三分の二",
        .unit(1): "ミリリットル|ミリリッター|ミリ|シーシー", .unit(10): "センチリットル", .unit(100): "デシリットル", .unit(1_000): "リットル|リッター|リットルの",
        .ounce: "オンス", .pint: "パイント",
        .container(.glass): "コップ|グラス", .container(.cup): "カップ|マグカップ|マグ|湯呑み|湯呑|湯のみ|湯飲み|ティーカップ|コーヒーカップ",
        .container(.bowl): "お椀|椀|どんぶり|ボウル", .container(.can): "缶|カン", .container(.bottle): "ボトル|びん|瓶",
        .container(.smallBottle): "ペットボトル|ペット|小さいペットボトル", .container(.sip): "口|くち|ひと口|ひとくち", .container(.measure): "杯|はい|ぱい|杯分|杯分の",
        .container(.flask): "水筒", .container(.unknown): "本|個|タンブラー|大きいペットボトル|やかん|パック|魔法瓶",
        .drink("water"): "水|お水|おみず|みず|白湯|さゆ|お湯|湯|ミネラルウォーター|天然水|氷水|水道水|ウォーター|お冷",
        .drink("sparkling"): "炭酸水|スパークリングウォーター|ソーダ水|強炭酸水|強炭酸|炭酸入りの水|ウィルキンソン",
        .drink("tea"): """
            お茶|茶|緑茶|麦茶|紅茶|ウーロン茶|烏龍茶|ほうじ茶|抹茶|ハーブティー|ジャスミン茶|玄米茶|ルイボスティー|そば茶|ミルクティー|レモンティー|アイスティー|煎茶|番茶|おちゃ|むぎちゃ|十六茶|ティー|コーン茶|ジャスミンティー
            """,
        .drink("coffee"): "コーヒー|珈琲|カフェオレ|カフェラテ|ラテ|アイスコーヒー|ホットコーヒー|カプチーノ|アメリカーノ|ブラックコーヒー|缶コーヒー|デカフェ|カフェモカ",
        .espresso: "エスプレッソ", .drink("milk"): "牛乳|ミルク|豆乳|オーツミルク|アーモンドミルク|低脂肪乳|ホットミルク",
        .drink("juice"): """
            ジュース|オレンジジュース|りんごジュース|リンゴジュース|アップルジュース|野菜ジュース|トマトジュース|ぶどうジュース|グレープジュース|果汁|みかんジュース|パイナップルジュース|グレープフルーツジュース|100%ジュース
            """,
        .drink("soda"): "コーラ|炭酸飲料|サイダー|ラムネ|ソーダ|ファンタ|ジンジャーエール|レモネード|コカコーラ|炭酸|三ツ矢サイダー|スプライト|メロンソーダ",
        .drink("soup"): "スープ|味噌汁|みそ汁|お味噌汁|おみそ汁|豚汁|コンソメスープ|コーンスープ|お吸い物|野菜スープ|だし汁|みそしる|トマトスープ|かぼちゃスープ",
        .flavour: "レモン|はちみつ|砂糖|ミント|生姜|しょうが|無糖|加糖|微糖|ゼロ|オレンジ|りんご|バニラ|ブラック|濃いめ|薄め",
        .pill: "薬|お薬|サプリ|サプリメント|ビタミン|錠剤|漢方|鎮痛剤|ビタミン剤|カプセル|錠",
        .filler: """
            私|僕|俺|わたし|を|は|が|に|で|も|ね|よ|な|だけ|くらい|ぐらい|ほど|約|およそ|今|いま|さっき|さきほど|先ほど|先程|たった今|ちょうど|です|でした|だよ|また|もう|もう一度|追加|追加して|追加で|記録|記録して|入れて|お願い|お願いします|ください|冷たい\
            |温かい|暖かい|熱い|あったかい|ホット|アイス|冷えた|常温の|大きい|大きな|小さい|小さな|満タンの|全部|全部で|合計|一気に|えっと|えーと|会社で|家で|ジムで|職場で|入りの|たっぷり|さん|ずつ|中|たて
            """,
        .link: "の", .and: "と|や|と、", .with: "と一緒に|といっしょに",
        .around: "の後|のあと|の前|の後に|の前に|した後|した後に|しながら|食後|食後に|運動後|運動後に|運動の後|風呂上がり|お風呂上がり|風呂上がりに|お風呂上がりに",
        .drank: "飲んだ|飲みました|のんだ|のみました|飲んだよ|飲んだところ|飲み終わった|飲み終えた|飲み干した|飲みきった|摂取した|飲んできた",
        .had: "いただいた|いただきました", .took: "摂った|飲用した",
        .drinking: "飲んでる|飲んでいる|飲んでいます|飲んでます|飲んでるところ|飲み中",
        .day(0): "今日|きょう|本日", .day(1): "昨日|きのう", .day(2): "おととい|一昨日", .dayPart(0, .morning): "今朝|けさ|今日の朝|今日の午前中",
        .dayPart(0, .evening): "今夜|今晩|今日の夜|今日の晩", .dayPart(1, .evening): "昨夜|昨晩|ゆうべ|夕べ|昨日の夜|昨日の晩",
        .meal(.morning): "朝食|朝ごはん|朝食の時|朝ごはんの時|寝起きに|寝起き|起きて|起きてすぐ|朝ごはんのとき|朝食のとき|朝食に|朝ごはんに",
        .meal(.noon): "昼|お昼|正午|昼食|昼ごはん|昼ごはんの時|昼食の時|お昼ごはん|ランチ|お昼に|昼ごはんのとき|お昼ごはんのとき|昼食のとき|昼食に|昼ごはんに|ランチに",
        .meal(.evening): "夕食|夕飯|晩ごはん|夕ごはん|夕食の時|夕食のとき|晩ごはんのとき|夕ごはんのとき|夕食に|夕飯に|晩ごはんに", .part(.morning): "朝|午前|午前中", .part(.afternoon): "午後|夕方",
        .part(.evening): "",
        .ago: "前|まえ", .at: "ごろ|頃", .minute: "分", .hourSpan: "時間", .oclock: "時|じ", .dayUnit: "日|日間",
        .person: """
            母|父|お母さん|お父さん|息子|娘|妻|夫|兄|姉|弟|妹|子供|子ども|こども|赤ちゃん|犬|猫|友達|友人|同僚|先輩|後輩|上司|祖母|祖父|おばあちゃん|おじいちゃん|ママ|パパ|嫁|旦那|主人|彼氏|彼女|家族|先生
            """,
        .refusal(.question): "か|かな|何|どのくらい|どれくらい|どれぐらい|どのぐらい|いくら|いつ|なぜ|どうして|どう|ましたか|ですか|いい|っけ|だっけ",
        .refusal(.negation): """
            ない|なかった|ません|ませんでした|飲んでない|飲んでいない|飲まなかった|飲みませんでした|飲んでいません|飲んでません|飲まない|飲めなかった|飲めない|飲まず|まだ
            """,
        .refusal(.thirdPerson): "彼|彼ら|彼女が|あなた|君|さんが|くんが|君が|ちゃんが|たちが|みんなが|誰か|のために|用の",
        .refusal(.future): """
            飲む|飲みます|飲もう|飲みたい|飲みたいです|飲め|飲んで|これから|明日|あした|あさって|あとで|後で|つもり|予定|目標|べき|飲まなきゃ|飲まないと|飲むべき|欲しい|ほしい|次|毎日|毎朝|毎晩|いつも|こぼした|買う|買った|残り|あと\
            |までに
            """,
        .refusal(.otherDrink): """
            ビール|ワイン|赤ワイン|白ワイン|酒|お酒|日本酒|焼酎|ハイボール|チューハイ|サワー|レモンサワー|カクテル|ウイスキー|シャンパン|スムージー|甘酒|梅酒|ココア|シロップ|油|酢|ヨーグルト|栄養ドリンク|エナジードリンク|ココナッツウォーター|タピオカ|香水|化粧水\
            |缶ビール|生ビール|お茶漬け|水割り|お湯割り|ウーロンハイ|ホットチョコレート|水着|水道|お茶碗
            """,
        .part(.night): "夜|晩|よる",
        .part(.smallHours): "夜中|真夜中|深夜|夜中に",
        .part(.dawn): "未明|明け方|朝方",
        .dayPart(1, .smallHours): "昨日の夜中|昨日の深夜",
        .company: "友達と|同僚と|家族と|みんなと|友人と",
        .refusal(.unclear): "カップは|コップは|グラスは|ボトルは|水筒は|ペットボトルは|マグカップは|缶は|残って|残った|残る|ある|あった|あります|足りな|足りない|こぼし|入って|入る|必要",
    ])

    // MARK: Chinois

    static let chinese = DrinkLexicon("zh-Hans", [
        .half: "半", .number(0.5): "一半|二分之一", .number(0.25): "四分之一|4分之1", .number(0.75): "四分之三|4分之3",
        .number(1 / 3): "三分之一|3分之1", .number(2 / 3): "三分之二|3分之2", .times: "乘|乘以",
        .unit(1): "毫升|豪升", .unit(10): "厘升", .unit(100): "分升", .unit(1_000): "升|公升|立升", .ounce: "盎司|安士", .pint: "品脱",
        .container(.glass): "玻璃杯|水杯", .container(.cup): "马克杯|咖啡杯|茶杯", .container(.bowl): "碗", .container(.can): "罐|听|易拉罐",
        .container(.bottle): "瓶", .container(.smallBottle): "小瓶|小瓶装", .container(.sip): "口|小口|大口", .container(.measure): "杯|大杯|小杯|中杯|满杯",
        .container(.flask): "水壶|保温杯", .container(.unknown): "壶|大瓶|桶|盒|保温壶|袋|包",
        .drink("water"): "水|白开水|开水|温水|热水|冰水|凉水|矿泉水|纯净水|凉白开|温开水|清水|饮用水|自来水|柠檬水|白水|农夫山泉|怡宝",
        .drink("sparkling"): "气泡水|苏打水|汽泡水|气泡矿泉水|含气矿泉水|巴黎水",
        .drink("tea"): "茶|绿茶|红茶|花茶|乌龙茶|普洱|普洱茶|茉莉花茶|菊花茶|柠檬茶|冰红茶|茶水|花草茶|抹茶|大麦茶|白茶|凉茶|铁观音|龙井|茉莉茶|冰茶",
        .drink("coffee"): "咖啡|拿铁|美式|美式咖啡|卡布奇诺|黑咖啡|冰咖啡|冰美式|摩卡|拿铁咖啡|热咖啡|速溶咖啡|生椰拿铁|馥芮白|手冲咖啡|热美式|冰拿铁",
        .espresso: "意式浓缩|浓缩咖啡|意式浓缩咖啡|浓缩", .drink("milk"): "牛奶|纯牛奶|鲜奶|燕麦奶|豆奶|热牛奶|脱脂牛奶|全脂牛奶|鲜牛奶|杏仁奶",
        .drink("juice"): "果汁|橙汁|苹果汁|葡萄汁|西瓜汁|番茄汁|鲜榨果汁|鲜榨橙汁|芒果汁|胡萝卜汁|梨汁|蔬菜汁|柠檬汁|椰汁",
        .drink("soda"): "汽水|可乐|雪碧|芬达|碳酸饮料|可口可乐|百事可乐|无糖可乐|零度可乐|百事|七喜|柠檬汽水",
        .drink("soup"): "汤|高汤|鸡汤|排骨汤|蔬菜汤|清汤|番茄汤|骨头汤|紫菜汤|味增汤|味噌汤|鱼汤|番茄蛋汤",
        .flavour: "无糖|加糖|少糖|柠檬|蜂蜜|薄荷|生姜|去冰|少冰|加冰|半糖|脱脂|全脂|原味|香草|不加糖",
        .pill: "药|吃药的时候|吃药时|吃药后|吃完药|吃药|服药|服药时|维生素|药片|吃了药|吃了维生素|吃维生素|吃药片|吃了药片|胶囊|钙片",
        .filler: """
            我|了|在|刚|刚刚|刚才|又|再|也|大概|大约|左右|差不多|约|一共|总共|共|热|冷|冰|温|凉|大|小|个|吧|啊|哦|呀|啦|加|添加|加上|记录|记|记一下|记录一下|帮我|请|谢谢|你好|已经|里|然后|早就|就|才|现在|都|整整|一口气|运动后|跑步后|健身后|饭后\
            |开会时|在家|在公司|在办公室|在健身房|装|满满|好|每杯|每瓶|那|这|另|另外|多\
            |用|再来
            """,
        .link: "的", .and: "和|跟|与|以及|还有|加一", .with: "配|配着|就着", .around: "以后|之后|后|期间|时候|的时候",
        .drank: "喝了|喝过|喝完|喝完了|喝掉|喝掉了|喝下|喝下了|饮了|喝过了|喝光|喝光了|饮用了", .drinking: "喝|在喝|正在喝|喝着",
        .day(0): "今天|今日", .day(1): "昨天|昨日", .day(2): "前天", .day(3): "大前天", .dayPart(0, .morning): "今早|今天早上|今晨", .dayPart(0, .evening): "今晚",
        .dayPart(1, .evening): "昨晚|昨夜", .dayPart(1, .morning): "昨早",
        .meal(.morning): "早餐|早饭|早餐时|吃早餐时|吃早饭时|起床后|起床时|刚起床|吃早饭的时候|吃早餐的时候|早饭时", .meal(.noon): "中午|午饭|午餐|午餐时|吃午饭时|正午|吃午饭的时候|吃午餐的时候|午饭时",
        .meal(.evening): "晚饭|晚餐|晚餐时|吃晚饭时|吃晚饭的时候|吃晚餐的时候|晚饭时",
        .part(.morning): "早上|早晨|上午|清晨|早", .part(.afternoon): "下午|傍晚", .part(.evening): "", .ago: "前|以前|之前", .minute: "分钟|分",
        .hourSpan: "小时|钟头", .oclock: "点|点钟|时", .dayUnit: "天|日",
        .person: """
            妈妈|爸爸|妈|爸|孩子|小孩|儿子|女儿|老公|老婆|丈夫|妻子|朋友|同事|奶奶|爷爷|外婆|外公|哥哥|姐姐|弟弟|妹妹|哥|姐|宝宝|狗|猫|老师|老板|家人|女朋友|男朋友|父亲|母亲|客人
            """,
        .refusal(.question): "吗|多少|几|几杯|什么|怎么|为什么|是不是|能不能|可以|可不可以|呢|哪|如何|有没有|够不够|嘛|谁",
        .refusal(.negation): "没|没有|没喝|没有喝|还没|还没有|不|未|不喝|别|从不|从没|没能|无法|忘了",
        .refusal(.thirdPerson): "他|她|它|他们|她们|我们|你|您|你们|大家|有人|给|别人",
        .refusal(.future): """
            要|想|会|将|准备|打算|明天|后天|该|应该|需要|得|想喝|要喝|会喝|等会|等会儿|待会|待会儿|一会儿|稍后|下次|目标|计划|提醒|提醒我|每天|每日|每次|每周|剩|剩下|还剩|打翻|洒|洒了|倒了|买|买了|差点|差一点\
            |今晚之前|今晚前|晚上之前|晚上前
            """,
        .refusal(.unclear): "喝了一点|喝了点|一点点|一点儿|一点水|喝了一些|还有多|放着|装着|冰箱",
        .refusal(.otherDrink): """
            啤酒|白酒|红酒|葡萄酒|酒|黄酒|米酒|鸡尾酒|威士忌|奶茶|珍珠奶茶|酸奶|热巧克力|可可|巧克力|糖浆|油|醋|奶昔|冰沙|椰子水|能量饮料|红牛|功能饮料|香水|药水|奶油|薪水|墨水|胶水
            """,
        .part(.night): "晚上|夜晚",
        .part(.smallHours): "夜里|半夜|深夜|大半夜|半夜里",
        .part(.dawn): "凌晨",
        .company: "和朋友|和同事|跟朋友|跟同事|和家人|跟家人",
        .unit(500): "斤",
    ])
}

//
//  KnowledgeIndex+Words.swift
//  HydroBarCore
//
//  Les mots qui mènent à chaque fiche, dans les 9 langues. Jamais affichés.
//  Majuscules et accents ne comptent pas ; « maigri* » accepte toutes les fins.
//

extension KnowledgeIndex {
    static let topics: [String: [KnowledgeCard.ID: Topic]] = [
        "en": english, "fr": french, "de": german, "es": spanish, "it": italian, "ja": japanese, "nl": dutch, "pt": portuguese, "zh-Hans": chinese,
    ]

    private static let english: [KnowledgeCard.ID: Topic] = [
        .needs: Topic(weak: [
            "how much|how many liters|how many litres|how many glasses|how many ounces|what amount + water|drink|drinking",
            "how much water|glasses|liters|litres|ounces + a day|per day|daily|need|really|should", "drinking enough|drink enough|enough water|water do i need",
        ]),
        .pregnancy: Topic("pregnan*|breastfeed*|breast feed*|breast feeding|nursing"),
        .foodShare: Topic("food|foods|fruit|fruits|vegetable*|meal|meals|eat|eating|soup|soups|watermelon|cucumber"),
        .coffeeTea: Topic("coffee*|tea|teas|espresso|latte + count*|hydrat*|dehydrat*|rehydrat*|water|diuretic|dry you out|pee",
                          weak: ["coffee*|tea|teas|espresso|latte|matcha"]),
        .caffeineLimit: Topic("caffeine + how much|limit|safe|max*|too much|a day|per day|level", "coffee*|espresso* + how many|too many|too much|limit|max*",
                              weak: ["caffeine", "energy drink*"]),
        .coffeeSleep: Topic(
            "coffee*|caffeine|tea|espresso + sleep*|asleep|awake|insomnia|bed|bedtime|evening|night|late|later|pm|when|stop|hours|afternoon"),
        .sugaryDrinks: Topic("soda|sodas|coke|cola|pepsi|juice|juices|sugar*|lemonade|energy drink*|soft drink*|sweet drink*|sweetened|smoothie*"),
        .alcohol: Topic("alcohol*|beer*|wine*|spirits|vodka|whisky|whiskey|gin|cocktail*|champagne|cider|hangover*"),
        .milk: Topic("milk*"),
        .sparkling: Topic("sparkling|fizzy|carbonated|seltzer|lacroix|la croix|soda water|tonic water|perrier|pellegrino|bubbles|mineral water"),
        .sport: Topic("""
            exercis*|workout*|work out|working out|sport|sports|sporty|gym|run|running|runs|jog|jogging|training|marathon|cycling|bike|biking|hike|hiking\
            |sweat*|swim*|football|tennis|yoga
            """),
        .heat: Topic("hot|heat|heatwave*|heat wave*|summer|warm weather|hotter|tropical|degrees"),
        .tooMuch: Topic("too much|overhydrat*|over hydrat*|a lot + water|drink|drinking|hydration",
            "dangerous|danger|harmful|toxic|max|maximum + water|drink|drinking",
                        "water intoxication|overhydrat*", "liters|litres|gallon|gallons + bad|danger*|too"),
        .noCatchUp: Topic(
            "catch up|make up for",
            "forgot|forget|barely|hardly|almost nothing|not enough|haven't|little|nothing|less|behind + drink|drinking|drank|drunk|water|goal"),
        .beforeBed: Topic("bed|bedtime|sleep|sleeping|night|nighttime|evening + drink|drinking|water|pee|peeing|wake|bathroom|toilet"),
        .thirst: Topic("thirst*"),
        .urine: Topic("urine|pee|peeing|urinat* + color*|colour*|dark|yellow|clear|pale|orange|brown|transparent", weak: ["urine|pee|peeing|urinat*"]),
        .weight: Topic("weight|slim*|lose fat|diet|dieting|calorie*|hunger|hungry|appetite|thinner|skinny"),
        .skinDetox: Topic("skin|detox*|toxin*|acne|wrinkle*|cleanse|complexion"),
        .headacheFocus: Topic("headache*|head hurts|head ache*|focus*|concentrat*|attention|brain|memory|tired*|fatigue|foggy"),
        .habitTime: Topic("habit*|routine|21 day|21 days|66 days|stick to|remember to drink|regularly"),
        .goalMethod: Topic("goal*|target* + why|how|calculat*|come from|where|change|set|method|chosen|decide*|based", weak: ["goal|goals|target"]),
        .drinkShare: Topic("count|counts|counted|counting + why|how|fully|partly|share|percent*|only|less|half|app|hydrobar",
            "why|how|only + 80|90|60|percent*", "count for|counts for|worth"),
    ]

    private static let french: [KnowledgeCard.ID: Topic] = [
        .needs: Topic(weak: [
            "combien|quelle quantité|quelles quantités + eau|boire|bois|boit|boive", "combien|litres|verres|quantité + par jour|chaque jour|quotidien*",
            "assez|suffisamment + bois|boire|boit|eau", "besoins + eau",
            "litre|litres|verres|autant + boire|bois|faut|dois|besoin",
        ]),
        .pregnancy: Topic("enceinte*|grossesse*|allait*"),
        .foodShare: Topic("aliment|aliments|alimentation|nourriture|manger|mange|fruit|fruits|légume*|repas|soupe|soupes|pastèque|concombre"),
        .coffeeTea: Topic(
            "café*|déca|thé|thés|tisane*|expresso + compte*|compté*|hydrat*|déshydrat*|uriner|pipi|diurétique*|comme de l'eau|eau",
            weak: ["café*|le thé|du thé|un thé|les thés|tisane*|expresso|matcha"]),
        .caffeineLimit: Topic("caféine + combien|limite|maximum|max|trop|par jour|dose", "café*|expresso + combien|maximum|max|trop|limite",
            weak: ["caféine|décaféiné"]),
        .coffeeSleep: Topic("café*|caféine|thé|expresso + sommeil|dormir|dort|dors|endormir|insomnie*|nuit|soir|tard|tardif|coucher|heure|heures|après midi|h"),
        .sugaryDrinks: Topic("soda|sodas|coca|cola|jus|sucre|sucres|sucré*|limonade|sirop|boissons énergisantes|smoothie*|orangina"),
        .alcohol: Topic("alcool*|bière*|vin|vins|champagne|whisky|vodka|rhum|cocktail*|apéro|cidre|gueule de bois"),
        .milk: Topic("lait|laits|laitier*"),
        .sparkling: Topic("gazeuse*|pétillante*|gazeux|bulles|perrier|badoit|eau minérale|san pellegrino|eau qui pique"),
        .sport: Topic("""
            sport|sports|sportif*|cours|courir|course|footing|jogging|running|entraînement*|entraîne*|marathon|vélo|randonnée|rando|transpir*|sueur|musculation\
            |piscine|nage|natation|foot|tennis|yoga|salle de sport
            """),
        .heat: Topic("chaud|chaude|chaleur*|canicule*|en été|cet été|l'été|soleil|température*|degrés|brûlant"),
        .tooMuch: Topic("trop boire|boire trop|bois trop|trop d'eau|trop bu", "dangereux|danger|mauvais|risque*|maximum|max|excès + eau|boire", "hyperhydrat*"),
        .noCatchUp: Topic(
            "rattrap*|me remettre à jour", "peu|rien|pas assez|presque pas|oublié|oublie|moins|à peine + bu|boire|bois|eau"),
        .beforeBed: Topic("coucher|dormir|lit|nuit|nuits|soir|soirée|sommeil + boire|bois|bu|eau|uriner|pipi|lève|toilettes|réveille",
            "réveille|lève|lever + toilettes|pipi|uriner"),
        .thirst: Topic("soif|assoiffé*"),
        .urine: Topic("urine|urines|pipi|pisse + couleur|foncé*|jaune|clair|claires|claire|transparent*|orange|marron|dit|disent",
            weak: ["urine|urines|pipi|pisse"]),
        .weight: Topic("maigri*|mincir|poids|kilos|régime|calorie*|la faim|ventre plat|appétit|grossir"),
        .skinDetox: Topic("peau|détox*|toxine*|teint|acné|rides|boutons|purifi*"),
        .headacheFocus: Topic("mal de tête|mal à la tête|maux de tête|concentr*|attention|mémoire|cerveau|fatigue*"),
        .habitTime: Topic("habitude*|habituer|routine|21 jours|66 jours|régulièrement|penser à boire|pense pas à boire|pense jamais à boire"),
        .goalMethod: Topic(
            "objectif*|cible + calcul*|comment|pourquoi|d'où|vient|choisi*|changer|modifier|fixé|méthode", "pourquoi|d'où + litres|2 l|2l",
                weak: ["objectif|objectifs"]),
        .drinkShare: Topic("compte|comptent|compté*|comptabilis*|vaut + pourquoi|comment|en entier|moins|part|entièrement|seulement|app|hydrobar",
                           "pourquoi|comment|seulement + 80|90|60|pourcentage|pour cent"),
    ]

    private static let german: [KnowledgeCard.ID: Topic] = [
        .needs: Topic(weak: [
            "wie viel|wieviel|wie viele Liter|wie viele Gläser + Wasser|trinken|trinke", "Liter|Gläser|Wasser + am Tag|pro Tag|täglich",
            "genug|ausreichend + trinke|trinken|Wasser", "Liter|Gläser + brauche|muss|wirklich|sollte",
        ]),
        .pregnancy: Topic("schwanger*|Schwangerschaft*|stille|stillen|stillend*|Stillzeit"),
        .foodShare: Topic("Essen|Nahrung|Lebensmittel*|Obst|Früchte*|Gemüse|Suppe|Suppen|Mahlzeit*|Wassermelone"),
        .coffeeTea: Topic("Kaffee|Kaffees|Tee|Tees|Espresso + zählt|zählen|entzieh*|Wasser|hydrier*|dehydrier*|entwässer*|austrock*",
            weak: ["Kaffee|Tee|Tees|Espresso"]),
        .caffeineLimit: Topic("Koffein + wie viel|wieviel|Grenze|maximal|höchstens|zu viel|am Tag|pro Tag",
            "Kaffee|Espresso + wie viele|wie viel|zu viel|maximal|höchstens",
                              weak: ["Koffein"]),
        .coffeeSleep: Topic("Kaffee|Koffein|Tee|Espresso + Schlaf*|schlafe*|einschlaf*|Abend|abends|Nacht|nachts|spät*|Uhr|wach|Bett|Nachmittag|wann"),
        .sugaryDrinks: Topic("Cola|Limo|Limonade*|Saft|Säfte|Zucker*|gesüßt*|Softdrink*|Energydrink*|Eistee|Fanta|süße Getränke|Orangensaft|Apfelsaft"),
        .alcohol: Topic("Alkohol*|Bier|Biere|Wein|Weine|Schnaps|Sekt|Wodka|Whisky|Cocktail*|Kater"),
        .milk: Topic("Milch|Hafermilch|Sojamilch"),
        .sparkling: Topic("Sprudel*|Kohlensäure|Mineralwasser|Sprudelwasser|Schorle|Soda"),
        .sport: Topic("""
            Sport|sportlich|Training|trainier*|joggen|laufen|Lauf|renne*|Fahrrad|Radfahren|Marathon|Fitness*|schwimm*|schwitz*|Schweiß|Wandern|Fußball
            """),
        .heat: Topic("heiß|Hitze*|Sommer|warm|Wärme|Sonne|Grad"),
        .tooMuch: Topic("zu viel + trinken|trinke|getrunken|Wasser", "gefährlich|Gefahr|schädlich|Maximum|Risiko + Wasser|trinken"),
        .noCatchUp: Topic("aufholen|nachholen", "kaum|wenig|fast nichts|nichts|vergessen|zu wenig|nicht genug + getrunken|trinken|trinke|Wasser"),
        .beforeBed: Topic("Schlafen|Schlafengehen|Bett|abends|Abend|nachts|Nacht + trinken|trinke|Wasser|Toilette|Klo|pinkeln"),
        .thirst: Topic("Durst|durstig|Durstgefühl"),
        .urine: Topic("Urin*|Pipi|Pinkel* + Farbe|dunkel*|gelb*|hell*|klar|orange|verrät", "Urinfarbe", weak: ["Urin|Pipi"]),
        .weight: Topic("abnehmen|abzunehmen|Gewicht|schlank*|Diät|Kalorien|Hunger|Kilos|Appetit"),
        .skinDetox: Topic("Haut|Detox*|Giftstoffe|entgift*|Akne|Falten|Pickel|Teint"),
        .headacheFocus: Topic("Kopfschmerz*|Kopfweh|Konzentration|konzentrier*|Aufmerksamkeit|Gehirn|müde|Müdigkeit|Gedächtnis"),
        .habitTime: Topic("Gewohnheit*|gewöhn*|Routine|21 Tage|regelmäßig"),
        .goalMethod: Topic("Ziel|Ziele|Tagesziel|Trinkziel + berechne*|wie|woher|warum|kommt|ändern|festgelegt", weak: ["Ziel|Tagesziel|Trinkziel"]),
        .drinkShare: Topic("zählt|zählen|gezählt|angerechnet + warum|wie|nur|weniger|ganz|Anteil|App|HydroBar", "warum|wie|nur + 80|90|60|Prozent"),
    ]

    private static let spanish: [KnowledgeCard.ID: Topic] = [
        .needs: Topic(weak: [
            "cuánta agua|cuánto|cuántos litros|cuántos vasos|qué cantidad + agua|beber|bebo|tomar", "litros|vasos|agua + al día|por día|cada día|diario*",
            "suficiente|bastante + bebo|beber|agua", "litros|vasos + necesito|debo|hay que|realmente",
        ]),
        .pregnancy: Topic("embaraz*|lactancia|amamant*|dando el pecho|dar el pecho"),
        .foodShare: Topic("alimento*|comida*|comer|fruta*|verdura*|sopa*|sandía"),
        .coffeeTea: Topic("café*|té|tés|infusión|infusiones + cuenta*|hidrat*|deshidrat*|agua|diurético*|orinar",
            weak: ["café*|un té|el té|infusión|infusiones"]),
        .caffeineLimit: Topic("cafeína + cuánta|cuánto|límite|máximo|demasiad*|al día|por día",
            "café|cafés + cuántos|cuánto|máximo|demasiado*|límite|al día", weak: ["cafeína"]),
        .coffeeSleep: Topic("café*|cafeína|té + sueño|dormir|duermo|insomnio|noche|tarde|tardes|acostar*|hora|horas"),
        .sugaryDrinks: Topic("refresco*|gaseosa*|soda|sodas|coca|cola|zumo*|jugo*|azúcar*|azucarad*|limonada*|energética*"),
        .alcohol: Topic("alcohol*|cerveza*|vino*|licor*|cava|vodka|whisky|ron|cóctel*|resaca"),
        .milk: Topic("leche|leches"),
        .sparkling: Topic("con gas|agua mineral|burbujas|gasificada|carbonatada|perrier"),
        .sport: Topic("deporte*|deportiv*|correr|corro|carrera|entren*|gimnasio|ejercicio*|maratón|bici*|nadar|natación|sudor|sudo|sudar|fútbol|senderismo"),
        .heat: Topic("calor|verano|caluros*|ola de calor|sol|grados"),
        .tooMuch: Topic("demasiada agua|beber demasiado|bebo demasiado|beber de más|exceso de agua|beber demasiada",
            "peligros*|peligro|riesgo*|máximo + agua|beber"),
        .noCatchUp: Topic("recuper*|ponerme al día", "poco|casi no|casi nada|nada|olvid*|no he bebido|no bebí|apenas + beb*|agua|tomado"),
        .beforeBed: Topic("dormir|acostar*|cama|noche|noches + beber|bebo|agua|orinar|baño|levanto|pis"),
        .thirst: Topic("sed|sediento*"),
        .urine: Topic("orina|pis|pipí + color|oscur*|amarill*|clar*|transparente|naranja|dice", weak: ["orina|pis|pipí"]),
        .weight: Topic("adelgaz*|peso|kilos|dieta*|caloría*|hambre|apetito"),
        .skinDetox: Topic("piel|détox*|toxina*|acné|arrugas|cutis|desintoxic*"),
        .headacheFocus: Topic("dolor de cabeza|dolores de cabeza|cabeza|concentr*|atención|memoria|cerebro|cansancio|cansad*"),
        .habitTime: Topic("hábito*|costumbre|acostumbr*|rutina|21 días|regularmente"),
        .goalMethod: Topic("objetivo*|meta|metas + calcula*|cómo|por qué|de dónde|sale|cambiar|elegir", weak: ["objetivo|meta"]),
        .drinkShare: Topic("cuenta|cuentan|contar|se cuenta + por qué|cómo|solo|menos|entero|parte|app|hydrobar", "por qué|cómo|solo + 80|90|60|por ciento"),
    ]

    private static let italian: [KnowledgeCard.ID: Topic] = [
        .needs: Topic(weak: [
            "quanta acqua|quanto|quanti litri|quanti bicchieri|quale quantità + acqua|bere|bevo", "litri|bicchieri|acqua + al giorno|ogni giorno|giornalier*",
            "abbastanza|a sufficienza + bevo|bere|acqua", "litri|bicchieri + servono|devo|davvero|bisogna",
        ]),
        .pregnancy: Topic("incinta|gravidanza|allatt*"),
        .foodShare: Topic("alimento|alimenti|cibo|cibi|mangiare|mangio|frutta|frutto|verdura*|zuppa|minestra|anguria|pasti"),
        .coffeeTea: Topic("caffè|tè|tisana|tisane|espresso + conta|contano|idrat*|disidrat*|acqua|diuretic*|urinare",
            weak: ["caffè|un tè|il tè|tisana|tisane"]),
        .caffeineLimit: Topic("caffeina + quanta|quanto|limite|massimo|troppa|al giorno", "caffè + quanti|quanto|massimo|troppi|troppo|limite",
            weak: ["caffeina"]),
        .coffeeSleep: Topic("caffè|caffeina|tè + sonno|dormire|dormo|insonnia|notte|sera|tardi|letto|ora|ore|pomeriggio"),
        .sugaryDrinks: Topic("bibita|bibite|coca|cola|succo|succhi|zuccher*|limonata|aranciata|energy drink|bevande zuccherate"),
        .alcohol: Topic("alcol*|alcool*|birra|birre|vino|vini|spritz|prosecco|vodka|whisky|cocktail*|sbornia"),
        .milk: Topic("latte"),
        .sparkling: Topic("frizzante|gassata|gasata|bollicine|effervescente|acqua minerale"),
        .sport: Topic("sport|sportiv*|correre|corro|corsa|allen*|palestra|esercizio|maratona|bici*|nuot*|sudore|sudo|sudare|calcio|tennis"),
        .heat: Topic("cald*|calore|estate|afa|sole|gradi"),
        .tooMuch: Topic("troppa acqua|bere troppo|bevo troppo|troppo bere|bere troppa", "pericolos*|pericolo|rischi*|massimo + acqua|bere"),
        .noCatchUp: Topic("recuper*", "poco|pochissimo|quasi niente|quasi nulla|niente|nulla|dimenticat* + bevuto|bere|acqua"),
        .beforeBed: Topic("dormire|letto|notte|sera|coricar* + bere|bevo|acqua|urinare|pipì|bagno|alzo"),
        .thirst: Topic("sete|assetat*"),
        .urine: Topic("urina|urine|pipì + color*|scur*|giall*|chiar*|trasparente|arancione|dice", weak: ["urina|urine|pipì"]),
        .weight: Topic("dimagri*|peso|chili|dieta|calorie|fame|appetito|ingrass*"),
        .skinDetox: Topic("pelle|detox*|tossine|acne|rughe|brufoli|disintossic*|depur*"),
        .headacheFocus: Topic("mal di testa|testa|concentr*|attenzione|memoria|cervello|stanchezza|stanco|stanca"),
        .habitTime: Topic("abitudin*|abituar*|routine|21 giorni|regolarmente"),
        .goalMethod: Topic("obiettivo|obiettivi|traguardo + calcol*|come|perché|da dove|viene|cambiare|scelto", weak: ["obiettivo|obiettivi"]),
        .drinkShare: Topic("conta|contano|contata|conteggi* + perché|come|solo|meno|intero|parte|app|hydrobar", "perché|come|solo + 80|80%|90|60|per cento"),
    ]

    private static let japanese: [KnowledgeCard.ID: Topic] = [
        .needs: Topic(weak: [
            "どれくらい|どのくらい|どれぐらい|何リットル|何ml|何杯|どれだけ + 水|飲", "1日|一日|毎日 + 水|飲", "足りて|足りる|十分 + 水|飲", "必要 + 水",
        ]),
        .pregnancy: Topic("妊娠|授乳|妊婦|母乳"),
        .foodShare: Topic("食べ物|食べもの|食品|食事|果物|フルーツ|野菜|スープ|味噌汁|スイカ"),
        .coffeeTea: Topic("コーヒー|お茶|紅茶|緑茶 + 水分|脱水|数え|水の代わり|利尿|トイレ", weak: ["コーヒー|お茶|紅茶|緑茶"]),
        .caffeineLimit: Topic("カフェイン + どれくらい|どのくらい|まで|上限|制限|1日|とりすぎ|摂りすぎ", "コーヒー + 何杯|まで|飲みすぎ|上限", weak: ["カフェイン"]),
        .coffeeSleep: Topic("コーヒー|カフェイン|お茶 + 眠|寝|夜|夕方|遅い|睡眠|何時|不眠"),
        .sugaryDrinks: Topic("ジュース|コーラ|砂糖|糖分|甘い|炭酸飲料|サイダー|エナジードリンク|スポーツドリンク|清涼飲料"),
        .alcohol: Topic("アルコール|お酒|酒|ビール|ワイン|日本酒|焼酎|二日酔い"),
        .milk: Topic("牛乳|ミルク|豆乳"),
        .sparkling: Topic("炭酸水|スパークリング|ミネラルウォーター|ソーダ水"),
        .sport: Topic("運動|スポーツ|ランニング|走る|走って|マラソン|ジム|筋トレ|汗|トレーニング|自転車|水泳|ヨガ"),
        .heat: Topic("暑い|暑く|暑さ|夏|猛暑|気温|炎天下"),
        .tooMuch: Topic("飲みすぎ|飲み過ぎ|水中毒|多すぎ", "危険|危ない|上限|最大 + 水|飲"),
        .noCatchUp: Topic("取り戻|挽回|まとめて飲", "ほとんど|あまり|全然|少し|忘れ|少ない + 飲"),
        .beforeBed: Topic("寝る前|夜|就寝|夜中|寝る + 水|飲|トイレ"),
        .thirst: Topic("のどが渇|喉が渇|のどの渇|喉の渇|渇き|渇い|口が渇"),
        .urine: Topic("尿|おしっこ + 色|濃い|黄色|透明|薄い|わかる", weak: ["尿|おしっこ"]),
        .weight: Topic("やせ|痩せ|ダイエット|体重を減|減量|カロリー|太る|空腹"),
        .skinDetox: Topic("肌|デトックス|毒素|美容|ニキビ|シワ"),
        .headacheFocus: Topic("頭痛|頭が痛|集中|注意力|記憶|脳|疲れ"),
        .habitTime: Topic("習慣|続けるコツ|21日"),
        .goalMethod: Topic("目標 + どう|計算|なぜ|決ま|決め|どこから|変え|どうして", weak: ["目標"]),
        .drinkShare: Topic("数え|カウント|換算 + どう|なぜ|割合|だけ|全部|アプリ", "なぜ|どうして|割合 + 80|90|60|パーセント"),
    ]

    private static let dutch: [KnowledgeCard.ID: Topic] = [
        .needs: Topic(weak: [
            "hoeveel water|hoeveel|hoeveel liter|hoeveel glazen + water|drinken|drink", "liter|glazen|water + per dag|op een dag|dagelijks",
                "genoeg|voldoende + drink|drinken|water",
            "liter|glazen + nodig|moet|echt",
        ]),
        .pregnancy: Topic("zwanger*|borstvoeding"),
        .foodShare: Topic("eten|voedsel|voeding|fruit|groente*|soep|maaltijd*|watermeloen"),
        .coffeeTea: Topic("koffie|thee|espresso + telt|tellen|uitdrog*|droogt|hydrat*|water|vochtafdrijvend|plassen", weak: ["koffie|thee|espresso"]),
        .caffeineLimit: Topic("cafeïne + hoeveel|limiet|maximaal|maximum|te veel|per dag", "koffie|kopjes koffie + hoeveel|maximaal|te veel|limiet",
            weak: ["cafeïne"]),
        .coffeeSleep: Topic("koffie|cafeïne|thee + slaap|slapen|slaapt|avond|avonds|nacht|laat|late|bed|wakker|uur|middag"),
        .sugaryDrinks: Topic("frisdrank*|cola|sap|sappen|sinaasappelsap|suiker*|limonade|energiedrank*|gezoet*|zoete drankjes"),
        .alcohol: Topic("alcohol*|bier|biertje*|wijn|wijntje|sterkedrank|wodka|whisky|cocktail*|kater"),
        .milk: Topic("melk|havermelk|sojamelk"),
        .sparkling: Topic("bruiswater|bubbels|spuitwater|koolzuur*|mineraalwater|spa rood|bruisend"),
        .sport: Topic("sport|sporten|sportief|hardlopen|rennen|training|trainen|marathon|fiets*|fitness*|sportschool|zwem*|zweet*|zweten|wandelen|voetbal"),
        .heat: Topic("warm|heet|hitte*|zomer*|zon|graden"),
        .tooMuch: Topic("te veel water|teveel water|te veel drinken|teveel drinken|te veel gedronken|te veel + water|drinken",
            "gevaarlijk|gevaar|schadelijk|maximum|risico + water|drinken"),
        .noCatchUp: Topic("inhalen", "weinig|bijna niets|bijna niks|niets|niks|vergeten|nauwelijks|te weinig + gedronken|drinken|water"),
        .beforeBed: Topic("slapen|slapengaan|bed|avond|avonds|nacht|nachts + drinken|drink|water|plassen|wc|toilet"),
        .thirst: Topic("dorst|dorstig"),
        .urine: Topic("urine|plas|plasje + kleur|donker*|geel|gele|helder*|licht*|oranje|zegt", weak: ["urine|plas|plasje"]),
        .weight: Topic("afvallen|val je af|gewicht|dieet|slank*|calorie*|honger|kilo's|eetlust"),
        .skinDetox: Topic("huid|detox*|gifstoffen|acne|rimpels|puistjes|ontgift*"),
        .headacheFocus: Topic("hoofdpijn|concentr*|aandacht|geheugen|hersenen|moe|vermoeid*|focus"),
        .habitTime: Topic("gewoonte*|routine|21 dagen|aanleren|regelmatig"),
        .goalMethod: Topic("doel|dagdoel|streefdoel + berekend|hoe|waarom|waar|vandaan|wijzigen|gekozen", weak: ["doel|dagdoel"]),
        .drinkShare: Topic("telt|tellen|meegeteld + waarom|hoe|maar|slechts|minder|deel|app|hydrobar", "waarom|hoe|maar + 80|90|60|procent"),
    ]

    private static let portuguese: [KnowledgeCard.ID: Topic] = [
        .needs: Topic(weak: [
            "quanta água|quanto|quantos litros|quantos copos + água|beber|bebo|tomar", "litros|copos|água + por dia|ao dia|diári*",
                "suficiente|bastante + bebo|beber|água", "litros|copos + preciso|devo|realmente",
        ]),
        .pregnancy: Topic("grávida*|gravidez|gestante*|amament*"),
        .foodShare: Topic("alimento*|comida*|comer|fruta*|verdura*|legumes|sopa*|melancia|refeiç*"),
        .coffeeTea: Topic("café|cafés|chá|chás + conta|contam|hidrat*|desidrat*|água|diurétic*|urinar", weak: ["café|cafés|chá|chás"]),
        .caffeineLimit: Topic("cafeína + quanta|quanto|limite|máximo|demais|por dia", "café|cafés + quantos|quanto|máximo|demais|limite", weak: ["cafeína"]),
        .coffeeSleep: Topic("café|cafés|cafeína|chá + sono|dormir|durmo|insônia|noite|tarde|deitar|hora|horas"),
        .sugaryDrinks: Topic("refrigerante*|refri|coca|cola|suco|sucos|sumo|açúcar*|açucarad*|limonada|energético*"),
        .alcohol: Topic("álcool*|alcoól*|cerveja*|vinho*|cachaça|caipirinha*|vodka|whisky|drinks|ressaca"),
        .milk: Topic("leite"),
        .sparkling: Topic("com gás|água mineral|gaseificada|bolhas|água tônica"),
        .sport: Topic("""
            esporte*|desporto*|correr|corro|corrida|treino|treinar|academia|exercício*|maratona|bicicleta|pedalar|nadar|natação|suor|suar|suo|futebol
            """),
        .heat: Topic("calor|verão|quente|onda de calor|sol|graus"),
        .tooMuch: Topic("água demais|beber demais|bebo demais|excesso de água|muita água", "perigos*|perigo|risco*|máximo + água|beber"),
        .noCatchUp: Topic("recuper*", "pouco|quase não|quase nada|nada|esquec*|não bebi + beb*|água"),
        .beforeBed: Topic("dormir|deitar|cama|noite + beber|bebo|água|urinar|banheiro|xixi|acordo|levanto"),
        .thirst: Topic("sede|sedent*"),
        .urine: Topic("urina|xixi + cor|escur*|amarel*|clar*|transparente|laranja|diz", weak: ["urina|xixi"]),
        .weight: Topic("emagrec*|peso|quilos|dieta|caloria*|fome|apetite"),
        .skinDetox: Topic("pele|detox*|toxina*|acne|rugas|espinhas|desintoxic*"),
        .headacheFocus: Topic("dor de cabeça|dores de cabeça|cabeça|concentr*|atenção|memória|cérebro|cansaço"),
        .habitTime: Topic("hábito*|acostum*|rotina|21 dias|regularmente"),
        .goalMethod: Topic("meta|metas|objetivo* + calcul*|como|por que|de onde|vem|mudar|escolhid*", weak: ["meta|objetivo"]),
        .drinkShare: Topic("conta|contam|contada|contado + por que|como|só|menos|inteiro|parte|app|hydrobar", "por que|como|só + 80|90|60|por cento"),
    ]

    private static let chinese: [KnowledgeCard.ID: Topic] = [
        .needs: Topic(weak: ["多少|几升|几杯|多少升 + 水|喝", "每天|一天|每日 + 水|喝", "够|足够 + 喝|水", "需要 + 水"]),
        .pregnancy: Topic("怀孕|孕|哺乳|喂奶"),
        .foodShare: Topic("食物|吃|水果|蔬菜|汤|西瓜|饭菜"),
        .coffeeTea: Topic("咖啡|茶 + 算|脱水|补水|代替水|利尿|水分", weak: ["咖啡|茶"]),
        .caffeineLimit: Topic("咖啡因 + 多少|上限|最多|限量|安全|过量|一天|每天", "咖啡 + 几杯|最多|太多|上限", weak: ["咖啡因"]),
        .coffeeSleep: Topic("咖啡|茶 + 睡|失眠|晚上|晚些|下午|夜|几点"),
        .sugaryDrinks: Topic("可乐|果汁|饮料|糖|汽水|奶茶|雪碧|甜"),
        .alcohol: Topic("酒|酒精|喝醉|宿醉"),
        .milk: Topic("牛奶|豆浆|喝奶|酸奶"),
        .sparkling: Topic("气泡水|苏打水|矿泉水|气水|巴黎水"),
        .sport: Topic("运动|跑步|健身|锻炼|马拉松|出汗|流汗|骑车|游泳|打球|瑜伽"),
        .heat: Topic("热|夏天|高温|炎热|暑"),
        .tooMuch: Topic("太多|过多|过量|水中毒 + 水|喝", "危险|有害|最多|上限 + 水"),
        .noCatchUp: Topic("补回|追上", "几乎没|很少|没怎么|忘记|忘了|喝得少|没喝 + 喝"),
        .beforeBed: Topic("睡前|睡觉|晚上|夜里|半夜 + 喝|水|厕所|起夜"),
        .thirst: Topic("渴"),
        .urine: Topic("尿|小便 + 颜色|黄|深|透明|浅|清|正常", weak: ["尿|小便"]),
        .weight: Topic("减肥|瘦|体重|卡路里|热量|节食|饿"),
        .skinDetox: Topic("皮肤|排毒|毒素|美容|痘|皱纹"),
        .headacheFocus: Topic("头痛|头疼|专注|集中|注意力|记忆|大脑|疲劳"),
        .habitTime: Topic("习惯|21天|21 天|坚持"),
        .goalMethod: Topic("目标 + 怎么|计算|为什么|哪里来|怎么来|改|算出", weak: ["目标"]),
        .drinkShare: Topic("计算|算|计入 + 为什么|怎么|只|比例|应用", "为什么|只|怎么 + 80|90|60|百分"),
    ]
}

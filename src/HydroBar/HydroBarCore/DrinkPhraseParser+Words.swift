//
//  DrinkPhraseParser+Words.swift
//  HydroBarCore
//
//  Les mots d'une saisie dans les 9 langues. Jamais affichés. Majuscules et
//  accents ne comptent pas ; une phrase dont un mot manque ici est refusée.
//

extension DrinkLexicon {
    /// Une langue inconnue est lue en anglais.
    static func of(_ language: String) -> DrinkLexicon {
        switch language {
        case "fr": return french
        case "de": return german
        case "es": return spanish
        case "it": return italian
        case "ja": return japanese
        case "nl": return dutch
        case "pt": return portuguese
        case "zh-Hans": return chinese
        default: return english
        }
    }

    // MARK: Français

    private static let french = DrinkLexicon("fr", [
        .article: "un|une", .number(0.5): "demi|demie|la moitié|moitié", .number(0.25): "un quart|quart", .number(0.75): "trois quarts|3 quarts",
        .andHalf: "et demi|et demie", .times: "fois",
        .unit(1): "millilitre|millilitres|milli litres", .unit(10): "centilitre|centilitres|centi litres|cl d'", .unit(100): "décilitre|décilitres",
        .unit(1_000): "litre|litres|litron", .ounce: "once|onces", .pint: "pinte|pintes",
        .container(.glass): "verre|verres|vers d'eau|gobelet|gobelets", .container(.cup): "tasse|tasses|mug|mugs", .container(.bowl): "bol|bols",
        .container(.can): "canette|canettes|cannette|cannettes|cannete", .container(.bottle): "bouteille|bouteilles",
        .container(.smallBottle): "petite bouteille|petites bouteilles", .container(.sip): "gorgée|gorgées",
        .container(.flask): "gourde|gourdes", .container(.unknown): "carafe|pichet|thermos|grande bouteille|grandes bouteilles|brique|shot",
        .drink("water"): "eau|eaux|deau|leau|eau plate|eau du robinet|eau minérale|flotte|cristalline|contrex|hépar",
        .drink("sparkling"): "eau gazeuse|eaux gazeuses|eau pétillante|eau qui pique|deau gazeuse|saint yorre|vichy|salvetat",
        .drink("tea"): """
            thé|thés|tisane|tisanes|infusion|infusions|thé glacé|thé vert|thé noir|camomille|verveine|matcha|rooibos|maté|thé au lait|thé avec du lait
            """,
        .drink("coffee"): """
            café|cafés|kawa|caoua|café au lait|café crème|café glacé|café filtre|déca|décaféiné|café noisette|café latte|café avec du lait|café avec lait
            """,
        .espresso: "café serré|petit noir",
        .drink("milk"): "lait|laits|lait d'amande|lait de soja|lait d'avoine|lait de coco|lait demi écrémé|lait entier|lait écrémé",
        .drink("juice"): "jus|jus de fruit|jus de fruits|jus d'orange pressée|orange pressée|citron pressé|nectar",
        .drink("soda"): "limonade|limonades|sodas|coca zéro|coca light|coca cola zéro|schweppes|oasis|ice tea|boisson gazeuse",
        .drink("soup"): "soupe|soupes|bouillon|bouillons|potage|velouté|soupe de légumes",
        .flavour: """
            vert|verte|noir|noire|menthe|citron|citronnée|orange|oranges|pomme|pommes|raisin|raisins|tomate|tomates|ananas|multifruits|pamplemousse|abricot\
            |pêche|poire|mangue|fraise|cerise|carotte|carottes|légumes|poulet|miel|sucré|sucrée|gingembre|noisette|allongé|long|vanille|caramel|light|zéro\
            |sans sucre|sans sucres|sans lait|sans gluten|soja|amande|avoine|potiron|poireaux|pressé|bio|earl grey|fruits rouges|pastèque
            """,
        .pill: """
            médicament|médicaments|médoc|médocs|cachet|cachets|comprimé|comprimés|pilule|traitement|vitamine|vitamines|doliprane|antibiotique|antibiotiques\
            |gélule|gélules|capsule|capsules|pastille|pastilles|pilules|compléments|ibuprofène
            """,
        .filler: """
            je|j'|g|ajoute|ajouter|ajoutez|rajoute|rajouter|note|noter|notez|enregistre|enregistrer|mets|saisis|le|la|les|l'|mon|ma|mes|ce|cet\
            |cette|dans|sur|a|au|aux|donc|alors|euh|bon|bah|ben|hop|voilà|salut|bonjour|hello|merci|s'il te plaît|s'il vous plaît|stp|svp|encore|autre\
            |autres|de plus|environ|à peu près|juste|seulement|aussi|ensuite|enfin|grand|grande|grands|grandes|petit|petite|petits|petites|bonne|beau|gros\
            |grosse|frais|fraîche|froid|froide|chaud|chaude|tiède|glacé|glacée|plein|pleine|entier|entière|total|en tout|au total|tout|d'un coup|d'un trait\
            |vite|chacun|chacune|moi|perso|tout à l'heure|à l'instant|maintenant|là|déjà|au bureau|à la maison|chez moi|au travail|au boulot|à la salle\
            |au resto|au restaurant|à la cantine|en réunion|glaçons|glaçon|dans la journée|de la journée
            """,
        .link: "de|d'|du|des", .and: "et|puis", .with: "avec", .around: "avant|après|devant|chez|sans",
        .drank: """
            bu|j'ai bu|jai bu|g bu|bue|but|j'ai but|jai but|je viens de boire|viens de boire|j'ai fini de boire|fini de boire|descendu|fini|terminé\
            |vidé|enfilé|me suis enfilé|je me suis enfilé|j'me suis enfilé|sifflé|englouti|je viens de finir|viens de finir|je viens de terminer\
            |viens de terminer|je viens de vider|viens de vider\
            |je viens d'avaler|viens d'avaler
            """,
        .took: "pris|j'ai pris|jai pris|avalé",
        .drinking: "je bois|bois|je prends|prends|en train de boire|suis en train de boire",
        .day(0): "aujourd'hui|aujourdhui|auj|ajd", .day(1): "hier", .day(2): "avant hier", .dayPart(0, .morning): "ce matin|ce mat|cette matinée",
        .dayPart(0, .afternoon): "cet après midi|cette après midi|cet aprem|cet aprèm|c't aprem", .dayPart(0, .evening): "ce soir|cette soirée",
        .meal(.morning): "petit déjeuner|petit déj|p'tit déj|ptit déj|au réveil|en me levant|en me réveillant", .meal(.noon): "à midi|ce midi|déjeuner",
        .meal(.evening): "dîner|au souper", .part(.morning): "matin|matinée", .part(.noon): "midi", .part(.afternoon): "après midi|aprem|aprèm",
        .part(.evening): "soir|soirée", .ago: "il y a|y a|ya|il ya|y'a|y'a déjà", .at: "vers", .minute: "min|mins|mn|minute|minutes", .hour: "h|heure|heures",
        .dayUnit: "jour|jours",
        .person: """
            mère|père|maman|papa|fils|fille|mari|femme|copain|copine|ami|amie|amis|amies|frère|soeur|enfant|enfants|bébé|chat|chien|collègue|collègues\
            |voisin|voisine|mamie|papi|patron|client|clients|famille|parents|cousin|cousine|grand mère|grand père|petite fille|petit fils
            """,
        .refusal(.question): "combien|est ce que|est ce qu'|quel|quelle|quels|quelles|quand|pourquoi|comment|peut on|puis je|dois je|ai je|c'est quoi",
        .refusal(.negation): "pas|n'|ne|jamais|rien|aucun|aucune|non",
        .refusal(.thirdPerson): """
            il|elle|ils|elles|on|tu|t'|nous|vous|a bu|as bu|ont bu|avons bu|avez bu|a pris|ont pris|as pris|buvait|buvaient|boit|boivent|qui|que|qu'|son|sa\
            |ses|leur|leurs|lui|eux|pour|notre|nos|votre
            """,
        .refusal(.future): """
            vais|vas|va|allons|allez|vont|boirai|boirais|prendrai|prendrais|boire|prendre|veux|voudrais|aimerais|envie|dois|doit|devrais|devrait|faut\
            |faudrait|demain|après demain|bientôt|plus tard|prochain|prochaine|rappelle|rappeler|objectif\
            |avant ce soir|d'ici ce soir|avant demain|d'ici demain|avant la nuit
            """,
        .refusal(.otherDrink): """
            bière|bières|vin|vins|vin rouge|rouge|rosé|alcool|cidre|pastis|ricard|porto|rhum|milkshake|sirop|chocolat|chocolats|cacao|apéritif|apéro|kir\
            |huile|vinaigre|crème|yaourt|eau de vie|eau de javel|eau de cologne|eau de parfum|eau de mer|boisson énergisante|panaché|sangria|calva|cognac\
            |mojito|spritz
            """,
        .dayPart(0, .smallHours): "cette nuit|la nuit dernière|la nuit passée|dans la nuit|au milieu de la nuit|en pleine nuit",
        .part(.smallHours): "nuit|de la nuit|la nuit",
        .owns: "j'ai|jai|ai",
        .lasting: "en",
        .company: "avec elle|avec lui|avec eux",
        .clock(.one): "vers une heure",
        .clock(.halfPastNoon): "midi et demi|midi et demie|midi trente",
        .during: "pendant|durant",
        .refusal(.unclear): """
            reste|restent|restait|restant|restants|restante|restantes|manque|manquent|traîne|traînent|contient|renverse|renversé|renversée|renversés\
            |acheté|achetée|achète|commandé|commandée|rempli|remplie|remplir|remplis|jeté|jetée|versé|versée|servi|servie|offert|offerte|préparé\
            |préparée|perdu|perdue|oublié|oubliée|frigo|réfrigérateur|réserve|stock
            """,
    ])

    // MARK: Anglais

    private static let english = DrinkLexicon("en", [
        .article: "a|an|another|one more", .number(0.5): "half", .number(0.25): "quarter|a quarter", .number(0.75): "three quarters|3 quarters",
        .andHalf: "and a half",
        .number(2): "a couple of|couple of|a couple", .number(1.5): "one and a half", .number(2.5): "two and a half", .times: "times",
        .unit(1): "milliliter|milliliters|millilitre|millilitres|mil|mils", .unit(10): "centiliter|centiliters|centilitre|centilitres",
        .unit(100): "deciliter|deciliters|decilitre|decilitres", .unit(1_000): "liter|liters|litre|litres",
        .ounce: "ounce|ounces|fluid ounce|fluid ounces|onces", .pint: "pint|pints|pt",
        .container(.glass): "glass|glasses|glas|glassful", .container(.cup): "cup|cups|mug|mugs|cuppa", .container(.bowl): "bowl|bowls",
        .container(.can): "can|cans", .container(.bottle): "bottle|bottles", .container(.smallBottle): "small bottle|small bottles|little bottle|mini bottle",
        .container(.sip): "sip|sips|mouthful|mouthfuls",
        .container(.unknown): "jug|thermos|large bottle|big bottle|gallon|gallons|tumbler|pitcher|carton|pot|shot|shots|canteen",
        .container(.flask): "flask|water bottle|water bottles|hydro flask|stanley|yeti",
        .drink("water"): "water|waters|tap water|still water|mineral water|spring water|ice water|iced water|dasani|fiji",
        .drink("sparkling"): "sparkling water|soda water|club soda|seltzer|seltzer water|fizzy water|carbonated water|la croix|lacroix|bubbly water|topo chico",
        .drink("tea"): """
            tea|teas|herbal tea|green tea|black tea|iced tea|ice tea|chamomile|camomile|matcha|chai|rooibos|sweet tea|hot tea|peppermint tea|tea with milk
            """,
        .drink("coffee"): """
            coffee|coffees|cofee|coffe|iced coffee|cold brew|black coffee|decaf|cup of joe|latte|lattes|mocha|mochas|americanos|filter coffee\
            |coffee with milk|coffee w/ milk|coffee with cream
            """,
        .drink("milk"): "milk|almond milk|oat milk|soy milk|skim milk|whole milk|coconut milk|skimmed milk",
        .drink("juice"): "juice|juices|oj|orange juice|apple juice|fruit juice|cranberry juice|tomato juice",
        .drink("soda"): """
            sodas|soft drink|soft drinks|pop|lemonade|lemonades|diet coke|coke zero|diet pepsi|ginger ale|dr pepper|mountain dew|root beer|fizzy drink
            """,
        .drink("soup"): "soup|soups|broth|bone broth|chicken soup|chicken broth",
        .flavour: """
            green|black|white|mint|lemon|lime|orange|apple|grape|tomato|pineapple|grapefruit|peach|pear|mango|strawberry|cherry|cranberry|carrot|vegetable\
            |chicken|honey|sugar|sweetened|unsweetened|ginger|vanilla|caramel|diet|zero|skinny|decaffeinated|almond|oat|soy|cucumber|watermelon|earl grey\
            |cream
            """,
        .pill: """
            medicine|medication|medications|meds|pill|pills|tablet|tablets|vitamin|vitamins|ibuprofen|tylenol|supplement|supplements|capsule|capsules\
            |softgel|softgels|lozenge|lozenges|gummies
            """,
        .filler: """
            i|i've|ive|i'm|just|add|added|log|logged|record|put|enter|note|track|the|my|this|that|some|of my|to my log|please|pls|plz|thanks|thank you\
            |hi|hey|hello|so|uh|um|well|okay|then|also|more|extra|other|about|around|approximately|roughly|only|big|large|small|little|tall|nice|good|cold\
            |hot|warm|iced|chilled|fresh|full|whole|total|in total|altogether|each|all|now|right now|just now|earlier|recently|already|at home|at work\
            |at the office|at the gym|at my desk|me|quick|quickly|in|from|on|ice|down|cool|regular|medium\
            |put me down|put me down for
            """,
        .link: "of|worth of", .and: "and|plus", .with: "with|w", .around: "after|before|during|without|while",
        .drank: """
            drank|drunk|i drank|i've drunk|just drank|finished|finished drinking|i just finished drinking|downed|chugged|sipped|gulped|consumed|ingested\
            |got through
            """,
        .had: "had|i had|i've had|ive had|just had", .took: "took|taken|swallowed|i took",
        .drinking: "drinking|i'm drinking|im drinking|having|i'm having|im having",
        .day(0): "today", .day(1): "yesterday", .day(2): "day before yesterday|the day before yesterday", .dayPart(0, .morning): "this morning",
        .dayPart(0, .afternoon): "this afternoon", .dayPart(0, .evening): "this evening|tonight", .dayPart(1, .evening): "last night|last evening",
        .meal(.morning): "breakfast|when i woke up|on waking|for breakfast|at breakfast",
        .meal(.noon): "noon|midday|lunch|lunchtime|at noon|for lunch|at lunch",
        .meal(.evening): "dinner|supper|dinnertime|for dinner|at dinner|for supper",
        .part(.morning): "morning|in the morning", .part(.afternoon): "afternoon|in the afternoon", .part(.evening): "evening|in the evening",
        .ago: "ago", .at: "at|around about|@", .minute: "min|mins|minute|minutes", .hourSpan: "hour|hours|hr|hrs", .oclock: "o'clock|oclock|h", .am: "am",
        .pm: "pm", .dayUnit: "day|days", .halfPast: "half past",
        .person: """
            mom|mum|mother|dad|father|son|daughter|husband|wife|boyfriend|girlfriend|friend|friends|brother|sister|kid|kids|child|children|baby|cat|dog\
            |coworker|coworkers|colleague|colleagues|boss|family|parents|roommate|neighbor|neighbour|grandma|grandpa|partner|team
            """,
        .refusal(.question): """
            how|how much|how many|did i|do i|can i|should i|could i|may i|what|when|why|which|is|are|does|did|was|were|have i|had i
            """,
        .refusal(.negation): """
            not|no|don't|dont|didn't|didnt|haven't|havent|hasn't|hasnt|hadn't|never|none|nothing|nor|isn't|wasn't|won't|can't|cant|couldn't\
            |without drinking
            """,
        .refusal(.thirdPerson): """
            he|she|they|we|you|it|he's|she's|they've|has|his|her|hers|their|our|your|who|for|him|them|us|someone|everyone|we've|you've|he'd|she'd|drinks
            """,
        .refusal(.future): """
            will|i'll|ill|i'd|gonna|going|going to|want|wanna|would|need|must|have to|should|shall|let's|lets|tomorrow|later|soon|next|plan|planning|remind\
            |drink|to drink|to have|goal|about to|try|trying\
            |before tonight|by tonight|before this evening|by this evening|before bedtime tonight
            """,
        .refusal(.otherDrink): """
            beer|beers|wine|wines|red wine|white wine|alcohol|cider|liquor|cocktails|sake|bourbon|scotch|margarita|mimosa|hot chocolate|cocoa\
            |chocolate milk|milkshake|shake|protein shake|smoothies|energy drink|syrup|oil|vinegar|yogurt|gatorade|coconut water|rose water|cough syrup\
            |ginger beer|hard seltzer|red|kombuchas|ipa|lager|ale|stout
            """,
        .part(.night): "night|at night",
        .dayPart(0, .smallHours): "in the middle of the night|middle of the night|during the night|overnight|in the night",
        .owns: "have|i have",
        .clock(.one): "at one",
        .refusal(.unclear): """
            left|leftover|remaining|remains|remain|there's|there|spilled|spilt|spill|bought|buy|ordered|filled|fill|refilled|poured|threw|lost|forgot\
            |holds|contains|served|prepared|fridge|spare|short|missing
            """,
    ])

    // MARK: Allemand

    private static let german = DrinkLexicon("de", [
        .article: "ein|eine|einen|einem|einer|nen|ne|n|noch ein|noch eine|noch einen", .number(0.5): "halber|halbe|halben|halbes|einen halben|die hälfte",
        .number(0.25): "viertel",
        .number(0.75): "dreiviertel|drei viertel", .number(1.5): "anderthalb|eineinhalb|einundeinhalb|ein einhalb", .number(2.5): "zweieinhalb",
        .number(3.5): "dreieinhalb", .times: "mal",
        .unit(1): "milliliter|mililiter", .unit(10): "zentiliter|centiliter", .unit(100): "deziliter|dezi", .unit(1_000): "liter|litern", .ounce: "unze|unzen",
        .pint: "pint|pints",
        .container(.glass): "glas|gläser|gläsern|wasserglas", .container(.cup): "tasse|tassen|becher|pott|mug|haferl",
        .container(.bowl): "schüssel|schale|teller",
        .container(.can): "dose|dosen|büchse", .container(.bottle): "flasche|flaschen", .container(.smallBottle): "kleine flasche|kleinen flasche|fläschchen",
        .container(.sip): "schluck|schlucke|schlücke", .container(.flask): "trinkflasche|wasserflasche",
        .container(.unknown): "kanne|karaffe|krug|thermoskanne|große flasche|großen flasche|humpen|maß",
        .drink("water"): "wasser|leitungswasser|stilles wasser|mineralwasser still|wasser ohne kohlensäure|kranwasser",
        .drink("sparkling"): "sprudel|sprudelwasser|mineralwasser|wasser mit kohlensäure|selters|kohlensäurewasser|sprudelndes wasser|gerolsteiner",
        .drink("tea"): """
            tee|tees|kräutertee|grüner tee|grünen tee|grüntee|schwarztee|schwarzer tee|schwarzen tee|früchtetee|pfefferminztee|kamillentee|eistee|matcha
            """,
        .drink("coffee"): "kaffee|kaffees|kaffe|milchkaffee|filterkaffee|eiskaffee|latte macchiato|milchcafe|cafe|cold brew|kaffee mit milch",
        .drink("milk"): "milch|hafermilch|sojamilch|mandelmilch|kokosmilch|vollmilch|buttermilch",
        .drink("juice"): """
            saft|säfte|orangensaft|o saft|osaft|apfelsaft|traubensaft|tomatensaft|multivitaminsaft|fruchtsaft|möhrensaft|karottensaft|kirschsaft\
            |apfelschorle|saftschorle|fruchtsaftschorle|schorle|orangensaftschorle
            """,
        .drink("soda"): "limonade|limo|spezi|softdrink|cola light|cola zero|mezzo mix|bionade",
        .drink("soup"): "suppe|brühe|gemüsesuppe|hühnersuppe|hühnerbrühe|bouillon|tomatensuppe|kürbissuppe|linsensuppe|kartoffelsuppe|nudelsuppe",
        .flavour: """
            grün|grüner|grünen|schwarz|schwarzer|schwarzen|minze|zitrone|orange|apfel|honig|zucker|ohne zucker|ohne milch|ingwer|light|zero|vanille|gurke
            """,
        .pill: """
            tablette|tabletten|medikament|medikamente|medikamenten|pille|pillen|medizin|vitamine|antibiotikum|antibiotika|ibuprofen|kapsel|kapseln\
            |vitamintablette|vitamintabletten|pastille|pastillen|vitamin
            """,
        .filler: """
            ich|hatte|der|die|das|den|dem|mein|meine|meinen|meinem|meiner|gerade|grad|grade|eben|soeben|vorhin|jetzt|schon|bereits|noch\
            |weiteres|weiterer|weitere|trage|trag|eintragen|füge|füg|hinzu|hinzufügen|notiere|notier|speichere|bitte|danke|hallo|also|so|ähm|äh|ok|okay\
            |etwa|ca|circa|ungefähr|nur|auch|dann|groß|große|großes|großer|großen|klein|kleiner|kleines|kleinen|kleine|kalt|kaltes|kalter|kalten|kaltem\
            |heiß|heißer|heißen|warm|warmes|frisch|frisches|voll|volles|ganz|ganze|ganzes|ganzen|insgesamt|in|im|aus|an|zu hause|zuhause|auf der arbeit\
            |im büro|in der arbeit|mir|eiskalt|eiskaltes|je|jeweils|auf|zum|zur|stilles|still
            """,
        .link: "von|vom|à|mit je|mit jeweils|mit 1 inhalt", .and: "und|plus", .with: "mit", .around: "nach|vor dem|vor der|während|beim|bei|ohne",
        .drank: "getrunken|trank|ich trank|leergetrunken|ausgetrunken", .took: "genommen|eingenommen",
        .drinking: "ich trinke|trinke|trinke gerade",
        .day(0): "heute", .day(1): "gestern", .day(2): "vorgestern", .dayPart(0, .morning): "heute morgen|heute früh|heut morgen|heut früh",
        .dayPart(1, .morning): "gestern morgen|gestern früh", .dayPart(2, .morning): "vorgestern morgen",
        .meal(.morning): "frühstück|nach dem aufstehen|nach dem aufwachen|beim aufstehen|zum frühstück",
        .meal(.noon): "mittagessen|heute mittag|zu mittag|mittags|zum mittagessen|zum mittag",
        .meal(.evening): "abendessen|abendbrot|zum abendessen|zum abendbrot", .part(.morning): "am morgen|vormittag|am vormittag|morgens|vormittags",
        .part(.noon): "mittag|am mittag",
        .part(.afternoon): "nachmittag|am nachmittag|nachmittags", .part(.evening): "abend|am abend|abends", .ago: "vor",
        .at: "um|gegen|kurz nach", .minute: "min|minute|minuten", .hourSpan: "stunde|stunden|std", .oclock: "uhr|h", .dayUnit: "tag|tage|tagen",
        .halfTo: "halb",
        .person: """
            mutter|vater|mama|papa|sohn|tochter|mann|frau|freund|freundin|freunde|freunden|bruder|schwester|kind|kinder|kindern|baby|katze|hund|kollege\
            |kollegin|kollegen|chef|chefin|familie|eltern|oma|opa|nachbar
            """,
        .refusal(.question): "wie|wie viel|wieviel|was|wann|warum|wieso|welche|welcher|welches|kann ich|darf ich|soll ich|sollte ich|ist|sind",
        .refusal(.negation): "nicht|kein|keine|keinen|keinem|nichts|nie|niemals|nein|noch nichts|noch nicht",
        .refusal(.thirdPerson): "er|sie|es|wir|ihr|du|hat|haben|hast|habt|sein|seine|seinen|ihre|ihren|für|trinkt|unser|euch|uns|jemand|man|der hund|die katze",
        .refusal(.future): """
            werde|wird|will|möchte|mag|würde|muss|sollte|soll|sollen|trinken|zu trinken|morgen|übermorgen|später|gleich|bald|nachher|nächste|nächsten\
            |erinnere|erinner|plane|ziel|brauche\
            |bis heute abend|vor heute abend|bis abend|bis abends|bis morgen
            """,
        .refusal(.otherDrink): """
            bier|biere|bierchen|wein|rotwein|weißwein|glühwein|sekt|schnaps|alkohol|radler|apfelwein|likör|korn|kakao|heiße schokolade|schokolade\
            |milchshake|sirup|öl|essig|sahne|joghurt|energydrink|energy drink|weinschorle|hugo|aperol|weizen|pils|kölsch|spirituosen
            """,
        .part(.smallHours): "nacht|nachts|in der nacht|mitten in der nacht",
        .dayPart(0, .smallHours): "heute nacht|letzte nacht",
        .owns: "habe|hab|hb",
        .clock(.one): "um ein|um eins",
        .unit(250): "viertelliter",
        .unit(500): "halbliter",
        .unit(750): "dreiviertelliter",
        .asks: "habe ich|hab ich",
        .refusal(.unclear): """
            bleibt|bleiben|übrig|fehlt|fehlen|steht|stehen|liegt|liegen|passt|passen|enthält|verschüttet|verschütte|gekauft|bestellt|gefüllt\
            |aufgefüllt|eingeschenkt|weggeschüttet|vergessen|kühlschrank|vorrat|rest
            """,
    ])

    // MARK: Espagnol

    private static let spanish = DrinkLexicon("es", [
        .article: "un|una|unos|unas|otro|otra", .number(0.5): "medio|media|la mitad", .number(0.25): "un cuarto|cuarto|un cuarto de",
        .number(0.75): "tres cuartos",
        .andHalf: "y medio|y media", .times: "veces|por",
        .unit(1): "mililitro|mililitros|mili litros", .unit(10): "centilitro|centilitros", .unit(100): "decilitro|decilitros", .unit(1_000): "litro|litros",
        .ounce: "onza|onzas", .pint: "pinta|pintas",
        .container(.glass): "vaso|vasos|baso|basos|vasito|vasitos", .container(.cup): "taza|tazas|tacita|jarrito",
        .container(.bowl): "tazón|tazones|bol|cuenco|plato",
        .container(.can): "lata|latas", .container(.bottle): "botella|botellas",
        .container(.smallBottle): "botella pequeña|botellas pequeñas|botellita|botellitas|botellín|botellines|pequeña botella",
        .container(.sip): "sorbo|sorbos|trago|tragos", .container(.flask): "cantimplora",
        .container(.unknown): "jarra|garrafa|termo|botella grande|botellón|brik|chupito|copa|copas",
        .drink("water"): "agua|aguas|agua del grifo|agua mineral|agua natural|agua sin gas|agüita",
        .drink("sparkling"): "agua con gas|agua mineral con gas|agua gasificada|agua carbonatada|vichy catalán|topo chico|soda",
        .drink("tea"): "té|tés|infusión|infusiones|té verde|té negro|té helado|manzanilla|mate|poleo|poleo menta|matcha|té de hierbas",
        .drink("coffee"): """
            café|cafés|café con leche|café solo|cortado|cortados|café cortado|cafecito|café negro|descafeinado|café helado|café americano|tinto de café
            """,
        .drink("milk"): "leche|leche de almendras|leche de soja|leche de avena|leche de coco|leche entera|leche desnatada|leche semidesnatada",
        .drink("juice"): "zumo|zumos|jugo|jugos|zumo de naranja|jugo de naranja|juguito",
        .drink("soda"): "refresco|refrescos|gaseosa|gaseosas|limonada|limonadas|coca cola|coca cola zero|cocacola|cocacolas|bebida gaseosa",
        .drink("soup"): "sopa|sopas|caldo|caldos|consomé|gazpacho|crema de verduras|sopa de pollo|sopa de verduras",
        .flavour: """
            verde|negro|menta|limón|naranja|manzana|uva|tomate|piña|melocotón|durazno|pera|mango|fresa|zanahoria|miel|azúcar|sin azúcar|sin leche|jengibre\
            |light|zero|cero|vainilla|pollo|verduras|pepino|pomelo|sandía
            """,
        .pill: """
            pastilla|pastillas|medicina|medicinas|medicamento|medicamentos|medicación|vitamina|vitaminas|antibiótico|ibuprofeno|píldora|comprimido\
            |cápsula|cápsulas|píldoras|comprimidos|tableta|tabletas|gragea|grageas
            """,
        .filler: """
            yo|me|he|el|la|los|las|mi|mis|este|esta|ese|a|al|dentro|apunta|apúntame|anota|anótame|añade|añádeme|agrega|agrégame|registra|pon|ponme|suma\
            |por favor|porfa|gracias|hola|bueno|pues|eh|entonces|luego|también|otros|otras|más|de más|aproximadamente|solo|sólo|solamente|gran|grande\
            |grandes|pequeño|pequeña|pequeños|pequeñas|frío|fría|caliente|calientes|fresco|fresca|lleno|llena|entero|entera|total|en total|todo|toda\
            |de golpe|cada uno|cada una|ahora|ahora mismo|ya|recién|hace poco|hace un rato|en casa|en la oficina|en el trabajo|en el gimnasio|conmigo|hielo\
            |rico|rica|buen
            """,
        .link: "de|del", .and: "y|e|más un", .with: "con", .around: "después|después de|antes de|tras|sin",
        .drank: """
            bebí|he bebido|bebido|me bebí|me he bebido|acabo de beber|acabo de beberme|terminé de beber|beví|he vevido
            """,
        .had: "acabo de tomar|acabo de tomarme|tomé|me tomé|he tomado|me he tomado|tomado",
        .drinking: "bebo|estoy bebiendo|estoy tomando|me estoy tomando|bebiendo",
        .day(0): "hoy", .day(1): "ayer", .day(2): "anteayer|antier|antes de ayer", .dayPart(0, .morning): "esta mañana|hoy por la mañana|hoy en la mañana",
        .dayPart(0, .afternoon): "esta tarde", .dayPart(0, .evening): "esta noche", .dayPart(1, .evening): "anoche|ayer noche",
        .meal(.morning): "desayuno|en el desayuno|al despertarme|al levantarme|desayunar",
        .meal(.noon): "al mediodía|a mediodía|mediodía|este mediodía|almuerzo|en la comida",
        .meal(.evening): "cena|en la cena", .part(.morning): "por la mañana|en la mañana|de la mañana", .part(.noon): "del mediodía",
        .part(.afternoon): "tarde|por la tarde|en la tarde|de la tarde", .part(.evening): "",
        .ago: "hace", .at: "a las|a la|sobre las|como a las|hacia las|a eso de las|sobre la|hacia la", .minute: "min|minuto|minutos",
        .hour: "h|hora|horas", .am: "am", .pm: "pm",
        .dayUnit: "día|días",
        .person: """
            madre|padre|mamá|papá|hijo|hija|hijos|marido|esposo|esposa|mujer|novio|novia|amigo|amiga|amigos|amigas|hermano|hermana|niño|niña|niños|bebé\
            |gato|perro|compañero|compañera|compañeros|jefe|jefa|familia|padres|abuela|abuelo|vecino|vecina|colegas
            """,
        .refusal(.question): "cuánto|cuánta|cuántos|cuántas|cuál|cuándo|por qué|cómo|puedo|debo|es|son|es que|cuando",
        .refusal(.negation): "no|nunca|nada|ningún|ninguno|ninguna|ni|jamás|tampoco|todavía no|aún no",
        .refusal(.thirdPerson): """
            ella|ellos|ellas|nosotros|tú|usted|ustedes|ha|han|has|hemos|bebió|tomó|bebieron|tomaron|bebimos|tomamos|toma|beben|toman|su|sus|para|le|les\
            |quien|que|nos|se|bebiste|tomaste|bebía|tomaba
            """,
        .refusal(.future): """
            voy|voy a|va|vas|vamos|van|beberé|tomaré|bebería|beber|tomar|quiero|quisiera|querría|necesito|tengo que|hay que|debería|mañana|pasado mañana\
            |luego voy|más tarde|pronto|próximo|próxima|recuérdame|recordar|objetivo|meta|ganas\
            |antes de esta noche|antes de la noche|para esta noche|hasta la noche
            """,
        .refusal(.otherDrink): """
            cerveza|cervezas|cervecita|birra|caña|cañas|vino|vinos|tinto|vino tinto|vino blanco|alcohol|sidra|ron|ginebra|cava|sangría|chupitos|licor\
            |batido|batidos|chocolate|chocolate caliente|cacao|jarabe|sirope|aceite|vinagre|nata|yogur|bebida energética|horchata|mojito|calimocho|clara\
            |vermut|pisco|mezcal|agua de colonia|agua de coco|agua oxigenada
            """,
        .part(.night): "noche|por la noche|en la noche|de la noche",
        .part(.dawn): "madrugada|de madrugada|de la madrugada|en la madrugada|por la madrugada",
        .dayPart(0, .dawn): "esta madrugada|hoy de madrugada",
        .dayPart(0, .smallHours): "en plena noche|en mitad de la noche|en medio de la noche",
        .lasting: "en",
        .during: "durante",
        .refusal(.unclear): """
            queda|quedan|quedaba|quedaban|falta|faltan|hay|había|llevo|llevaba|cabe|caben|contiene|sobra|sobran|derramado|derrama|derramé|comprado\
            |compré|pedido|pedí|llenar|llenado|llené|servido|tirado|tiré|olvidado|nevera|frigorífico|reserva
            """,
    ])

    // MARK: Italien

    private static let italian = DrinkLexicon("it", [
        .article: "un|uno|una|un'|un altro|un'altra", .number(0.5): "mezzo|mezza|mezz'|metà", .number(0.25): "un quarto|quarto", .number(0.75): "tre quarti",
        .andHalf: "e mezzo|e mezza", .times: "volte|per",
        .unit(1): "millilitro|millilitri|mililitri", .unit(10): "centilitro|centilitri", .unit(100): "decilitro|decilitri", .unit(1_000): "litro|litri",
        .ounce: "oncia|once", .pint: "pinta|pinte",
        .container(.glass): "bicchiere|bicchieri|bichiere|bichieri|bicchierone", .container(.cup): "tazza|tazze|tazzona|mug",
        .container(.bowl): "ciotola|ciotole|scodella|piatto",
        .container(.can): "lattina|lattine", .container(.bottle): "bottiglia|bottiglie",
        .container(.smallBottle): "bottiglietta|bottigliette|bottiglia piccola|piccola bottiglia",
        .container(.sip): "sorso|sorsi|sorsetto", .container(.flask): "borraccia",
        .container(.unknown): "caraffa|brocca|thermos|bottiglia grande|bottiglione|tazzina|tazzine|brick|boccale|calice",
        .drink("water"): "acqua|dacqua|lacqua|acqua naturale|acqua liscia|acqua del rubinetto|acqua minerale",
        .drink("sparkling"): "acqua frizzante|acqua gassata|acqua gasata|dacqua frizzante|acqua effervescente",
        .drink("tea"): "tè|the|tisana|tisane|infuso|tè verde|tè nero|tè freddo|the verde|the freddo|camomilla|matcha",
        .drink("coffee"): """
            caffè|caffe|caffelatte|caffè latte|caffè macchiato|caffè americano|cappuccio|decaffeinato|caffè lungo|caffè d'orzo|orzo|caffè freddo\
            |caffè con latte|caffè con il latte
            """,
        .drink("milk"): "latte|latte di mandorla|latte di soia|latte d'avena|latte di avena|latte intero|latte scremato|latte di cocco|latte di riso",
        .drink("juice"): "succo|succhi|spremuta|spremute|succo di frutta|spremuta d'arancia|succo d'arancia",
        .drink("soda"): "bibita|bibite|bibita gassata|gassosa|limonata|aranciata|chinotto|cedrata|coca zero|cocacola|estathé",
        .drink("soup"): "zuppa|zuppe|brodo|minestra|minestrone|vellutata|zuppa di verdure|brodo di pollo",
        .flavour: """
            verde|nero|menta|limone|arancia|mela|uva|pomodoro|ananas|pesca|pera|mango|fragola|carota|miele|zucchero|senza zucchero|senza latte|zenzero\
            |light|zero|vaniglia|pollo|verdure|pompelmo|ace|macchiato|albicocca|anguria|mirtillo
            """,
        .pill: """
            medicina|medicine|farmaco|farmaci|pastiglia|pastiglie|pillola|pillole|compressa|compresse|vitamina|vitamine|antibiotico|tachipirina|integratore\
            |capsula|capsule|integratori|confetti|compressina
            """,
        .filler: """
            io|o|il|lo|la|i|gli|le|l'|mio|mia|miei|mie|questo|questa|a|al|alla|nel|nella|dal|aggiungi|aggiungere|aggiungimi|segna|segnami|segnare\
            |annota|registra|metti|inserisci|per favore|perfavore|grazie|ciao|allora|quindi|ehm|poi|anche|ancora|altro|altra|altri|altre|in più|circa|solo\
            |soltanto|grande|grandi|piccolo|piccola|piccoli|piccole|freddo|fredda|fredde|freschi|fresco|fresca|caldo|calda|caldi|calde|pieno|piena|intero\
            |intera|totale|in totale|tutto|tutta|d'un fiato|ciascuno|ciascuna|ognuno|l'uno|adesso|proprio ora|poco fa|prima|già|a casa|in ufficio|al lavoro\
            |in palestra|bel|bella|buon|ghiaccio|appena|abbondante
            """,
        .link: "di|d'|del|della|dell'|da|dello", .and: "e|ed|più", .with: "con", .around: "dopo|prima di|prima della|prima del|senza|dopo il|dopo la",
        .drank: """
            bevuto|ho bevuto|o bevuto|ho appena bevuto|appena bevuto|finito di bere|ho finito di bere|bevuta|mi sono bevuto|mi sono bevuta|bevvi|ho bevuti\
            |mi sono scolato|mi sono scolata|scolato|mi sono fatto|mi sono fatta
            """,
        .took: "preso|ho preso|presa",
        .drinking: "bevo|sto bevendo|bevendo|prendo",
        .day(0): "oggi", .day(1): "ieri", .day(2): "l'altro ieri|altro ieri|l'altroieri|altroieri|avantieri",
        .dayPart(0, .morning): "stamattina|stamani|stamane|questa mattina|sta mattina", .dayPart(0, .afternoon): "questo pomeriggio|oggi pomeriggio",
        .dayPart(0, .evening): "stasera|questa sera|sta sera", .meal(.morning): "colazione|al risveglio|appena sveglio|appena sveglia",
        .meal(.noon): "mezzogiorno|pranzo|a pranzo|a mezzogiorno", .meal(.evening): "cena|a cena",
        .part(.morning): "mattina|mattino|di mattina|del mattino|la mattina", .part(.afternoon): "pomeriggio|di pomeriggio|del pomeriggio",
        .part(.evening): "sera|di sera|la sera", .ago: "fa", .at: "alle|alle ore|verso le|all'|intorno alle|dalle", .minute: "min|minuto|minuti",
        .hour: "h|ora|ore", .dayUnit: "giorno|giorni",
        .person: """
            madre|padre|mamma|papà|figlio|figlia|figli|marito|moglie|fidanzato|fidanzata|ragazzo|ragazza|amico|amica|amici|amiche|fratello|sorella|bambino\
            |bambina|bambini|neonato|gatto|cane|collega|colleghi|colleghe|capo|famiglia|genitori|nonna|nonno|vicino|vicina
            """,
        .refusal(.question): "quanto|quanta|quanti|quante|quale|quali|quando|perché|come|posso|devo|cosa|che cosa|sono",
        .refusal(.negation): "non|mai|niente|nulla|nessuno|nessuna|nessun|no|né|neanche|nemmeno",
        .refusal(.thirdPerson): """
            lui|lei|loro|noi|voi|tu|ha|hanno|abbiamo|hai|avete|beve|bevono|beveva|bevevano|suo|sua|suoi|sue|che|chi|ci|gli ho|le ho|ti|si|per il|per la\
            |per mia|per mio|per i
            """,
        .refusal(.future): """
            berrò|berrei|prenderò|bere|prendere|voglio|vorrei|vado|bisogna|dovrei|domani|dopodomani|più tardi|presto|prossimo|prossima|ricordami|obiettivo\
            |voglia|serve|servono|fra|tra\
            |entro stasera|prima di stasera|entro sera|entro oggi
            """,
        .refusal(.otherDrink): """
            birra|birre|birretta|vino|vini|vino rosso|vino bianco|rosso|alcol|sidro|grappa|amaro|spumante|liquore|frullato|frullati|cioccolata\
            |cioccolata calda|cacao|sciroppo|olio|aceto|panna|yogurt|energy drink|spritz|aperitivo|limoncello|sangria|sambuca|negroni|acqua di colonia\
            |acqua ossigenata|acqua di cocco
            """,
        .part(.smallHours): "notte|di notte|la notte|della notte",
        .dayPart(0, .smallHours): "stanotte|la notte scorsa|questa notte|nel cuore della notte|in piena notte",
        .owns: "ho",
        .lasting: "in",
        .clock(.one): "verso l'una|alla una",
        .clock(.halfPastNoon): "mezzogiorno e mezzo|mezzogiorno e mezza",
        .during: "durante",
        .refusal(.unclear): """
            resta|restano|rimane|rimangono|rimasto|rimasta|avanza|avanzano|manca|mancano|c'è|contiene|rovescia|rovesciato|rovesciata|comprato|comprata\
            |ordinato|ordinata|riempito|riempita|riempire|versato|versata|buttato|dimenticato|frigo|frigorifero|scorta
            """,
    ])
}

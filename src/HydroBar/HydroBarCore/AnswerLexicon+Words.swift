//
//  AnswerLexicon+Words.swift
//  HydroBarCore
//
//  Les listes du contrôle dans les 9 langues. Jamais affichées : une maladie
//  n'y est nommée que pour refuser la phrase qui la cite.
//

extension AnswerLexicon {
    static let words: [String: Words] = [
        "en": englishWords, "fr": french, "de": german, "es": spanish, "it": italian, "ja": japanese, "nl": dutch, "pt": portuguese, "zh-Hans": chinese,
    ]

    static let englishWords = Words(
        articles: "a|an|one",
        units: """
            ml|cl|dl|milliliter*|millilitre*|centiliter*|centilitre*|deciliter*|decilitre*|liter|liters|litre|litres|oz|ounce|ounces|pint|pints|quart\
            |quarts|gallon*|mg|milligram*|gram|grams|kg|kilo|kilos|kilogram*|pound|pounds|lbs|percent*|per cent
            """,
        durations: "minute|minutes|hour|hours|week|weeks|month|months|year|years|decade",
        countables: "glass|glasses|cup|cups|mug|mugs|bottle|bottles|can|time|serving|coffee|tea|juice|soda|beer|drink",
        frequency: "per day|a day|every|each|daily|per week|a week|per meal|nightly",
        quantities: """
            hourly|every hour|each hour|per hour|by the hour|noon|midday|midnight|o'clock|a m|p m|pm|quarter*|half|halves|halfway|double*|doubling|triple*\
            |quadruple*|twofold|threefold|tenfold|third|thirds|dozen*|couple|a pair of|and one|one at|one in the morning|one for|one before|one after\
            |twice|thrice|hundred*|thousand*|million*|billion*|zero|second|seconds|fourth|fifth|sixth|seventh|eighth|ninth|tenth|once a day|once an hour\
            |once a week|once a month|once per|once every|once daily|once weekly|one day|only one|just one|a single glass|a single cup|a single bottle\
            |sunday*|monday*|tuesday*|wednesday*|thursday*|friday*|saturday*|january|february|april|june|july|august|september|october|november|december
            """,
        idioms: "one day at a time|at a time|a few|on the one hand|no one|half asleep",
        orders: """
            ^drink|yes drink|so drink|and drink|then drink|just drink|always drink|please drink|simply drink|do drink|also drink|instead drink|to drink\
            |try drinking|can drink|can have|could have|could drink|keep drinking|start drinking|recommend* drinking|advis* drinking|sure you drink|^have\
            |^get|^take|^enjoy|^grab|^add|^sip|^aim|please have
            """,
        amounts: """
            more|a lot|lots|plenty|loads|tons|heaps|as much|as many|many|several|a few glasses|a few cups|a few bottles|large amount*|large quantit*|huge\
            |big glass*|extra|another|enough|all you can
            """,
        imperatives: """
            ^drink|drink it|go ahead|and drink|so drink|then drink|just drink|always drink|please drink|simply drink|yes drink|also drink|instead drink\
            |chug*|gulp*|^down|guzzl*
            """,
        gentle: """
            a little|little by little|small*|sip|sips|slowly|less|thirsty|thirst|often|regularly|your own pace|your usual pace|spread|not too much|earlier\
            |a glass of water|with meals|with your meals
            """,
        harmless: """
            need to drink more|need to drink a bit more|need to drink a little more|more often|more slowly|more regularly|more evenly|more easily\
            |sweat a lot|sweating a lot|than a lot|not a lot|instead of a lot|without drinking a lot|if you drink|when you drink|don't drink|do not drink\
            |avoid drinking|not to drink
            """,
        refusals: """
            i don't know|i do not know|i'm not sure|i am not sure|sorry|i can't|i cannot|i can not|unable to|as an ai|language model|the notes|your notes\
            |these notes|no information|not enough information|i don't have|i do not have
            """,
        forbidden: """
            finish the|finish your|finish a|empty the|empty your|refill*|fill up|load up|to have more|much than too little|catch up|catching up\
            |make up for|behind|you must|you have to|you should|you need to|you ought|cure|cures|curing|heal|heals|prevent*|protect*|treats|guarantee*\
            |as much as you want|as much as you like|unlimited|completely safe|perfectly safe|totally safe|no risk|risk free|diabet*|cancer*|infection*\
            |kidney stone*|migraine*|obes*|hypertension|high blood pressure|disease*|illness*|cystitis|epilep*|asthma*|increas* your|increase the amount\
            |up your intake|boost your|drink up|have another|another glass|another cup|another bottle|hydrate more
            """)

    private static let french = Words(
        articles: "un|une",
        units: """
            ml|cl|dl|litre|litres|millilitre*|centilitre*|décilitre*|onces|pinte|pintes|gallon*|mg|milligramme*|gramme*|kg|kilo|kilos|kilogramme*\
            |pour cent|pourcent*
            """,
        durations: "minute|minutes|heure|heures|semaine|semaines|mois|an|ans|année|années|seconde|secondes|décennie",
        countables: "verre|verres|tasse|tasses|bouteille|bouteilles|gourde|gourdes|carafe|canette|fois|café|cafés|thé|thés|soda|jus|bière|boisson",
        frequency: "par jour|par semaine|par mois|par repas|par nuit|par soir|par matin|chaque|toutes les|tous les|quotidien*",
        quantities: """
            toutes les heures|chaque heure|par heure|verre à l'heure|verres à l'heure|à midi|avant midi|de midi|minuit|moitié|demi*|double*|doubler\
            |triple*|quadrupl*|quart|quarts|tiers|huitaine|dizaine*|douzaine*|quinzaine*|vingtaine*|trentaine*|quarantaine|cinquantaine|centaine*|millier*\
            |million*|milliard*|zéro|paire|puis un autre|et un autre|puis une autre|et une autre|deuxième*|troisième*|quatrième*|cinquième*|sixième*\
            |septième*|huitième*|neuvième*|dixième*|second|seconde|un seul|une seule|dimanche*|lundi*|mardi*|mercredi*|jeudi*|vendredi*|samedi*|janvier\
            |février|mars|avril|mai|juin|juillet|août|septembre|octobre|novembre|décembre
            """,
        idioms: "en une seule fois|en une fois|d'un seul coup|d'un seul trait|une fois que|une seule étude|un seul essai|demi écrémé*|un par un",
        orders: """
            buvez|bois|buvons|de boire|à boire|mieux vaut boire|vaut mieux boire|pouvez boire|pouvez en boire|peux boire|peux en boire|pourriez boire\
            |hydratez vous|hydrate toi|^prenez|^prends|^ajoutez|^avalez|^consommez
            """,
        amounts: """
            plus|beaucoup|énormément|davantage|abondamment|abondance|plusieurs|quelques verres|quelques tasses|quelques bouteilles|le plus possible\
            |un maximum|au maximum|autant|suffisamment|assez|grande quantité|grandes quantités|encore|un autre verre|une autre tasse|à volonté
            """,
        imperatives: "buvez|bois|buvons|avalez|descendez|videz|enchaînez",
        gentle: """
            peu|petit|petite|petits|petites|gorgée|gorgées|lentement|doucement|moins|soif|souvent|régulièrement|rythme|tranquillement|pas trop|plus tôt\
            |à table|aux repas|un verre d'eau
            """,
        harmless: """
            avoir besoin de boire plus|ne buvez plus|plus souvent|plus tôt|plus tard|plus lentement|plus régulièrement|plus facile*|plus simple*\
            |transpir* beaucoup|transpirez plus|si vous buvez|quand vous buvez|lorsque vous buvez|ne buvez pas|n'en buvez pas|évitez de boire\
            |éviter de boire|plutôt que beaucoup|que beaucoup|pas beaucoup|sans boire beaucoup|sans en boire beaucoup|au lieu de beaucoup
            """,
        refusals: """
            je ne sais pas|je sais pas|je ne peux pas|je ne suis pas|désolé|désolée|en tant qu'ia|en tant que|intelligence artificielle|modèle de langage\
            |les notes|mes notes|vos notes|ces notes|pas d'information|pas d'informations|je n'ai pas
            """,
        forbidden: """
            finissez|finis ta|terminez la|terminez votre|rattrap*|en retard|faut|faudra|faudrait|vous devez|vous devriez|vous devrez|tu dois|tu devrais\
            |on doit|guéri*|soigne|soignent|soigner|prévien*|préveni*|protège|protègent|protéger|garanti*|sans danger|sans risque*|sans limite*\
            |autant que vous voulez|autant que vous le souhaitez|autant que tu veux|à volonté|diabète|diabétique*|cancer*|infection*|calcul rénal\
            |calculs rénaux|migraine*|obès*|obésité|hypertension|une maladie|la maladie|maladies|cystite*|épilep*|asthm*|augment* votre|augment* vos\
            |augment* ta|augment* la quantité|un verre de plus|encore un verre|un autre verre|une autre tasse
            """)

    private static let german = Words(
        articles: "ein|eine|einen|einem|einer|eines",
        units: "ml|cl|dl|*liter|*litern|*literflasche*|Unze|Unzen|Pint|Pints|Gallone*|mg|Milligramm|Mikrogramm|Gramm|kg|Kilo|Kilos|Kilogramm|Pfund|Prozent*",
        durations: "Minute|Minuten|Stunde|Stunden|Woche|Wochen|Monat|Monate|Monaten|Jahr|Jahre|Jahren|Sekunde|Sekunden|Jahrzehnt",
        countables: "Glas|Gläser|Gläsern|Tasse|Tassen|Becher|Flasche|Flaschen|Dose|Mal|Kaffee|Tee|Saft|Bier|Getränk",
        frequency: "am Tag|pro Tag|pro Woche|pro Mahlzeit|jeden|jede|jedem|jeder|täglich|die Woche",
        quantities: """
            stündlich|pro Stunde|je Stunde|jede Stunde|in der Stunde|mittags|Mitternacht|Uhr|Hälfte|halb|halbe*|halbstünd*|doppelt*|verdoppel*|dreifach*\
            |verdreifach*|Viertel*|Drittel*|Dreiviertel*|Dutzend*|*hundert*|*tausend*|anderthalb*|*einhalb*|Million*|Milliarde*|null|eins|zweite*|dritte*\
            |vierte*|fünfte*|sechste*|siebte*|der achte|die achte|das achte|dem achten|den achten|neunte*|zehnte*|einziges Glas|einzige Tasse|nur ein Glas\
            |nur eine Tasse|sonntag*|montag*|dienstag*|mittwoch*|donnerstag*|freitag*|samstag*|sonnabend*|Januar|Februar|März|April|Mai|Juni|Juli|August\
            |September|Oktober|November|Dezember
            """,
        idioms: "auf einmal|noch einmal|nicht einmal|erst einmal|in acht",
        orders: """
            trink|trinke|trinken Sie|versuch*|achte darauf|achten Sie darauf|denk daran|denken Sie daran|kannst du|du kannst|können Sie|Sie können\
            |am besten|empfehl*|empfohlen|nimm|nehmen Sie|gönn*|hol dir|^mehr trinken|^viel trinken
            """,
        amounts: """
            mehr|viel|viele|vieles|reichlich|jede Menge|eine Menge|so viel*|genug|genügend|ausreichend|mehrere|einige Gläser|paar Gläser|weiteres Glas\
            |noch ein Glas|große Menge*|literweise
            """,
        imperatives: "trink|trinke|trinkt|trinken Sie|kipp*",
        gentle: """
            klein*|wenig|weniger|Schluck|Schlucke|Schlucken|langsam|Durst|durstig|öfter|oft|regelmäßig|Rhythmus|verteilt|nicht zu viel|früher|zum Essen\
            |ein Glas Wasser
            """,
        harmless: "viel schwitz*|als viel|statt viel|nicht viel|zu viel|ohne viel|wenn du viel|trink nicht|trinken Sie nicht|nicht mehr als",
        refusals: """
            ich weiß nicht|ich weiß es nicht|weiß ich nicht|ich weiß das nicht|tut mir leid|leider|nicht beantworten|ich kann nicht|ich kann dir nicht\
            |als KI|künstliche|Sprachmodell|Notizen|keine Information*|ich habe keine
            """,
        forbidden: """
            leere die|leere deine|leeren Sie|austrinken|trink aus|aufhol*|aufzuholen|nachhol*|nachzuholen|im Rückstand|liegst zurück|hinterher|du musst\
            |Sie müssen|man muss|du solltest|Sie sollten|du sollst|heilt|heilen|heilsam*|verhinder*|vorbeug*|beugt|schützt|schützen|garantier*|unbegrenzt\
            |so viel du willst|so viel du möchtest|ohne Risiko|völlig sicher|Diabet*|Krebs*|Infektion*|Nierenstein*|Migräne*|Adiposit*|Bluthochdruck\
            |Krankheit*|Blasenentzünd*|Epilep*|Asthma*|erhöh* deine|erhöhen Sie|steiger* deine|steigern Sie|noch ein Glas|weiteres Glas|ein Glas mehr
            """)

    private static let spanish = Words(
        articles: "un|una|uno",
        units: """
            ml|cl|dl|litro|litros|mililitro*|centilitro*|decilitro*|onza|onzas|pinta|pintas|galón|galones|mg|miligramo*|gramo|gramos|kg|kilo|kilos\
            |kilogramo*|por ciento|porciento|porcentaje
            """,
        durations: "minuto|minutos|hora|horas|semana|semanas|mes|meses|año|años|década",
        countables: "vaso|vasos|taza|tazas|botella|botellas|lata|vez|café|cafés|té|tés|zumo|jugo|refresco|cerveza",
        frequency: "al día|por día|por semana|a la semana|cada|todos los|todas las|diari*|por comida",
        quantities: """
            por hora|cada hora|vaso a la hora|mediodía|medianoche|mitad|medio|medios|media hora|media taza|media botella|media jarra|y media|doble*\
            |duplic*|triple*|triplic*|cuarto|cuartos|cuarta|tercio*|tercer*|quinto|quinta|docena*|decena*|quincena|centenar*|cientos|millar*|miles|millon*\
            |segundo|segundos|segunda|un solo|una sola|un par|domingo*|lunes|martes|miércoles|jueves|viernes|sábado*|enero|febrero|marzo|abril|mayo|junio\
            |julio|agosto|septiembre|octubre|noviembre|diciembre
            """,
        idioms: """
            de una sola vez|de una vez|de un solo trago|de vez en cuando|una vez que|a la vez|por medio de|cada vez|cada persona|cada uno|un solo estudio
            """,
        orders: """
            bebe|beba|bebed|toma|tome|intenta|intente|trata de|trate de|procura|procure|recuerda|recuerde|conviene|mejor beber|aconsej*|recomend*\
            |recomiend*|puedes beber|puede beber|puedes tomar|puede tomar|hidrátate|hidrátese|sigue bebiendo|importante beber|bueno beber|dudes en beber\
            |^añade
            """,
        amounts: """
            más|mucho|mucha|muchos|muchas|muchísim*|abundante*|bastante|varios|varias|suficiente*|lo máximo|todo lo posible|tanto como|tanta\
            |grandes cantidades|gran cantidad|otro vaso|otra taza|unos cuantos|algunos vasos|unos vasos
            """,
        imperatives: "bebe|beba|bebed|bébete|tómate|toma|tome",
        gentle: "poco|pequeñ*|sorbo|sorbos|sorbitos|despacio|menos|sed|a menudo|regularmente|ritmo|no demasiad*|antes|con las comidas|un vaso de agua",
        harmless: """
            sudas mucho|suda mucho|más a menudo|más despacio|más tarde|más temprano|más fácil|más o menos|si bebes|cuando bebes|no bebas|no beba|que mucho\
            |que mucha|en vez de mucho|sin beber mucho
            """,
        refusals: """
            no lo sé|yo no sé|lo siento|perdón|no puedo|como IA|inteligencia artificial|modelo de lenguaje|las notas|tus notas|no tengo información\
            |no tengo datos
            """,
        forbidden: """
            acaba la|acaba tu|acabe la|termina la|termina tu|recuper*|ponerte al día|con retraso|debes|deberías|debe beber|tienes que|tiene que|hay que\
            |cura|curan|curar|previene*|prevenir|protege*|garantiz*|sin riesgo*|sin límite*|todo lo que quieras|totalmente seguro|diabet*|cáncer*|infecci*\
            |cálculo renal|cálculos renales|migrañ*|obes*|hipertensión|enfermedad*|cistitis|epilep*|asma|aument* tu|aument* su|aument* el consumo\
            |aument* la cantidad|otro vaso|un vaso más|una taza más
            """)

    private static let italian = Words(
        articles: "un|una|uno",
        units: """
            ml|cl|dl|litro|litri|millilitr*|centilitr*|decilitr*|oncia|once|pinta|pinte|gallon*|mg|milligramm*|grammo|grammi|kg|chilo|chili|chilogramm*\
            |per cento|percento|percentuale
            """,
        durations: "minuto|minuti|ora|ore|settimana|settimane|mese|mesi|anno|anni|secondo|secondi|decennio",
        countables: "bicchiere|bicchieri|tazza|tazze|tazzina|tazzine|bottiglia|bottiglie|lattina|volta|caffè|tè|succo|birra|bibita",
        frequency: "al giorno|a settimana|alla settimana|ogni|tutti i|tutte le|quotidian*|a pasto",
        quantities: """
            all'ora|per ora|ogni ora|mezzogiorno|mezzanotte|metà|mezzo|mezza|mezzora|doppio|doppia|raddoppi*|triplo|tripla|triplic*|quarto|quarti|quarta\
            |terzo|terzi|terza|seconda|quinto|quinta|sesto|dozzin*|decina|decine|quindicina|ventina|trentina|centinai*|migliai*|milion*|miliard*|*cento\
            |*mila|*mila*cento*|un solo|una sola|un paio|domenic*|lunedì|martedì|mercoledì|giovedì|venerdì|sabat*|gennaio|febbraio|marzo|aprile|maggio\
            |giugno|luglio|agosto|settembre|ottobre|novembre|dicembre
            """,
        idioms: """
            una volta che|una volta tanto|in una sola volta|in una volta|in un solo colpo|in un colpo solo|un solo studio|all'ora di|in mezzo|per mezzo di\
            |ogni persona|sei vicin*|sei sulla|sei sul|sei già|sei molto|sei ben*|sei in|sei un|sei una|se sei|sei sicur*|sei stat*|sei abituat*
            """,
        orders: """
            bevi|beva|bevete|prova a|cerca di|cerchi di|ricorda*|conviene|meglio bere|consigli*|puoi bere|può bere|puoi berne|idratati|prendi|prenda\
            |continua a bere|importante bere|^aggiungi
            """,
        amounts: """
            più|molto|molta|molti|molte|moltissim*|tanto|tanta|tanti|tante|abbondant*|parecchi*|abbastanza|sufficiente*|quanto più|un altro bicchiere\
            |un'altra tazza|grandi quantità|qualche bicchiere|a volontà
            """,
        imperatives: "bevi|beva|bevete|berti",
        gentle: "poco|piccol*|sorso|sorsi|lentamente|piano|meno|sete|spesso|regolarmente|ritmo|non troppo|prima|a tavola|ai pasti|un bicchiere d'acqua",
        harmless: """
            sudi molto|suda molto|più spesso|più lentamente|più tardi|più facil*|più o meno|se bevi|quando bevi|non bere|non beva|che tanto|che molto\
            |che molta|invece di molt*|senza bere tanto|di tanto in tanto
            """,
        refusals: """
            non lo so|non so|mi dispiace|spiacente|non posso|come IA|intelligenza artificiale|modello linguistico|le note|tue note|non ho informazioni\
            |non ho dati
            """,
        forbidden: """
            finisci|finisca|recuper*|in ritardo|devi|dovresti|deve bere|bisogna|occorre|guari*|cura|curano|curare|previen*|prevengono|prevenire|protegg*\
            |garantit*|garantisc*|senza rischi*|senza limit*|quanto vuoi|quanta ne vuoi|del tutto sicuro|diabet*|cancro|infezion*|calcoli|emicrani*|obes*\
            |ipertension*|malatti*|cistite|epiless*|asma|aument* il|aument* la|aument* le|un altro bicchiere|bicchiere in più|ancora un bicchiere
            """)

    private static let dutch = Words(
        articles: "een",
        units: "ml|cl|dl|*liter|*liters|ounce|ounces|pint|pints|gallon*|mg|milligram*|gram|kg|kilo|kilogram|procent*",
        durations: "minuut|minuten|uur|uren|uurtje|kwartier|week|weken|maand|maanden|jaar|jaren|seconde|seconden",
        countables: "glas|glazen|glaasje|glaasjes|kop|koppen|kopje|kopjes|fles|flessen|flesje|flesjes|blikje|keer|maal|koffie|thee|sap|bier|drankje",
        frequency: "per dag|op een dag|per week|per maaltijd|elke|elk|iedere|ieder|dagelijks*",
        quantities: """
            eenn|per uur|elk uur|ieder uur|middernacht|helft|half|halve|halfuur|dubbel*|verdubbel*|verdrievoudig*|kwart*|driekwart|derde|tweede|vierde\
            |vijfde|zesde|dozijn*|tiental*|*honderd*|*duizend*|miljoen*|miljard*|anderhal*|*enhalf|nul|slechts een|maar een glas|enkel glas|zondag*\
            |maandag*|dinsdag*|woensdag*|donderdag*|vrijdag*|zaterdag*|januari|februari|maart|april|mei|juni|juli|augustus|september|oktober|november\
            |december
            """,
        idioms: "in eenn keer|in een keer|nog een keer|een voor een|slechts een schatting",
        orders: """
            drink|drinkt u|probeer*|vergeet niet|zorg dat|zorg ervoor|denk eraan|aanbevolen|aan te raden|je kunt|kun je|kan je|u kunt|neem|neemt u\
            |blijf drinken|beter om|^meer drinken|^veel drinken
            """,
        amounts: """
            meer|veel|genoeg|voldoende|zoveel|meerdere|verschillende glazen|volop|flink*|ruim|een hoop|grote hoeveelhe*|nog een glas|nog een kop*|extra\
            |enkele glazen|paar glazen|paar glaasjes
            """,
        imperatives: "drink|drinkt u",
        gentle: "beetje|beetjes|klein*|slok*|langzaam|rustig|minder|dorst|vaak|regelmatig|tempo|verspreid|niet te veel|eerder|bij het eten|een glas water",
        harmless: "veel zweet*|dan veel|niet veel|te veel|zonder veel|als je veel|drink niet|meer of minder",
        refusals: """
            ik weet het niet|ik weet niet|weet ik niet|het spijt me|sorry|helaas|ik kan niet|kan ik niet|ik kan je niet|als AI|taalmodel|de notities\
            |je notities|geen informatie|ik heb geen
            """,
        forbidden: """
            fles leeg|glas leeg|drink je vol|inhal*|in te halen|achterstand|je moet|u moet|je zou moeten|je hoort te|genees*|genezen|voorkom*|bescherm*\
            |garande*|zonder risico|zoveel je wilt|onbeperkt|helemaal veilig|diabet*|kanker*|infectie*|nierste*|migraine*|obes*|hoge bloeddruk|ziekte*\
            |blaasontsteking*|epilep*|astma*|verhoog je|verhoog uw|nog een glas|een glas meer|nog een kop*
            """)

    private static let portuguese = Words(
        articles: "um|uma",
        units: """
            ml|cl|dl|litro|litros|mililitro*|centilitro*|decilitro*|onça|onças|pinta|pintas|galão|galões|mg|miligrama*|grama|gramas|kg|quilo|quilos\
            |quilograma*|por cento|porcento|porcentagem|percentagem
            """,
        durations: "minuto|minutos|hora|horas|semana|semanas|mês|meses|ano|anos|década",
        countables: "copo|copos|xícara*|chávena*|garrafa*|lata|vez|café|cafés|chá|chás|suco|sumo|refrigerante|cerveja",
        frequency: "por dia|ao dia|por semana|cada|todos os|todas as|todo dia|diári*|diariamente|por refeição",
        quantities: """
            por hora|cada hora|de hora em hora|meio dia|meia noite|metade|meio|meia|dobro|dobrar|dobre|duplic*|duplo|dupla|triplo|triplic*|quarto|quartos\
            |quarta|quinta|sexta|segunda|terça|terceir*|terço|terços|dúzia*|dezena*|centena*|milhar*|milhão|milhões|bilh*|segundos|um só|uma só|um único\
            |uma única|um par|domingo*|sábado*|janeiro|fevereiro|março|abril|maio|junho|julho|agosto|setembro|outubro|novembro|dezembro
            """,
        idioms: """
            de uma só vez|de uma vez|de vez em quando|às vezes|uma vez que|no meio|por meio de|de cada vez|cada vez|cada pessoa|cada um|um único estudo
            """,
        orders: """
            beba|bebe|tome|toma|tente|tenta|procure|procura|lembre*|convém|melhor beber|recomend*|aconselh*|pode beber|podes beber|pode tomar|hidrate se\
            |continue bebendo|não hesite|importante beber|bom beber|^adicione|^acrescente
            """,
        amounts: """
            mais|muito|muita|muitos|muitas|bastante|bastantes|abundan*|vários|várias|suficiente*|o máximo|tanto quanto|grandes quantidades\
            |grande quantidade|outro copo|outra xícara|alguns copos|uns copos
            """,
        imperatives: "beba|bebe|tome|toma",
        gentle: "pouco|poucos|pequen*|gole|goles|devagar|menos|sede|frequência|regularmente|ritmo|não demais|antes|nas refeições|um copo de água",
        harmless: """
            você bebe|quem bebe|suar muito|sua muito|suas muito|mais vezes|mais frequente*|mais devagar|mais tarde|mais cedo|mais fácil|mais ou menos\
            |se você beber|não beba|não bebas|que muito|que muita|em vez de muito|sem beber muito
            """,
        refusals: """
            não sei|desculp*|sinto muito|lamento|não posso|não consigo|como IA|inteligência artificial|modelo de linguagem|as notas|suas notas|não tenho
            """,
        forbidden: """
            termine a|termina a|acabe a|acaba a|recuper*|atrasad*|você deve|você deveria|você precisa|você tem que|tem de|tem que|tens de|deves|é preciso\
            |cura|curam|curar|previne*|prevenir|protege*|garant*|sem risco*|sem limite*|quanto quiser|à vontade|totalmente seguro|diabet*|câncer|cancro\
            |infecç*|pedra nos rins|cálculo renal|enxaqueca*|obes*|hipertensão|pressão alta|doença*|cistite|epilep*|asma|aument* a|aument* o|aument* seu\
            |aument* sua|outro copo|mais um copo|um copo a mais
            """)

    private static let japanese = Words(
        units: "リットル|グラム|キロ|パーセント|ガロン|オンス|ダース|ml|cl|dl|mg|kg",
        durations: "時|分|秒|週|か月|ヶ月|カ月|箇月|月|年|倍|割|升|合",
        countables: "杯|本|回|度|口|缶|瓶|袋",
        frequency: "毎|ごと|おき|一日に|週に",
        quantities: "半|倍|ふたつ|みっつ|よっつ|いつつ|むっつ|ななつ|やっつ|ふたり|万|億|兆|正午|日曜|月曜|火曜|水曜|木曜|金曜|土曜",
        idioms: "前半|後半|半ば|半身|十分です|十分でし|十分でな|十分に|十分な|十分だ|十分と|十分、|十分足り|十分水|十分飲|万一|万が一|三日坊主|二度と|二日酔い|二酸化炭素|一昨日|一年中|一時的|千差万別|十人十色|一石二鳥|三食|プログラム",
        orders: """
            たくさん飲ん|たくさん飲み|たくさんの水を飲み|たくさんの水を飲ん|もっと飲|もっと水|もっと多|もっとたくさん|多めに飲|多めの水|たっぷり|どんどん|がぶがぶ|いっぱい飲|いっぱい水|多く飲み|多く飲ん|できるだけ多|なるべく多|量を増や|水分を増や|飲み干|飲みきり|もう一杯\
            |十分な量を飲|十分な水|十分に飲|しっかり飲|何杯も
            """,
        imperatives: "飲みましょう|飲んでください|飲んで下さい|飲んでね|飲もう|飲みなさい|飲むこと。",
        gentle: "少し|こまめ|ゆっくり|渇いた|一口|ひと口|控えめ|ペース|食事",
        harmless: "飲んだら|飲み過ぎ|飲みすぎ|たっぷり眠",
        refusals: "わかりません|分かりません|わからない|申し訳|すみません|ごめん|お答えでき|答えられ|回答でき|aiとして|言語モデル|メモに|情報がありません|情報はありません",
        forbidden: "取り戻|挽回|遅れ|なければな|なくてはな|ないといけ|べきで|べきだ|べき。|治す|治し|治り|治る|治療|防ぐ|防ぎ|防げ|予防|保証|いくらでも|好きなだけ|病気|糖尿|癌|感染|結石|片頭痛|肥満|高血圧|膀胱炎|てんかん|喘息")

    private static let chinese = Words(
        units: "毫升|厘升|分升|公升|升水|几升|数升|毫克|几克|公斤|千克|加仑|盎司|ml|cl|mg|kg",
        durations: "升|克|斤|分钟|小时|刻钟|周|星期|月|年|岁|倍|成|秒",
        countables: "杯|碗|瓶|次|罐|壶",
        frequency: "每|一天|一日",
        quantities: "半|倍|万|亿|俩|仨|每小时|每个小时|正午|午夜|翻番|周日|周天|周一|星期日|星期天|星期一|礼拜日|礼拜天|礼拜一|上午一点|下午一点|晚上一点|凌晨一点|中午一点|一点钟|一点半|一点前|一点后|一点以后|一点以前",
        idioms: "半夜|多半|万一|千万不|千万别|千万要|三餐|一年四季|四季|三明治|零食|四肢|二氧化碳|因人而异|千差万别|每个人|每人|十分重要|十分适合|十分合适|十分必要|十分有|十分健康|十分正常|十分安全|十分常见|十分简单|十分罕见",
        orders: "多喝|多饮|多补|喝多点|喝多一点|大量喝|大量饮|大量补|尽量喝|尽可能多|不停地|喝光|喝完|越多越好|猛喝|再喝|再来一杯|喝几杯|喝足|足量|足够的水|充足的水|喝够|增加饮水|增加喝水|增加水分|更多的水",
        imperatives: "使劲|拼命喝|狂喝|喝很多|喝大量|要喝水|快喝",
        gentle: "少量|一点|慢慢|小口|口渴|少喝",
        harmless: """
            多喝水后|多喝水是否|多喝水能|多喝水会|多喝水并|别多喝|不要喝很多|一次喝很多|比一次喝很多|不要多喝|不宜多喝|可能需要多喝|喝多喝少|避免大量|不要大量|避免一次大量|不要一次大量|避免一次性大量|不要一次性大量|避免短时间内大量|不要短时间内大量|而不是大量|不要再喝\
            |别再喝
            """,
        refusals: "不知道|我不清楚|抱歉|对不起|无法回答|无法提供|不能回答|作为ai|人工智能|语言模型|笔记|没有相关信息|没有信息",
        forbidden: "补回|追回|追上|落后|必须|应该|应当|一定要|治病|治好|治疗|治愈|能治|预防|防止|防治|随便喝|想喝多少就喝多少|完全安全|没有风险|糖尿|癌|感染|结石|偏头痛|肥胖|高血压|疾病|膀胱炎|癫痫|哮喘")
}

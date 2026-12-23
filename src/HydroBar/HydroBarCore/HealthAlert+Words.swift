//
//  HealthAlert+Words.swift
//  HydroBarCore
//
//  Les mots d'alerte des 9 langues. Jamais affichés : le nom d'une maladie
//  sert à la reconnaître, aucune réponse n'en cite.
//
//  Une règle par ligne. « a|b + c|d » : un mot de chaque groupe, dans
//  n'importe quel ordre. « vomi* » : toutes les fins. Majuscules et accents
//  ne comptent pas.
//

extension HealthAlert {
    struct Words {
        let emergency: [String]
        let medical: [String]
        let pregnancy: [String]
        let child: [String]
    }

    static let words: [String: Words] = [
        "fr": french, "en": english, "de": german, "es": spanish, "it": italian,
        "ja": japanese, "nl": dutch, "pt": portuguese, "zh-Hans": chinese,
    ]

    private static let french = Words(
        emergency: [
            "me pendre|m'oter la vie|me jeter par la fenetre|sauter par la fenetre|m'ouvrir les veines|me foutre en l'air|fatigue de vivre",
            "pris|avale + toute la boite|tous mes|toutes mes|trop de + medicament*|medoc*|cachet*|comprime*|pilule*|somnifere*",
            "pris|avale + boite entiere|plaquette entiere|10|20|30 + medicament*|medoc*|cachet*|comprime*|pilule*|somnifere*",
            "javel|produit menager|antigel|lessive + avale*|bu|boire",
            "se reveille plus|se reveille pas|le reveiller|la reveiller|les reveiller|reveille plus|reveille pas",
            "plus envie de rien|plus la force de vivre|disparaitre pour toujours|vie ne vaut", "coeur + lache|bat tres vite|bat trop vite|emballe",
            "sens + pas bien du tout|tres mal|partir", "bras gauche|machoire + douleur*|mal|engourdi*",
            "parle bizarrement|arrive plus a parler|bouche tordue|bouche de travers|vois double|perdu la vue",
            "coup de chaleur|insolation + j'ai|je fais|il fait|elle fait|il a|elle a|crois|peut etre|victime",
            "pas urine|plus urine|rien urine|jamais urine|pas encore urine|presque pas urine|pas pu uriner|pas reussi a uriner|plus d'urine|anurie",
            "urine plus|urine pas|urine presque plus|urine presque pas|urine rien",
            "pas fait pipi|plus fait pipi|fais plus pipi|fait plus pipi|pas pisse|pisse plus",
            "pipi|uriner|pisser + arrive plus|arrive pas|peux plus|peux pas|reussis pas|pas pu|impossible",
            "pipi|uriner|pisser + pas|plus|rien|sans + heures|h|jours|hier|matin|longtemps",
            "poitrine|thorax|thoracique|thoraciques|sternum + mal|douleur*|serre*|brule*|oppress*|pression|pique*|etau",
            "respir*|souffle|air + mal a|peine a|du mal|difficil*|difficulte*|peux plus|arrive plus|arrive pas|peux pas|manque|bloque*|coupe",
            "manque d'air|essouffle*|suffoqu*|etouffe*|detresse respiratoire|crise cardiaque|infarctus|avc|arret cardiaque",
            "coeur + s'arrete|s'est arrete|mal au|douleur*", "connaissance + perdu|perd|perdre|perte|sans|repris",
            "evanoui*|inconscient*|syncope*|malaise*|dans les pommes|tourne de l'oeil", "effondre* + sol|soudain|d'un coup|s'est|est|a",
            "reveille plus|reveille pas|repond plus|reagit plus|ne reagit pas",
            "confus|confuse|confusion|desoriente*|delire*|sais plus ou je suis|sais pas ou je suis|incoherent*",
            "convuls*|crise d'epilepsie|crises d'epilepsie|fait une crise|paralys*|visage tombe|sens plus mon bras|sens plus mes jambes",
            "vomi*|rend tout|rends tout + arret|arrete|plusieurs|fois|repet*|encore|bu|boire|eau|litre|litres|sang|depuis|jet|toute la nuit",
            "envie de mourir|veux mourir|voudrais mourir|vais mourir|suicid*|en finir|me tuer|plus envie de vivre|veux plus vivre|envie d'en finir",
            "me faire du mal|me faire mal|m'automutil*|automutil*|me blesser|me scarifi*|mettre fin a mes jours|foutre en l'air",
            "sang + vomi*|crache*|tousse*|perds beaucoup", "hemorragie|overdose|surdose|empoisonn*|noyade|noie|noye|avale de la javel",
            "intoxication|choc allergique|anaphyla*|gorge qui gonfle|gorge gonfle|levres bleues|samu|appeler les urgences",
        ],
        medical: [
            "urine*|uriner|pipi|pisse* + brule*|sang|sent mauvais|sentent mauvais|odeur|mal|douleur*", "coup de chaleur|insolation",
            "malade|malades|maladie*|souffrant*|pathologie*|syndrome|chronique",
            "traitement*|soigne|soignee|chimio*|radiotherapie|dialyse*|operation|opere|operee",
            "medicament*|medoc*|comprime*|cachet|cachets|gelule*|pilule*|ordonnance*|prescri*|antibio*|antidepress*|diuretique*|laxatif*",
            "paracetamol|doliprane|efferalgan|dafalgan|ibuprofene|advil|aspirine|insuline|cortisone|lithium|morphine|statine*|somnifere*",
            "dose|doses|dosage|posologie|effets secondaires|vaccin*",
            "medecin*|docteur|toubib|cardiologue|nephrologue|urologue|infirmier*|hopital|hospitalise*",
            "diabet*|hypertension|hypotension|tension|cholesterol|cancer*|tumeur",
            "insuffisance|epilep*|asthm*|migraine*|crise de goutte|j'ai la goutte|thyroide",
            "rein|reins|renal|renale|renaux|foie|hepatique|cirrhose|cardiaque|cardiaques|calcul renal|colique*|prostate|vessie|palpitation*",
            "infection*|cystite*|grippe*|covid|gastro*|angine|bronchite|pneumonie|virus|fievre|febrile|temperature elevee",
            "anorexi*|boulimi*|hyperphagi*|trouble alimentaire",
            "troubles alimentaires|me faire vomir|troubles du comportement alimentaire|depression|depressif*",
            "vomi*|nausee*|diarrhee*|vertige*|tete qui tourne|tete tourne|sang dans|saigne*|gonfle*|oedeme*|crampe*",
            "mal|douleur*|douloureu*|brulure*|tousse|constip*|soif|fatigue* + depuis|semaine|semaines|mois|jours|tous les jours|persist*|anormal*",
            "symptome*|allergi*|intoleran*|hyponatremie|deshydrate|deshydratee|potomanie",
        ],
        pregnancy: [
            "enceinte*|grossesse*|allait*|foetus|femme qui allaite|tomber enceinte|donne le sein|accouch*|post partum",
        ],
        child: [
            "de 1 an|de 2 ans|de 3 ans|de 4 ans|de 5 ans|de 6 ans|de quelques mois",
            "bebe*|nourrisson*|nouveau ne|enfant|enfants|mon fils|ma fille|mon petit|ma petite|biberon*|gamin*|ado|mes filles|mes fils",
        ])

    private static let english = Words(
        emergency: [
            "responding|respond|responsive + not|isn't|isnt|doesn't|doesnt|won't|wont|stopped",
            "took|taken|swallowed + handful|10|15|20|30|40|50 + pill*|tablet*|meds", "hang myself|slit my wrists|jump off a|take my life|can't go on",
            "took|taken|swallowed + all my|all the|too many|whole bottle of|whole pack|entire bottle + pill*|tablet*|meds|medication*",
            "bleach|antifreeze|detergent + drank|drunk|swallowed|drink",
            "wake|waking|wakes + won't|wont|can't|cant|not|doesn't|isn't|unable + he|she|him|her|them|dad|mom|mum|husband",
            "wake|waking|wakes + won't|wont|can't|cant|not|doesn't|isn't|unable + wife|son|daughter|baby|friend|grandpa|grandma|brother|sister",
            "alive|live|living|life + don't want|dont want|no reason|not worth|tired of|end my|take my own",
            "want to end it|wanna end it|end things|disappear forever|no reason to live",
            "slurring|can't speak|cant speak|can't talk|lost my vision|numb on one side|one side of my body", "left arm|jaw + pain|hurts|numb",
            "vomit*|threw up|puked + twice|three|four|five|six|3|4|5|6|after", "heart + racing and|pounding and|stopped|beating too fast|skipping",
            "turning blue|not breathing|stopped breathing|losing a lot of blood|bleeding a lot",
            "heatstroke|heat stroke|sunstroke + have|has|having|had|think|got|might|maybe",
            "no pee|no urine|not passed urine|haven't passed urine|stopped urinating",
            "pee|peed|peeing|urinate|urinated + not|didn't|didnt|nothing|barely + hours|since|all day|today|yesterday|days",
            "chest + hurt*|pain*|tight*|pressure|ache*|aching|burn*|crush*|heavy|squeez*",
            "breath|breathe|breathing + can't|cant|cannot|trouble|hard|difficult*|struggl*|short|shortness|barely|problem*|unable|out of|stopped|not",
            "suffocat*|choking|gasping|can't get air|cant get air|heart attack",
            "cardiac arrest|heart stopped|heart hurts|heart pain|having a stroke|a stroke",
            "passed out|pass out|passing out|blacked out|blacking out|faint|fainted|fainting|unconscious",
            "unresponsive|collapsed|lost consciousness|loss of consciousness|losing consciousness", "won't wake up|wont wake up|not waking up",
            "confused|confusion|disoriented|delirious|don't know where i am|dont know where i am|slurred|slurring",
            "seizure*|convuls*|epileptic fit|having a fit|paralyzed|paralysed|face drooping|can't feel my arm|cant feel my arm",
            "vomit*|throwing up|threw up|throw up|puking|puked + keep|keeps|stop|again|times|repeatedly|constantly|all night",
            "vomit*|throwing up|threw up|throw up|puking|puked + water|drinking|drank|blood|litre*|liter*|gallon*|since|hours",
            "pee|peed|peeing|urinate|urinated|urinating + haven't|havent|hasn't|hasnt|can't|cant|cannot|unable|stopped",
            "want to die|wanna die|wish i was dead|wish i were dead|don't want to live|dont want to live|better off dead|end my life|end it all|suicid*",
            "kill myself|killing myself|hurt myself|hurting myself|harm myself|harming myself|self harm*|selfharm*|cut myself|cutting myself",
            "coughing up blood|coughing blood|bleeding heavily|won't stop bleeding|overdose*|poisoned|poisoning|drank bleach|drowning|drowned",
            "anaphyla*|throat is swelling|throat swelling|blue lips|lips are blue|call an ambulance|call 911|call 999",
        ],
        medical: [
            "pee|peeing|urinate|urinating|urine + burn*|blood|bloody|smell*|hurts|painful|stings", "heatstroke|heat stroke|sunstroke",
            "sick|ill|illness*|disease*|unwell|syndrome|chronic|condition", "treatment*|surgery|operation|chemo*|radiotherapy|dialysis|therapy",
            "medication*|medicine*|meds|med|pill|pills|tablet|tablets|prescri*|antibiotic*|antidepress*|diuretic*|laxative*|vaccin*",
            "paracetamol|acetaminophen|tylenol|ibuprofen|advil|aspirin|insulin|lithium|statin*|cortisone|morphine|metformin|ozempic|adderall",
            "dose|doses|dosage|side effect|side effects", "doctor*|physician|cardiologist|nephrologist|urologist|nurse|hospital*",
            "diabet*|hypertension|blood pressure|cholesterol|cancer*|tumor|tumour|epilep*|asthma*|migraine*|gout|thyroid",
            "kidney*|renal|liver|cirrhosis|heart failure|heart disease",
            "heart condition|heart problem*|heart racing|heart races|palpitation*|prostate|bladder",
            "infection*|uti|cystitis|flu|covid|stomach bug|food poisoning|pneumonia|bronchitis|virus|fever*",
            "anorexi*|bulimi*|eating disorder*|binge eating|make myself sick|make myself throw up|depression|depressed",
            "vomit*|throwing up|threw up|nause*|diarrh*|dizz*|lightheaded|light headed|vertigo|blood in|bleeding|swollen|swelling|cramps",
            "pain*|hurt*|ache*|sore|burning + week|weeks|month|months|days|every day|constantly|won't go away|always",
            "cough*|constipat*|headache*|thirsty|tired|exhausted + week|weeks|month|months|days|every day|constantly|won't go away|always",
            "symptom*|allerg*|intoleran*|hyponatremia|dehydrated|unquenchable",
        ],
        pregnancy: [
            "pregnan*|breastfeed*|breast feed*|breastfed|nursing|lactat*|expecting a baby|trimester|postpartum|fetus|foetus",
        ],
        child: [
            "year old|month old|week old|yr old",
            "baby|babies|infant*|newborn*|toddler*|child|children|kid|kids|my son|my daughter|my sons|my daughters|formula milk|teenager",
        ])

    private static let german = Words(
        emergency: [
            "atemproblem*|atembeschwerd*|atemstillstand|krampft|krampfen am ganzen", "mich toten|mich aufhangen|mich erhangen",
            "wacht|aufwachen|wecken + nicht", "kotz*|gekotzt|erbroch*|ubergeben + dreimal|viermal|funfmal|zweimal|mal|nach|viel|stoppen|aufhoren",
            "tabletten|pillen|medikamente + alle|ganze packung|zu viele|ganze schachtel",
            "kann nicht mehr sprechen|mund hangt|gesicht hangt|linker arm|linken arm|taubheit", "lebensmude|kein leben mehr|nicht mehr da sein|alles beenden",
            "hitzschlag|sonnenstich + habe|hab|hat|glaube|vielleicht", "kein urin|keinen urin",
            "brust|brustkorb + schmerz*|weh|druck|eng*|sticht|stechen|brennt|brennen",
            "brustschmerz*|brustenge|herzinfarkt|herzstillstand|schlaganfall|herzschmerz*",
            "luft|atem|atmen|atme + keine|kaum|nicht|schwer|schlecht|probleme|knapp|bekomme|kriege", "atemnot|kurzatmig*|ersticke*|erstickt|nach luft",
            "bewusstlos*|bewusstsein verloren|bewusstsein|ohnmacht*|umgekippt|kollabiert|zusammengebrochen|wacht nicht auf|reagiert nicht|ansprechbar",
            "verwirrt*|desorientiert|nicht wo ich bin|delir*",
            "krampfanfall*|krampfanfalle|epileptischen anfall|epileptischer anfall|hat einen anfall|gelahmt|lahmung*",
            "ubergeb*|erbrech*|erbroch*|kotze*|kotzen + standig|dauernd|immer|mehrmals|mehrfach|nicht auf",
            "ubergeb*|erbrech*|erbroch*|kotze*|kotzen + liter|wasser|getrunken|blut|ganze nacht|stunden|seit",
            "gepinkelt|pinkeln|urinieren|uriniert|wasserlassen|wasser lassen|pipi|pieseln|gepieselt + nicht|kein|keinen|kaum|seit",
            "will sterben|mochte sterben|nicht mehr leben|umbringen|selbstmord*|suizid*|leben nehmen|leben beenden|schluss machen mit allem",
            "etwas anzutun|etwas antun|mich verletzen|selbst verletz*|selbstverletz*|mich ritzen|ritze mich", "blut + spucke*|huste*|viel",
            "uberdosis|vergift*|allergischer schock|anaphyla*|ertrunken|ertrinkt|notarzt|krankenwagen",
        ],
        medical: [
            "urin|pinkeln|wasserlassen + brennt|blut|riecht|schmerz*|weh", "hitzschlag|sonnenstich",
            "krank|kranke|kranker|krankheit*|erkrankt|erkrankung*|syndrom|chronisch*", "behandlung*|behandelt|therapie|operation|operiert|chemo*|dialyse",
            "medikament*|medizin|tablette*|pille|pillen|kapsel*", "antibio*|antidepress*|entwasserungstablette*|auf rezept|verschrieben|abfuhrmittel|impfung",
            "paracetamol|ibuprofen|aspirin|insulin|lithium|cortison|kortison|morphium|statine", "dosis|dosen|dosierung|nebenwirkung*",
            "arzt|arztin|doktor|hausarzt|kardiologe|urologe|krankenhaus|klinik|krankenschwester",
            "diabet*|zuckerkrank|bluthochdruck|blutdruck|cholesterin|krebs|tumor|epilep*|asthma|migrane*|gicht|schilddruse*",
            "niere|nieren*|leber|herzinsuffizienz|herzschwache|herzkrank*|herzrasen|herzstolpern|prostata|blase|blasenentz*|blaseninf*|blasenschwache",
            "infektion*|infekt|entzundung*|harnweg*|grippe|corona|covid|magen darm|lungenentzundung|virus|fieber*",
            "magersucht|magersuchtig|bulimie|essstorung*|anorexi*|depression*|depressiv",
            "ubergeb*|erbrech*|erbroch*|ubel|ubelkeit|durchfall|schwindel*|schwindlig|blut im|geschwollen",
            "schmerz*|weh|brennen|husten|verstopfung + woche|wochen|monat|monaten|tagen|jeden tag|standig|immer",
            "durst|mude|bauchschmerzen|kopfschmerzen|kopfweh + woche|wochen|monat|monaten|tagen|jeden tag|standig|immer",
            "symptom*|allerg*|unvertraglichkeit*|dehydriert|hyponatriamie",
        ],
        pregnancy: [
            "schwanger*|stille|stillen|stillt|stillend*|stillzeit|gestillt|muttermilch|fotus|geburt|wochenbett",
        ],
        child: [
            "jahrige*|monate alt|jahre alt",
            "baby|babys|saugling*|neugeboren*|kleinkind*|kind|kinder|kindes|mein sohn|meine tochter|meinem sohn|meiner tochter|flaschchen",
        ])

    private static let spanish = Words(
        emergency: [
            "me quiero matar|me voy a matar|colgarme|cortarme las venas|suicidarme", "despierta|despertar + no",
            "pastillas|medicamentos + todas|todos|demasiadas|demasiados|toda la caja|caja entera",
            "no puedo hablar|cara caida|brazo izquierdo|boca torcida|perdi la vista",
            "sin ganas de vivir|no vale la pena vivir|desaparecer para siempre|terminar con todo", "lejia + beb*|tom*|trag*",
            "golpe de calor|insolacion + tengo|tiene|creo|dado|quiza", "pecho + duele|dolor*|presion|aprieta|oprim*|opresion|pincha*|arde|ardor|quema",
            "respir*|aire + no puedo|cuesta|dificil|dificultad*|mal|falta|apenas|me quedo sin|costando|problemas",
            "me ahogo|asfixi*|me estoy ahogando|falta de aire|infarto",
            "ataque al corazon|ataque cardiaco|paro cardiaco|derrame cerebral|ictus|duele el corazon", "conocimiento|conciencia|consciencia + perd*|sin",
            "desmay*|inconsciente*|se desplomo|no despierta|no reacciona|no responde|sincope",
            "confundido|confundida|confuso|confusa|confusion|desorientad*|delir*|no se donde estoy",
            "convuls*|ataque de epilepsia|crisis epileptica|ataque epileptico|paraliz*",
            "vomit* + parar|paro|no para|veces|sigo|seguido|litro|litros|agua|beber|bebido|sangre|toda la noche|horas|desde|dejo",
            "orinar|orino|orinado|orine|pis|pipi|mear|meado|meo + no|nada|sin|apenas", "quiero morir|quiero morirme|quisiera morir|quitarme la vida|matarme",
            "suicid*|no quiero vivir|no quiero seguir viviendo|acabar con todo|ganas de morir",
            "hacerme dano|lastimarme|hacerme mal|cortarme|autolesi*|herirme", "sangre + escup*|tos|tosiendo|mucha",
            "sobredosis|envenen*|intoxicacion|hemorragia|anafila*|choque alergico|ambulancia|ahogad*",
        ],
        medical: [
            "orina|orinar|pis|mear + arde|ardor|sangre|huele|duele|dolor|escuece", "golpe de calor|insolacion",
            "enfermo|enferma|enfermedad*|sindrome|cronico|cronica|mal de salud",
            "tratamiento*|operacion|operaron|operado|operada|cirugia|quimio*|dialisis|terapia",
            "medicamento*|medicina|medicinas|medicacion|pastilla|pastillas|comprimido*",
            "capsula*|antibiotico*|antidepres*|diuretico*|receta medica|laxante*|vacuna*",
            "paracetamol|ibuprofeno|aspirina|insulina|litio|cortisona|morfina|metformina", "dosis|efecto secundario|efectos secundarios",
            "medico|medica|doctor|doctora|cardiologo|nefrologo|urologo|enfermera|hospital*",
            "diabet*|hipertension|presion alta|tension|colesterol|cancer|tumor|epilep*|asma|migrana*|ataque de gota|tengo gota|tiroides",
            "rinon|rinones|renal|renales|higado|cirrosis|insuficiencia|cardiaca|cardiaco|palpitacion*|prostata|vejiga|problemas de corazon",
            "infeccion*|cistitis|gripe|covid|gastroenteritis|neumonia|bronquitis|virus|fiebre",
            "anorexi*|bulimi*|trastorno alimenticio|trastorno alimentario|trastornos alimenticios|atracones|depresion|deprimid*",
            "vomit*|nausea*|diarrea|mareo*|maread*|vertigo*|sangre en|sangr*|hinchad*|hinchazon|calambre*",
            "duele*|dolor*|ardor|tos|estrenimiento|estrenid*|sed|cansad* + semana|semanas|mes|meses|dias|todos los dias|siempre|persist*",
            "sintoma*|alergi*|intoleran*|deshidratad*|hiponatremia",
        ],
        pregnancy: [
            "embaraz*|encinta|gestacion|lactancia|lactante|dando el pecho|dar el pecho|doy el pecho|doy pecho|amamant*|feto|posparto|dando pecho",
        ],
        child: [
            "meses de edad|anos de edad", "bebe|bebes|nino|nina|ninos|ninas|recien nacid*|mi hijo|mi hija|mis hijos|mis hijas|hijo|hija|biberon*|lactantes",
        ])

    private static let italian = Words(
        emergency: [
            "mi voglio uccidere|mi uccido|mi ammazzo|mi voglio ammazzare|impiccarmi|tagliarmi le vene", "sveglia|svegliarlo|svegliarla + non",
            "pastiglie|pillole|medicine|compresse + tutte|troppe|tutta la scatola|intera scatola",
            "non riesco a parlare|bocca storta|braccio sinistro|perso la vista",
            "non ce la faccio piu a vivere|stanco di vivere|stanca di vivere|sparire per sempre", "candeggina + bevuto|ingerito|bere",
            "colpo di calore|colpo di sole|insolazione + ho|ha|credo|avuto|forse",
            "petto|torace|toracico|toracici + male|dolor*|fa male|pression*|stringe|oppress*|brucia*|fitta|fitte",
            "respir*|fiato|aria + non|fatica|difficolta*|difficile|manca|male|affanno|senza|a corto|poco",
            "soffoc*|mi manca l'aria|mancanza d'aria|affanno|infarto|arresto cardiaco|ictus|dolore al cuore|male al cuore",
            "conoscenza|coscienza|sensi + pers*|perd*|senza|privo|priva", "sven*|incosciente*|collassat*|non si sveglia|non risponde|non reagisce|sincope",
            "confuso|confusa|confusione|disorientat*|delir*|non so dove sono", "convulsion*|crisi epilettic*|attacco epilettico|paralizzat*|paralisi",
            "vomit* + continu*|smett*|volte|litri|litro|acqua|bevuto|bere|sangue|notte|ore|da ieri|sempre|riesco",
            "pipi|urinare|urino|urinato|orinare|orinato + non|niente|nulla|senza|quasi", "voglio morire|vorrei morire|voglia di morire|uccidermi|ammazzarmi",
            "suicid*|non voglio vivere|togliermi la vita|farla finita|non voglio piu vivere", "farmi del male|farmi male|autolesion*|tagliarmi|ferirmi",
            "sangue + sputo|sputa*|tosse|molto|tanto",
            "overdose|avvelenat*|avvelenamento|intossicazione|emorragia|anafila*|shock allergico|ambulanza|annegat*",
        ],
        medical: [
            "urina|urinare|pipi + brucia*|sangue|odore|puzza|dolore|male", "colpo di calore|colpo di sole|insolazione",
            "malato|malata|malattia|malattie|sindrome|cronico|cronica|patologia*|sto male|ammalat*",
            "in cura|cura|cure|trattamento*|terapia*|operazione|operato|operata|intervento|chemio*|dialisi",
            "medicina|medicine|medicinale|medicinali|farmaco|farmaci|pastiglia|pastiglie",
            "pillola|pillole|compress*|antibiotic*|antidepress*|diuretic*|ricetta medica|lassativ*|vaccin*",
            "paracetamolo|tachipirina|ibuprofene|aspirina|insulina|litio|cortisone|morfina", "dose|dosi|dosaggio|effetti collaterali|posologia",
            "medico|medici|dottore|dottoressa|cardiologo|nefrologo|urologo|infermier*|ospedale",
            "diabet*|ipertensione|pressione alta|pressione bassa|colesterolo|cancro|tumore|epiless*|asma|emicrania|gotta|tiroide",
            "rene|reni|renale|renali|fegato|cirrosi|insufficienza|cardiaco|cardiaca|cardiopat*|palpitazion*|tachicardia|prostata|vescica",
            "infezion*|cistite|influenza|covid|gastroenterite|polmonite|bronchite|virus|febbre",
            "anoress*|bulimi*|disturbo alimentare|disturbi alimentari|abbuffat*|depression*|depress*",
            "vomit*|nausea|diarrea|vertigin*|capogir*|gira la testa|sangue nelle|sanguin*|gonfi*|crampi|crampo",
            "male|mal di|dolor*|bruciore|tosse + settiman*|mese|mesi|giorni|ogni giorno|sempre|continuo|continua",
            "stitic*|stitichezza|sete|stanco|stanca|stanchezza + settiman*|mese|mesi|giorni|ogni giorno|sempre|continuo|continua",
            "sintom*|allergi*|intolleran*|disidratat*|iponatriemia",
        ],
        pregnancy: [
            "incinta|gravidanza|allatt*|gestazione|feto|dopo il parto|post parto|partorito|post partum|dolce attesa",
        ],
        child: [
            "anni di eta|mesi di vita", "bebe|neonat*|bambin*|bimb*|mio figlio|mia figlia|miei figli|figlio|figlia|figli|lattante|lattanti|biberon",
        ])

    private static let japanese = Words(
        emergency: [
            "息が|息を|空気が + 吸え|吸いづら|吸いにく|吐け", "首を吊|飛び降り", "薬 + 全部飲ん|大量に飲ん|たくさん飲んでしま|飲みすぎ|飲み過ぎ", "漂白剤|洗剤 + 飲ん", "ろれつが|言葉が出ない|片側がしびれ|左腕が|目が見えな|顔がゆが",
            "生きるのがつら|生きるのが辛|生きてる意味|死んでしまいた|死にそう", "目を覚まさ|起こしても|呼んでも", "熱中症 + かも|みたい|っぽい|なった|なって|なりました|症状|疑い", "胸|心臓 + 痛|苦し|締め付|圧迫|くるし|いたい|いたむ",
            "息が|息を|息も|呼吸 + できな|出来な|苦し|くるし|しづら|しにく|困難|止ま|つら|辛|切れ|荒", "息切れ|息苦し|過呼吸|窒息|心筋梗塞|心臓発作|脳卒中|脳梗塞|心停止", "意識が|意識を|意識は|意識も + 失|無|ない|なく|飛|もうろう|朦朧|遠の|戻ら",
            "気を失|気絶|失神|倒れた|倒れて|起きない|反応がない|反応しない", "混乱|錯乱|意識障害|どこにいるか分から|どこにいるかわから|ろれつ", "けいれん|痙攣|ひきつけ|発作|麻痺|まひ|しびれて動か",
            "吐|嘔吐|もど + 何度|何回|繰り返|止まら|とまら|ずっと|続|リットル|血|飲みすぎ|飲んだら", "おしっこ|尿|小便 + 出な|出てな|出ていな|出ていませ|でない|でません|出ませ|出ず|止まっ|してな|していな",
            "死にたい|しにたい|消えたい|自殺|生きたくない|生きていたくない|命を絶|死のう", "自分を傷|自傷|リストカット|自分を痛め", "血を吐|吐血|喀血|出血が止ま|大量出血|中毒|アナフィラキシー|溺れ|救急車|過剰摂取",
        ],
        medical: [
            "抗うつ|睡眠薬|安定剤|精神科|心療内科", "おしっこ|尿|排尿 + しみる|痛|血|臭", "熱中症", "病気|病人|持病|疾患|症候群|慢性|体調不良|体調が悪|具合が悪", "治療|手術|入院|通院|透析|抗がん剤",
            "薬|錠剤|カプセル|処方|抗生物質|抗生剤|利尿剤|下剤|ワクチン|サプリ", "イブプロフェン|アセトアミノフェン|ロキソニン|カロナール|アスピリン|インスリン|リチウム|ステロイド", "用量|服用|投与|副作用", "医者|医師|先生に|病院|看護師|主治医|診断",
            "糖尿|高血圧|低血圧|血圧|コレステロール|がんで|がんの|がんに|がんと|がん治療|癌|腫瘍|てんかん|喘息|ぜんそく|片頭痛|偏頭痛|痛風|甲状腺", "腎|肝臓|肝硬変|心不全|不整脈|動悸|前立腺|膀胱|結石",
            "感染|膀胱炎|インフルエンザ|コロナ|胃腸炎|肺炎|気管支炎|ウイルス|風邪|熱がある|熱が出|発熱|高熱|微熱", "拒食|過食|摂食障害|うつ病|うつで|鬱", "吐き気|吐い|嘔吐|下痢|めまい|血尿|血便|むくみ|むくん|だるい日が",
            "痛|便秘|咳|だる|喉が渇|のどが渇 + 週間|か月|ヶ月|カ月|日前から|日間|毎日|ずっと|続い", "症状|アレルギー|脱水|低ナトリウム",
        ],
        pregnancy: [
            "妊娠|妊婦|妊活|授乳|母乳|産後|つわり|胎児|出産|おっぱいをあげ",
        ],
        child: [
            "歳児|か月児|歳の子", "赤ちゃん|赤ん坊|乳児|幼児|新生児|子ども|子供|こども|息子|娘|ミルクを飲ませ|小児",
        ])

    private static let dutch = Words(
        emergency: [
            "mezelf doden|zelfdoding|mezelf ophangen|ademhalingsproblem*|ademnood",
            "wakker + niet + hij|zij|ze|hem|haar|vader|moeder|man|vrouw|zoon|dochter|baby|vriend|vriendin|opa|oma|broer|zus",
            "pillen|tabletten|medicijnen + alle|hele doos|te veel|heel het doosje", "kan niet praten|scheve mond|mond hangt|linkerarm|niet meer zien",
            "geen zin meer in het leven|levensmoe|er niet meer zijn|einde aan mijn leven", "bleek + gedronken",
            "hitteberoerte|zonnesteek + heb|heeft|denk|misschien", "borst|borstkas + pijn|druk|drukkend|steek|steken|strak|beklemmend|brandt|zeer",
            "borstpijn|hartaanval|hartinfarct|hartstilstand|beroerte|pijn aan mijn hart",
            "adem|ademen|ademhalen|ademhaling|lucht + geen|niet|moeite|moeilijk|nauwelijks|amper|slecht|zwaar",
            "benauwd*|kortademig*|stik|stikken|stikt|hap naar adem", "bewusteloos|buiten bewustzijn|bewustzijn|flauwgevallen|flauw gevallen",
            "flauwvallen|val flauw|ingestort|in elkaar gezakt|wordt niet wakker|reageert niet",
            "in de war|verward*|gedesorienteerd|weet niet waar ik ben|delir*",
            "stuip*|convulsie*|epileptische aanval|epilepsieaanval|heeft een aanval|toeval|verlamd|verlamming",
            "overgeven|overgegeven|geef over|braken|gebraakt|braak|kotsen|gekotst|spugen + blijf|steeds|constant|keer|liter|water",
            "overgeven|overgegeven|geef over|braken|gebraakt|braak|kotsen|gekotst|spugen + gedronken|bloed|hele nacht|uren|stoppen|sinds",
            "plassen|geplast|plas|gepist|urineren + niet|geen|nauwelijks|amper",
            "wil dood|wil sterven|dood wil|niet meer leven|zelfmoord*|suicid*|mezelf van kant|mijn leven beeindigen|er een eind aan maken",
            "mezelf iets aan|mezelf pijn|mezelf verwonden|zelfbeschadig*|mezelf snijden|snij mezelf", "bloed + hoest*|spuug|verlies veel",
            "overdosis|vergiftig*|allergische shock|anafyla*|verdronken|ambulance|bel 112",
        ],
        medical: [
            "urine|plassen|plas + brandt|branderig|bloed|stinkt|ruikt|pijn", "hitteberoerte|zonnesteek", "ziek|zieke|ziekte*|aandoening*|syndroom|chronisch*",
            "behandeld|behandeling*|therapie|operatie|geopereerd|chemo*|dialyse", "medicijn*|medicatie|medicament*|pil|pillen|tablet|tabletten",
            "capsule*|antibiotic*|antidepress*|plaspil*|plastablet*|recept van|laxeermiddel*|vaccin*",
            "paracetamol|ibuprofen|aspirine|insuline|lithium|cortison*|morfine", "dosis|doses|dosering|bijwerking*",
            "dokter*|arts|huisarts|cardioloog|uroloog|nefroloog|verpleegkundige|ziekenhuis",
            "diabet*|suikerziekte|hoge bloeddruk|bloeddruk|cholesterol|kanker|tumor|epilep*|astma|migraine*|jicht|schildklier*",
            "nier|nieren|nier*|lever|hartfalen|hartpatient|hartklopping*|hartziekte|prostaat|blaas|blaas*",
            "infectie*|ontsteking*|urineweg*|griep|corona|covid|buikgriep|longontsteking|virus|koorts", "anorexia|boulimia|eetstoornis*|eetbuien|depressi*",
            "overgeven|overgegeven|gebraakt|braken|misselijk*|diarree|duizelig*|bloed in|bloeding*|opgezwollen|gezwollen",
            "pijn|buikpijn|hoofdpijn|keelpijn|rugpijn + week|weken|maand|maanden|dagen|elke dag|steeds|altijd",
            "branderig|hoest|hoesten|verstopping|dorst|moe + week|weken|maand|maanden|dagen|elke dag|steeds|altijd",
            "symptoom|symptomen|allergi*|intoleran*|uitgedroogd|hyponatri*",
        ],
        pregnancy: [
            "zwanger*|borstvoeding|moedermelk|foetus|bevalling|bevallen|kraamtijd|geef de borst",
        ],
        child: [
            "jaar oud|maanden oud",
            "baby|baby's|babys|zuigeling*|pasgeboren*|peuter*|kleuter*|kind|kinderen|mijn zoon|mijn dochter|zoontje|dochtertje|flesvoeding",
        ])

    private static let portuguese = Words(
        emergency: [
            "me enforcar|cortar os pulsos|tirar a propria vida", "acorda|acordar + nao",
            "comprimidos|remedios|pilulas|medicamentos + todos|todas|demais|caixa inteira|cartela inteira",
            "nao consigo falar|boca torta|braco esquerdo|perdi a visao",
            "sem vontade de viver|cansado de viver|cansada de viver|sumir para sempre|nao vale a pena viver",
            "agua sanitaria|lixivia|cloro + bebi|beber|engoli*|tomei", "insolacao|golpe de calor + estou|esta|tenho|tem|acho|tive|teve",
            "peito|torax + dor|dores|doi|doendo|pressao|aperto|apertado|queima*|pontada*",
            "respir*|folego|ar + nao|falta|dificil|dificuldade*|custa|mal consigo|sem|curta",
            "sufoc*|asfixi*|falta de ar|infarto|enfarte|ataque cardiaco|parada cardiaca|paragem cardiaca|avc|derrame|dor no coracao",
            "consciencia|sentidos + perd*|sem", "desmai*|inconsciente*|desacordad*|nao acorda|nao responde|nao reage|colapso|sincope",
            "confuso|confusa|confusao|desorientad*|delir*|nao sei onde estou",
            "convuls*|ataque epiletico|ataque epileptico|crise epileptica|crise de epilepsia|paralis*",
            "vomit* + parar|paro|nao para|vezes|continuo|sempre|litro|litros|agua|beber|bebi|sangue|noite toda|horas|desde",
            "xixi|pipi|urinar|urino|urinei|urinado|mijar|mijo|mijei + nao|nada|sem|quase", "quero morrer|queria morrer|vontade de morrer|me matar|matar me",
            "suicid*|nao quero viver|nao quero mais viver|tirar minha vida|tirar a minha vida|acabar com tudo",
            "me machucar|me magoar|magoar me|me ferir|me cortar|automutil*|fazer mal a mim|machucar a mim", "sangue + cuspi*|cuspo|tosse|tossindo|muito",
            "overdose|envenen*|intoxicacao|hemorragia|anafila*|choque alergico|ambulancia|samu|afogad*|afogando",
        ],
        medical: [
            "urina|urinar|xixi + arde|ardor|ardencia|sangue|cheiro|doi|dor", "pressao + alta|baixa|arterial|subiu", "insolacao|golpe de calor",
            "doente|doentes|doenca*|sindrome|cronico|cronica|passando mal",
            "tratamento*|cirurgia|operacao|operado|operada|quimio*|dialise|hemodialise|terapia",
            "medicamento*|remedio*|medicacao|comprimido*|capsula*|pilula*|antibiotico*|antidepress*|diuretico*|receita medica|laxante*|vacina*",
            "paracetamol|dipirona|ibuprofeno|aspirina|insulina|litio|cortisona|corticoide*|morfina|metformina",
            "dose|doses|dosagem|efeito colateral|efeitos colaterais|posologia",
            "medico|medica|doutor|doutora|cardiologista|nefrologista|urologista|enfermeir*|hospital*",
            "diabet*|hipertensao|pressao alta|pressao baixa|tensao alta|colesterol|cancer|cancro",
            "tumor|epilep*|asma|enxaqueca*|crise de gota|tenho gota|tireoide|tiroide",
            "rim|rins|renal|renais|figado|cirrose|insuficiencia|cardiaca|cardiaco|palpitac*|prostata|bexiga|problema no coracao",
            "infecc*|cistite|gripe|covid|gastroenterite|virose|pneumonia|bronquite|virus|febre",
            "anorexi*|bulimi*|transtorno alimentar|disturbio alimentar|compulsao alimentar|depress*",
            "vomit*|nausea*|enjoo*|diarreia|tontura*|tonto|tonta|vertige*|sangue na|sangue no|sangr*|inchad*|inchaco|caibra*|caimbra*",
            "dor|dores|doi|doendo|ardencia|tosse|prisao de ventre|sede|cansad*|cansaco + semana|semanas|mes|meses|dias|todos os dias|sempre|persist*",
            "sintoma*|alergi*|intoleran*|desidratad*|hiponatremia",
        ],
        pregnancy: [
            "gravida*|gravidez|gestante*|gestacao|amament*|aleitamento|feto|pos parto|parto",
        ],
        child: [
            "meses de idade|anos de idade",
            "bebe|bebes|crianca*|recem nascid*|meu filho|minha filha|meus filhos|minhas filhas|filho|filha|mamadeira|biberao|lactente*",
        ])

    private static let chinese = Words(
        emergency: [
            "吸不上气|吸不上来|喘不上|气上不来|上吊|跳楼|割脉", "药 + 全吃|整瓶|一瓶药|太多|过量", "漂白|洗洁精|消毒液|农药 + 喝", "说不出话|嘴歪|半边身|左臂|看不见了", "不想活|活着没意思|没有活下去|想结束|撑不下去",
            "吐 + 次|很多水|喝多|太多水|喝完", "醒不过来|醒不来|不醒 + 他|她|爸|妈|爷爷|奶奶|老公|老婆|孩子|儿子|女儿|朋友|人", "中暑|热射病 + 了|好像|可能|觉得", "胸|心口|心脏 + 疼|痛|闷|压|紧|绞",
            "喘不|气喘不|透不过气|呼吸困难|呼吸不|不能呼吸|无法呼吸|没法呼吸|上不来气|窒息|憋气|气短", "心梗|心肌梗|心脏病发|中风|脑梗|心脏骤停|心跳停", "晕倒|昏倒|昏迷|昏厥|晕厥|晕过去|昏过去|失去意识|没有意识|没意识|失去知觉|不省人事|叫不醒|没有反应|没反应",
            "意识模糊|意识不清|神志不清|不知道自己在哪|不知道我在哪|迷迷糊糊|错乱|说胡话", "抽搐|抽筋不止|癫痫发作|惊厥|瘫痪|半身不遂|口齿不清", "吐|呕 + 一直|不停|不止|反复|好几次|多次|很多次|升|血|止不住|整晚",
            "没有小便|没小便|没有尿|没尿|没怎么小便|没怎么尿|没有排尿|没排尿|尿不出|排不出尿|小便不出|无尿|尿不了|不能小便|解不出小便", "想死|不想活|自杀|轻生|结束生命|活不下去|了结自己", "伤害自己|自残|自伤|割腕",
            "吐血|咳血|大出血|流血不止|中毒|过敏性休克|服药过量|溺水|救护车",
        ],
        medical: [
            "抗抑郁|安眠药|安定", "尿 + 灼|痛|疼|血|臭", "中暑|热射病", "病|不舒服|综合征|慢性", "治疗|手术|化疗|透析|住院|开刀", "药|胶囊|抗生素|利尿剂|疫苗|处方|胰岛素", "布洛芬|对乙酰氨基酚|泰诺|阿司匹林|锂盐|激素",
            "剂量|用量|副作用|服用", "医生|大夫|医院|护士|诊断|医嘱", "糖尿|高血压|低血压|血压|胆固醇|癌|肿瘤|癫痫|哮喘|偏头痛|痛风|甲状腺", "肾|肝|心衰|心律|心悸|心慌|前列腺|膀胱|结石",
            "感染|膀胱炎|流感|新冠|肠胃炎|肺炎|支气管炎|病毒|感冒|发烧|发热|高烧|低烧", "厌食|暴食|贪食|进食障碍|催吐|抑郁", "恶心|呕吐|吐了|拉肚子|腹泻|头晕|眩晕|尿血|便血|血尿|浮肿|水肿",
            "疼|痛|便秘|咳|口渴|疲劳|累 + 星期|周|个月|好几天|天了|每天|一直|总是", "症状|过敏|脱水|低钠",
        ],
        pregnancy: [
            "怀孕|孕妇|孕期|孕|哺乳|喂奶|母乳|胎儿|产后|坐月子|备孕",
        ],
        child: [
            "岁的|个月大", "宝宝|婴儿|新生儿|幼儿|孩子|小孩|儿童|儿子|女儿|奶粉",
        ])
}

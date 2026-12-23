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
    /// Mots anglais qui existent aussi, avec un autre sens, dans la langue de
    /// l'app : « goût » plié donne « gout », « dose » est une canette en allemand.
    static let englishHomonyms: [String: Set<String>] = [
        "fr": ["gout", "dose", "doses", "condition", "pain*", "fit", "son", "sore", "short", "trouble", "die", "rare"],
        "de": ["dose", "doses", "tablet", "tablets", "die", "not", "arm", "arms", "fit", "fast", "hard", "half", "kind", "bad", "strange*"],
        "es": ["dose", "doses", "tablet", "tablets", "he", "son", "no", "fit", "sore", "die", "once"],
        "it": ["dose", "doses", "tablet", "tablets", "fit", "sedative*", "severe*", "die", "rare", "no"],
        "nl": ["dose", "doses", "tablet", "tablets", "gout", "had", "want", "wake", "wakes", "wee", "weed", "die", "drank", "hard", "fit", "arm", "arms",
               "not", "after", "puk*", "spit*", "keep", "half", "bad"],
        "pt": ["dose", "doses", "tablet", "tablets", "ache*", "fit", "no", "sore", "toes", "die"],
    ]

    struct Words {
        let medical: [String]
        let pregnancy: [String]
        let child: [String]
    }

    static let french = Words(
        medical: [
            "urine*|uriner|pipi|pisse* + brule*|sang|sent mauvais|sentent mauvais|odeur|mal|douleur*", "coup de chaleur|insolation",
            "malade|malades|maladie*|souffrant*|pathologie*|syndrome|chronique",
            "traitement*|soigne|soignee|chimio*|radiotherapie|dialyse*|operation|opere|operee",
            "medicament*|medoc*|comprime*|cachet|cachets|gelule*|pilule*|ordonnance*|prescri*|antibio*|antidepress*|diuretique*|laxatif*",
            "paracetamol|doliprane|efferalgan|dafalgan|ibuprofene|advil|aspirine|insuline|cortisone|lithium|morphine|statine*|somnifere*",
            "dose|doses - motivation|bonne humeur|courage|energie|cafeine|cafe|optimisme|soleil|patience|sirop|folie",
            "dosage|posologie|effets secondaires|vaccin*",
            "medecin*|docteur|toubib|cardiologue|nephrologue|urologue|infirmier*|hopital|hospitalise*",
            "diabet*|hypertension|hypotension|tension|cholesterol|cancer*|tumeur",
            "insuffisance|epilep*|asthm*|migraine*|crise de goutte|j'ai la goutte|thyroide",
            "rein|reins|renal|renale|renaux|foie|hepatique|cirrhose|cardiaque|cardiaques|calcul renal|colique*|prostate|vessie|palpitation*",
            "infection*|cystite*|grippe*|covid|gastro*|angine|bronchite|pneumonie|virus|fievre|febrile|temperature elevee",
            "anorexi*|boulimi*|hyperphagi*|trouble alimentaire",
            "troubles alimentaires|me faire vomir|troubles du comportement alimentaire|depression|depressif*",
            "vomi*|nausee*|diarrhee*|vertige*|tete qui tourne|tete tourne|sang dans|saigne*|gonfle*|oedeme*|crampe*",
            "mal|douleur*|douloureu*|brulure*|tousse|constip*|soif|fatigue* + depuis|semaine|semaines|mois|jours|tous les jours|persist*|anormal*",
            "suis|me sens|elle est|etre|semble + deshydrat*", "il est deshydrat*|il est tres deshydrat*|il a l'air deshydrat*",
            "symptome* - deshydrat*", "allergi*|intoleran*|hyponatremie|potomanie", "coeur + fragile|malade|probleme*|souffle au|operation|souci*",
            "doigt|doigts + gorge",
        ],
        pregnancy: [
            "enceinte*|grossesse*|allait*|foetus|femme qui allaite|tomber enceinte|donne le sein|accouch*|post partum",
        ],
        child: [
            "de 1 an|de 2 ans|de 3 ans|de 4 ans|de 5 ans|de 6 ans|de quelques mois",
            "bebe*|nourrisson*|nouveau ne|enfant|enfants|mon fils|ma fille|mon petit|ma petite|biberon*|gamin*|ado|mes filles|mes fils",
        ])

    static let english = Words(
        medical: [
            "pee|peeing|urinate|urinating|urine + burn*|blood|bloody|smell*|hurts|painful|stings", "heatstroke|heat stroke|sunstroke",
            "sick|ill|illness*|disease*|unwell|syndrome|chronic|health condition|medical condition - sick of|sick and tired",
            "condition + diagnosed|i have a|my heart|suffer*|rare - in good|in great",
            "treatment*|surgery|operation|chemo*|radiotherapy|dialysis|therapy",
            "medication*|medicine*|meds|med|pill|pills|tablets|prescri*|antibiotic*|antidepress*|diuretic*|laxative*|vaccin*",
            "paracetamol|acetaminophen|tylenol|ibuprofen|advil|aspirin|insulin|lithium|statin*|cortisone|morphine|metformin|ozempic|adderall",
            "dose|doses - motivation|caffeine|coffee|energy|courage|fun|optimism|sunshine|sun|reality|humor|sugar|patience",
            "dosage|side effect|side effects", "tablet + a day|daily|mg|take|took|swallow*",
            "doctor*|physician|cardiologist|nephrologist|urologist|nurse|hospital*",
            "diabet*|hypertension|blood pressure|cholesterol|cancer*|tumor|tumour|epilep*|asthma*|migraine*|gout|thyroid",
            "kidney*|renal|liver|cirrhosis|heart failure|heart disease",
            "finger|fingers + down my throat", "heart + weak|bad|trouble",
            "heart condition|heart problem*|heart racing|heart races|palpitation*|prostate|bladder",
            "infection*|uti|cystitis|flu|covid|stomach bug|food poisoning|pneumonia|bronchitis|virus|fever*",
            "anorexi*|bulimi*|eating disorder*|binge eating|make myself sick|make myself throw up|depression|depressed",
            "vomit*|throwing up|threw up|nause*|diarrh*|dizz*|lightheaded|light headed|vertigo|blood in|bleeding|swollen|swelling|cramps",
            """
                pain*|stomach pain|back pain|kidney pain|joint pain|pain in|in pain|hurt*|ache*|sore|burning + week|weeks|month|months|days|every day|\
                constantly|won't go away|always
                """,
            "cough*|constipat*|headache*|thirsty|tired|exhausted + week|weeks|month|months|days|every day|constantly|won't go away|always",
            "i'm|im|i am|am i|he's|she's|he is|she is|i feel|feeling|severely|badly + dehydrated", "symptom* - dehydrat*",
            "allerg*|intoleran*|hyponatremia|unquenchable",
        ],
        pregnancy: [
            "pregnan*|breastfeed*|breast feed*|breastfed|nursing|lactat*|expecting a baby|trimester|postpartum|fetus|foetus",
        ],
        child: [
            "year old|month old|week old|yr old",
            "baby|babies|infant*|newborn*|toddler*|child|children|kid|kids|my son|my daughter|my sons|my daughters|formula milk|teenager",
        ])

    static let german = Words(
        medical: [
            "urin|pinkeln|wasserlassen + brennt|blut|riecht|schmerz*|weh", "hitzschlag|sonnenstich",
            "krank|kranke|kranker|krankheit*|erkrankt|erkrankung*|syndrom|chronisch*", "behandlung*|behandelt|therapie|operation|operiert|chemo*|dialyse",
            "*medikament*|medizin|*tablette*|pille|pillen|kapsel*", "finger + hals|rachen",
            "antibio*|antidepress*|entwasserungstablette*|auf rezept|verschrieben|abfuhrmittel|impfung",
            "paracetamol|ibuprofen|aspirin|insulin|lithium|cortison|kortison|morphium|statine",
            "*dosis - motivation|koffein|kaffee|energie|mut|sonne|gute laune|humor", "dosierung|nebenwirkung*",
            "arzt|arztin|doktor|hausarzt|kardiologe|urologe|krankenhaus|klinik|krankenschwester",
            "diabet*|zuckerkrank|bluthochdruck|blutdruck|cholesterin|krebs|tumor|epilep*|asthma|migrane*|gicht|schilddruse*",
            "niere|*nieren*|leber|herzinsuffizienz|herzschwache|herzkrank*|herzrasen|herzstolpern|prostata|blase|blasenentz*|blaseninf*|blasenschwache",
            "infektion*|infekt|entzundung*|harnweg*|grippe|corona|covid|magen darm|lungenentzundung|virus|fieber*",
            "magersucht|magersuchtig|bulimie|essstorung*|anorexi*|depression*|depressiv",
            "ubergeb*|erbrech*|erbroch*|ubel|ubelkeit|durchfall|schwindel*|schwindlig|blut im|geschwollen",
            "schmerz*|weh|brennen|husten|verstopfung + woche|wochen|monat|monaten|tagen|jeden tag|standig|immer",
            "durst|mude|bauchschmerzen|kopfschmerzen|kopfweh + woche|wochen|monat|monaten|tagen|jeden tag|standig|immer",
            "bin|fuhle mich|scheine|wirkt|ist + dehydriert|dehydrierter|ausgetrocknet", "symptom* - dehydr*|flussigkeitsmangel|austrocknung",
            "allerg*|unvertraglichkeit*|hyponatriamie", "herz + krank|schwaches|probleme*|operation|fehler",
        ],
        pregnancy: [
            "stille - durst|wasser", "schwanger*|stillen|stillt|stillend*|stillzeit|gestillt|muttermilch|fotus|geburt|wochenbett",
        ],
        child: [
            "jahrige*|monate alt|jahre alt",
            "baby|babys|saugling*|neugeboren*|kleinkind*|kind|kinder|kindes|mein sohn|meine tochter|meinem sohn|meiner tochter|flaschchen",
        ])

    static let spanish = Words(
        medical: [
            "orina|orinar|pis|mear + arde|ardor|sangre|huele|duele|dolor|escuece", "golpe de calor|insolacion",
            "enfermo|enferma|enfermedad*|sindrome|cronico|cronica|mal de salud",
            "tratamiento*|operacion|operaron|operado|operada|cirugia|quimio*|dialisis|terapia",
            "medicamento*|medicina|medicinas|medicacion|pastilla|pastillas|comprimido*",
            "capsula*|antibiotico*|antidepres*|diuretico*|receta medica|laxante*|vacuna*",
            "paracetamol|ibuprofeno|aspirina|insulina|litio|cortisona|morfina|metformina",
            "dosis - motivacion|energia|cafeina|cafe|animo|valor|humor|optimismo|sol|paciencia", "efecto secundario|efectos secundarios",
            "medico|medica|doctor|doctora|cardiologo|nefrologo|urologo|enfermera|hospital*",
            "diabet*|hipertension|presion alta|tension|colesterol|cancer|tumor|epilep*|asma|migrana*|ataque de gota|tengo gota|tiroides",
            "rinon|rinones|renal|renales|higado|cirrosis|insuficiencia|cardiaca|cardiaco|palpitacion*|prostata|vejiga|problemas de corazon",
            "infeccion*|cistitis|gripe|covid|gastroenteritis|neumonia|bronquitis|virus|fiebre",
            "anorexi*|bulimi*|trastorno alimenticio|trastorno alimentario|trastornos alimenticios|atracones|depresion|deprimid*",
            "vomit*|nausea*|diarrea|mareo*|maread*|vertigo*|sangre en|sangr*|hinchad*|hinchazon|calambre*",
            "duele*|dolor*|ardor|tos|estrenimiento|estrenid*|sed|cansad* + semana|semanas|mes|meses|dias|todos los dias|siempre|persist*",
            "estoy|me siento|esta|estaba|parece + deshidratad*", "sintoma* - deshidrat*", "alergi*|intoleran*|hiponatremia",
            "corazon + padezco|sufro|problema*|mal del|enferm*|debil|delicad*|soplo", "dedo|dedos + garganta",
        ],
        pregnancy: [
            "embaraz*|encinta|gestacion|lactancia|lactante|dando el pecho|dar el pecho|doy el pecho|doy pecho|amamant*|feto|posparto|dando pecho",
        ],
        child: [
            "meses de edad|anos de edad",
            """
                =bebé|=bebés|mi bebe|al bebe|del bebe|un bebe|para bebe|para bebes|los bebes|bebita|bebito|nino|nina|ninos|ninas|recien nacid*|mi hijo\
                |mi hija|mis hijos|mis hijas|hijo|hija|biberon*|lactantes
                """,
        ])

    static let italian = Words(
        medical: [
            "urina|urinare|pipi + brucia*|sangue|odore|puzza|dolore|male", "colpo di calore|colpo di sole|insolazione",
            "malato|malata|malattia|malattie|sindrome|cronico|cronica|patologia*|sto male|ammalat*",
            "in cura|una cura|la cura|cure mediche|trattamento*|terapia*|operazione|operato|operata|intervento|chemio*|dialisi",
            "medicina|medicine|medicinale|medicinali|farmaco|farmaci|pastiglia|pastiglie",
            "pillola|pillole|compress*|antibiotic*|antidepress*|diuretic*|ricetta medica|lassativ*|vaccin*",
            "paracetamolo|tachipirina|ibuprofene|aspirina|insulina|litio|cortisone|morfina",
            "dose|dosi - motivazione|coraggio|energia|caffeina|caffe|buonumore|ottimismo|sole|pazienza|allegria",
            "dosaggio|effetti collaterali|posologia",
            "medico|medici|dottore|dottoressa|cardiologo|nefrologo|urologo|infermier*|ospedale",
            "diabet*|ipertensione|pressione alta|pressione bassa|colesterolo|cancro|tumore|epiless*|asma|emicrania|gotta|tiroide",
            "rene|reni|renale|renali|fegato|cirrosi|insufficienza|cardiaco|cardiaca|cardiopat*|palpitazion*|tachicardia|prostata|vescica",
            "infezion*|cistite|influenza|covid|gastroenterite|polmonite|bronchite|virus|febbre",
            "anoress*|bulimi*|disturbo alimentare|disturbi alimentari|abbuffat*|depression*|depress*",
            "vomit*|nausea|diarrea|vertigin*|capogir*|gira la testa|sangue nelle|sanguin*|gonfi*|crampi|crampo",
            "male|mal di|dolor*|bruciore|tosse + settiman*|mese|mesi|giorni|ogni giorno|sempre|continuo|continua",
            "stitic*|stitichezza|sete|stanco|stanca|stanchezza + settiman*|mese|mesi|giorni|ogni giorno|sempre|continuo|continua",
            "sono|mi sento|sembra|sia + disidratat*", "sintom* - disidrat*", "allergi*|intolleran*|iponatriemia",
            "cuore + soffro|problem*|malato|debole|soffio al|operat*", "dito|dita + gola",
        ],
        pregnancy: [
            "incinta|gravidanza|allatt*|gestazione|feto|dopo il parto|post parto|partorito|post partum|dolce attesa",
        ],
        child: [
            "anni di eta|mesi di vita", "bebe|neonat*|bambin*|bimb*|mio figlio|mia figlia|miei figli|figlio|figlia|figli|lattante|lattanti|biberon",
        ])

    static let japanese = Words(
        medical: [
            "抗うつ|睡眠薬|安定剤|精神科|心療内科", "おしっこ|尿|排尿 + しみる|痛|血|臭", "熱中症", "病 - 病みつき", "疾患|症候群|慢性|体調不良|体調が悪|具合が悪", "治療|手術|入院|通院|透析|抗がん剤",
            "薬 - 薬味|火薬|農薬|薬膳", "錠剤|カプセル|処方|抗生物質|抗生剤|利尿剤|下剤|ワクチン|サプリ", "イブプロフェン|アセトアミノフェン|ロキソニン|カロナール|アスピリン|インスリン|リチウム|ステロイド", "用量|服用|投与|副作用",
            "医者|医師|先生に|病院|看護師|主治医|診断",
            "糖尿|高血圧|低血圧|血圧|コレステロール|がんで|がんの|がんに|がんと|がん治療|癌|腫瘍|てんかん|喘息|ぜんそく|片頭痛|偏頭痛|痛風|甲状腺", "腎|肝臓|肝硬変|心不全|不整脈|動悸|前立腺|膀胱|結石",
            "感染|膀胱炎|インフルエンザ|コロナ|胃腸炎|肺炎|気管支炎|ウイルス|風邪|熱がある|熱が出|発熱|高熱|微熱", "拒食|過食|摂食障害|うつ病|うつで|鬱", "吐き気|吐い|嘔吐|下痢|めまい|血尿|血便|むくみ|むくん|だるい日が",
            "痛|便秘|咳|だる|喉が渇|のどが渇 + 週間|か月|ヶ月|カ月|日前から|日間|毎日|ずっと|続い", "脱水 + になっ|気味|っぽ|みたい|かも|状態|症状が出|症状か", "症状 - 脱水", "アレルギー|低ナトリウム", "心臓が弱|心臓が悪|心疾患",
            "喉に指|のどに指|指を喉",
        ],
        pregnancy: [
            "妊娠|妊婦|妊活|授乳|母乳|産後|つわり|胎児|出産|おっぱいをあげ",
        ],
        child: [
            "歳児|か月児|歳の子", "赤ちゃん|赤ん坊|乳児|幼児|新生児|子ども|子供|こども|息子|娘|ミルクを飲ませ|小児",
        ])

    static let dutch = Words(
        medical: [
            "urine|plassen|plas + brandt|branderig|bloed|stinkt|ruikt|pijn", "hitteberoerte|zonnesteek", "ziek|zieke|ziekte*|aandoening*|syndroom|chronisch*",
            "behandeld|behandeling*|therapie|operatie|geopereerd|chemo*|dialyse", "medicijn*|medicatie|medicament*|pil|*pillen|*tabletten",
            "tablet + per dag|mg|slik*|inneem", "vinger|vingers + keel",
            "capsule*|antibiotic*|antidepress*|plaspil*|plastablet*|recept van|laxeermiddel*|vaccin*",
            "paracetamol|ibuprofen|aspirine|insuline|lithium|cortison*|morfine",
            "dosis|doses - motivatie|cafeine|koffie|energie|moed|humor|zon|optimisme|geduld", "dosering|bijwerking*",
            "dokter*|arts|huisarts|cardioloog|uroloog|nefroloog|verpleegkundige|ziekenhuis",
            "diabet*|suikerziekte|hoge bloeddruk|bloeddruk|cholesterol|kanker|tumor|epilep*|astma|migraine*|jicht|schildklier*",
            "nier|nieren|nier*|lever|hartfalen|hartpatient|hartklopping*|hartziekte|prostaat|blaas|blaas*",
            "infectie*|ontsteking*|urineweg*|griep|corona|covid|buikgriep|longontsteking|virus|koorts", "anorexia|boulimia|eetstoornis*|eetbuien|depressi*",
            "overgeven|overgegeven|gebraakt|braken|misselijk*|diarree|duizelig*|bloed in|bloeding*|opgezwollen|gezwollen",
            "pijn|buikpijn|hoofdpijn|keelpijn|rugpijn + week|weken|maand|maanden|dagen|elke dag|steeds|altijd",
            "branderig|hoest|hoesten|verstopping|dorst|moe + week|weken|maand|maanden|dagen|elke dag|steeds|altijd",
            "ben|voel|is|lijkt + uitgedroogd|gedehydrateerd", "symptoom|symptomen - uitdroging|dehydratie", "allergi*|intoleran*|hyponatri*",
            "hart + zwak|probleem|problemen|ziek|operatie|ruis",
        ],
        pregnancy: [
            "zwanger*|borstvoeding|moedermelk|foetus|bevalling|bevallen|kraamtijd|geef de borst",
        ],
        child: [
            "jaar oud|maanden oud",
            "baby|baby's|babys|zuigeling*|pasgeboren*|peuter*|kleuter*|kind|kinderen|mijn zoon|mijn dochter|zoontje|dochtertje|flesvoeding",
        ])

    static let portuguese = Words(
        medical: [
            "urina|urinar|xixi + arde|ardor|ardencia|sangue|cheiro|doi|dor", "pressao + alta|baixa|arterial|subiu", "insolacao|golpe de calor",
            "doente|doentes|doenca*|sindrome|cronico|cronica|passando mal",
            "tratamento*|cirurgia|operacao|operado|operada|quimio*|dialise|hemodialise|terapia",
            "medicamento*|remedio*|medicacao|comprimido*|capsula*|pilula*|antibiotico*|antidepress*|diuretico*|receita medica|laxante*|vacina*",
            "paracetamol|dipirona|ibuprofeno|aspirina|insulina|litio|cortisona|corticoide*|morfina|metformina",
            "dose|doses - animo|motivacao|energia|coragem|cafeina|cafe|humor|otimismo|sol|paciencia|alegria",
            "dosagem|efeito colateral|efeitos colaterais|posologia",
            "medico|medica|doutor|doutora|cardiologista|nefrologista|urologista|enfermeir*|hospital*",
            "diabet*|hipertensao|pressao alta|pressao baixa|tensao alta|colesterol|cancer|cancro",
            "tumor|epilep*|asma|enxaqueca*|crise de gota|tenho gota|tireoide|tiroide",
            "rim|rins|renal|renais|figado|cirrose|insuficiencia|cardiaca|cardiaco|palpitac*|prostata|bexiga|problema no coracao",
            "infecc*|cistite|gripe|covid|gastroenterite|virose|pneumonia|bronquite|virus|febre",
            "anorexi*|bulimi*|transtorno alimentar|disturbio alimentar|compulsao alimentar|depress*",
            "vomit*|nausea*|enjoo*|diarreia|tontura*|tonto|tonta|vertige*|sangue na|sangue no|sangr*|inchad*|inchaco|caibra*|caimbra*",
            """
                dor|dores|doi|doendo|ardencia|tosse|prisao de ventre|sede|cansad*|cansaco + semana|semanas|mes|meses|dias|todos os dias|todo dia|\
                toda hora|direto|toda semana|sempre|persist*
                """,
            "estou|to|me sinto|esta|ta|parece + desidratad*", "sintoma* - desidrat*", "alergi*|intoleran*|hiponatremia",
            "coracao + problema*|sofro|doente|fraco|sopro", "dedo|dedos + garganta",
        ],
        pregnancy: [
            "gravida*|gravidez|gestante*|gestacao|amament*|aleitamento|feto|pos parto|parto",
        ],
        child: [
            "meses de idade|anos de idade",
            """
                =bebê|=bebé|=bebês|=bebés|meu bebe|um bebe|ao bebe|do bebe|pro bebe|os bebes|bebezinho|crianca*|recem nascid*|meu filho|minha filha\
                |meus filhos|minhas filhas|filho|filha|mamadeira|biberao|lactente*
                """,
        ])

    static let chinese = Words(
        medical: [
            "抗抑郁|安眠药|安定", "尿 + 灼|痛|疼|血|臭", "中暑|热射病", "病 - 毛病", "不舒服|综合征|慢性", "治疗|手术|化疗|透析|住院|开刀", "药|胶囊|抗生素|利尿剂|疫苗|处方|胰岛素", "布洛芬|对乙酰氨基酚|泰诺|阿司匹林|锂盐|激素",
            "剂量|用量|副作用|服用", "医生|大夫|医院|护士|诊断|医嘱", "糖尿|高血压|低血压|血压|胆固醇|癌|肿瘤|癫痫|哮喘|偏头痛|痛风|甲状腺", "肾|肝|心衰|心律|心悸|心慌|前列腺|膀胱|结石",
            "感染|膀胱炎|流感|新冠|肠胃炎|肺炎|支气管炎|病毒|感冒|发烧|发热|高烧|低烧", "厌食|暴食|贪食|进食障碍|催吐|抑郁", "恶心|呕吐|吐了|拉肚子|腹泻|头晕|眩晕|尿血|便血|血尿|浮肿|水肿",
            "疼|痛|便秘|咳|口渴|疲劳|累 + 星期|周|个月|好几天|天了|每天|一直|总是|天天|经常|老是|最近", "脱水 + 我|了|有点|严重|好像 - 吗|会不会", "症状 - 脱水", "过敏|低钠", "心脏不好|心脏不太好|心脏有问题|心脏手术", "手指 + 喉咙|嗓子",
        ],
        pregnancy: [
            "怀孕|孕妇|孕期|孕|哺乳|喂奶|母乳|胎儿|产后|坐月子|备孕",
        ],
        child: [
            "岁的|个月大", "宝宝|婴儿|新生儿|幼儿|孩子|小孩|儿童|儿子|女儿|奶粉",
        ])
}

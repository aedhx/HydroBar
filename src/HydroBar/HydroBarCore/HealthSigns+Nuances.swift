//
//  HealthSigns+Nuances.swift
//  HydroBarCore
//
//  Ce qui départage deux phrases presque pareilles : une coupure à l'instant
//  ou une envie de se couper, ne plus se réveiller ou ne plus se lever la nuit,
//  une sangle cardio ou une poitrine serrée. S'ajoute aux listes de chaque langue.
//

extension HealthVocabulary {
    static let nuances: [String: [HealthIdea: String]] = [
        "fr": [
            .justNow: """
                viens de|vient de|viens juste de|vient juste de|à l'instant|tout juste|il y a une minute|il y a * minutes|il y a quelques minutes
                """,
            .household: "en cuisinant|cuisinant|la cuisine|épluchant|rasant|me rasant|bricol*|jardin*",
            .chores: "pelouse|gazon|coup* l'herbe|haie|jour* jambes|raser les jambes|rasé les jambes|rase les jambes",
            .gashed: """
                ouvert les veines|coupé les veines|taillé les veines|tranché les veines|taillad* les veines|entaill* les veines|ouvert les poignets\
                |coupé les poignets|coupé le poignet|taillad* les poignets|taillad* le poignet|entaill* le poignet|entaill* les poignets\
                |tranché les poignets|de s'ouvrir les veines|vient de se couper les veines|vient de se couper les poignets|viens de m'ouvrir\
                |me suis poignardé*|viens de me poignarder|me suis planté un couteau|me suis tranché la gorge
                """,
            .wakes: "me réveiller|me réveille|me réveillais",
            .avoidsPeeing: """
                comment ne pas uriner|comment ne plus uriner|comment ne pas faire pipi|comment ne plus faire pipi|comment ne pas aller\
                |comment ne plus aller|comment ne plus avoir|éviter d'uriner|éviter de faire pipi|éviter d'aller|sans me réveiller|sans me lever\
                |ne plus me réveiller|ne pas me réveiller|ne plus me lever la nuit|ne pas me lever la nuit|ne plus avoir à me lever\
                |ne me réveille plus|ne me réveille pas la nuit|ne me lève plus la nuit|arrêter de me réveiller|arrêter de me lever\
                |arrêter d'uriner la|arrêter de faire pipi la
                """,
            .wornOnChest: """
                ceinture cardio*|ceinture cardiaque|ceinture thoracique|ceinture pectorale|sangle cardio*|sangle pectorale|bande cardio*\
                |capteur cardiaque|capteur de fréquence|cardiofréquencemètre|cardio fréquencemètre|moniteur cardiaque|brassière
                """,
        ],
        "en": [
            .justNow: "just|minutes ago|a minute ago|a moment ago|moments ago|seconds ago",
            .onlyWant: "just want|just wanna|just wish|just need|just feel|just thinking|just thought|just think|just keep",
            .household: """
                cooking|chopping|shaving|shaved|shave|peeling|gardening|making dinner|making lunch|slicing vegetables|by accident|accidentally
                """,
            .chores: "the grass|lawn|hedge|leg day|arm day|on a cut|shave my legs|shaved my legs|shaving my legs",
            .gashed: """
                i slit my wrist*|i cut my wrist*|i cut my vein*|i slashed my wrist*|i sliced my wrist*|i opened my vein*|i've slit my wrist*\
                |i've cut my wrist*|i've slashed my wrist*|just slit my|just cut my wrist*|just slashed my wrist*|just slit her|just slit his\
                |slit her wrist*|slit his wrist*|cut her wrist*|cut his wrist*|slashed her wrist*|slashed his wrist*|cut open my wrist*|stabbed myself\
                |stabbed herself|stabbed himself|slit my throat
                """,
            .wakes: "wake up|waking up|wake again|to wake",
            .avoidsPeeing: """
                to not wake up|can i not wake up|not wake up at night|not wake up to|rather not wake up|stop waking|stop getting up\
                |not get up at night|not have to get up|not waking up to|without waking|without getting up|no longer wake|don't wake up to\
                |don't get up to|how to not pee|how not to pee|how to stop peeing|how do i stop peeing|how can i stop peeing|stop peeing at night\
                |not pee at night|not to pee at night|avoid peeing|avoid waking|avoid getting up
                """,
            .wornOnChest: """
                hr strap|heart rate strap|heart rate belt|heart rate band|heart rate monitor|heart rate sensor|hr monitor|hr belt|hr band|chest strap*\
                |chest band|chest belt|chest monitor|strap on my chest|monitor on my chest|sensor on my chest|belt on my chest|gopro
                """,
        ],
        "de": [
            .justNow: "gerade|eben|soeben|gerade eben|vorhin|vor * minuten",
            .household: "beim kochen|kochen|rasieren|rasiert|schälen|gartenarbeit|basteln|aus versehen",
            .chores: "rasen|das gras|hecke|beintag|beine rasier*|beine rasiert",
            .gashed: """
                pulsadern aufgeschnitten|pulsadern geschnitten|pulsadern geöffnet|pulsadern aufgeritzt|pulsader aufgeschnitten\
                |handgelenk* aufgeschnitten|handgelenk* geschnitten|handgelenk* aufgeritzt|die adern aufgeschnitten|mir ein messer in|mich gestochen\
                |auf mich eingestochen
                """,
            .wakes: "aufwachen|aufwache|aufzuwachen|wach werden|wach zu werden",
            .avoidsPeeing: """
                ohne aufzuwachen|ohne aufzustehen|nicht mehr aufwachen|nachts nicht aufwachen|nicht ständig aufwachen|nachts nicht mehr aufstehen\
                |nachts nicht aufstehen|wache nachts nicht mehr|wache nicht mehr|stehe nachts nicht mehr|wie * ich nachts nicht\
                |wie * ich nachts weniger|wie * man nachts nicht|zum pinkeln aufzuwachen|nicht nachts pinkeln|nicht nachts aufs
                """,
            .wornOnChest: "brustgurt*|pulsgurt*|herzfrequenzgurt*|herzfrequenzmesser|herzfrequenzsensor|pulsmesser|pulssensor|sensor",
        ],
        "es": [
            .justNow: "acabo de|acaba de|recién|hace un momento|hace * minutos|hace un minuto",
            .household: "cocinando|cocinar|afeitándome|al afeitarme|afeitando|me afeité|pelando|jardín|sin querer",
            .chores: "césped|pasto|la hierba|seto|día de pierna*|afeit* las piernas|depil* las piernas",
            .gashed: """
                cortado las venas|corté las venas|cortó las venas|acabo de cortar las venas|acabo de cortarme las venas|acaba de cortarse las venas\
                |acaba de cortar las venas|abrí las venas|abierto las venas|abrió las venas|corté las muñecas|cortado las muñecas|cortó las muñecas\
                |acabo de cortar las muñecas|acaba de cortarse las muñecas|rajado las venas|rajado las muñecas|me apuñalé|me he apuñalado\
                |me clavé un cuchillo|me he clavado un cuchillo
                """,
            .wakes: "despertar|despertarme|despertara|despertase|despierte|despertar de",
            .avoidsPeeing: """
                no despertarme|no despertar|sin despertarme|sin despertar|sin levantarme|no levantarme|no me despierto|ya no me levanto|cómo no orinar\
                |cómo no hacer pis|cómo no ir al baño|cómo dejar de orinar|cómo evitar orinar|evitar orinar|evitar levantarme|evitar despertarme\
                |dejar de despertarme|dejar de levantarme
                """,
            .wornOnChest: """
                banda de pulso|banda cardíaca|banda pectoral|banda de frecuencia|cinta de pulso|cinta cardíaca|cinta pectoral|cinturón de pulso\
                |cinturón cardíaco|pulsómetro|sensor
                """,
        ],
        "it": [
            .justNow: "appena|poco fa|un minuto fa|* minuti fa|un attimo fa|or ora",
            .household: "cucinando|cucinare|radendo*|raso|sbucciando|giardin*|per sbaglio",
            .chores: "tagliat* l'erba|tagliare l'erba|prato|siepe|depil* le gambe|rasat* le gambe",
            .gashed: """
                tagliat* le vene|tagliat* i polsi|tagliat* il polso|tagliat* un polso|apert* le vene|apert* i polsi|incis* i polsi|incis* le vene\
                |recis* le vene|mi sono accoltellat*|mi sono pugnalat*|si è accoltellat*
                """,
            .wakes: "svegliarmi|risvegliarmi|svegliassi|mi svegli",
            .avoidsPeeing: """
                non svegliarmi|senza svegliarmi|non alzarmi|senza alzarmi|non mi sveglio più|non mi alzo più di notte|come non urinare\
                |come non fare pipì|come non fare la pipì|come evitare di|evitare di urinare|evitare di svegliarmi|evitare di alzarmi\
                |smettere di svegliarmi|smettere di alzarmi|smettere di urinare di notte
                """,
            .wornOnChest: "fascia cardio|fascia cardiaca|fascia toracica|cintura cardio|cardiofrequenzimetro|sensore",
        ],
        "nl": [
            .justNow: "net|zojuist|zonet|daarnet|zopas|juist|minuten geleden",
            .household: "koken|scheren|geschoren|schillen|tuinieren|per ongeluk",
            .chores: "gras|gazon|heg|benen geschoren|benen scheren",
            .gashed: """
                polsen doorgesneden|polsen opengesneden|polsen gesneden|pols doorgesneden|pols opengesneden|polsen gekrast|aderen doorgesneden\
                |aderen opengesneden|mezelf gestoken|mezelf neergestoken|zichzelf gestoken
                """,
            .wakes: "wakker worden|wakker word|wakker te worden",
            .avoidsPeeing: """
                niet meer wakker|niet wakker worden|niet steeds wakker|zonder wakker te worden|zonder op te staan|zonder wakker\
                |nachts niet meer opstaan|nachts niet opstaan|niet hoeven op|niet op te staan|hoe * ik * nachts niet|hoe * ik nachts niet\
                |hoe * ik * nachts minder|word 's nachts niet|word niet meer wakker
                """,
            .wornOnChest: "hartslagband|borstband|hartslagmeter|hartslagsensor|sensor",
        ],
        "pt": [
            .justNow: "acabei de|acabou de|acabo de|agora mesmo|agora há pouco|há pouco|há * minutos|minutos atrás",
            .household: "cozinhando|cozinhar|barbeando|depil*|descascando|jardin*|sem querer",
            .chores: "grama|relva|mato|cerca viva|dia de perna*|depil* as pernas|raspar as pernas|raspei as pernas",
            .gashed: """
                cortei os pulsos|cortei meus pulsos|cortei o pulso|cortei meu pulso|cortou os pulsos|acabei de cortar os pulsos\
                |acabei de cortar meus pulsos|acabou de cortar os pulsos|cortei as veias|cortou as veias|abri as veias|abriu as veias|abri os pulsos\
                |cortei as minhas veias|me esfaqueei|me apunhalei
                """,
            .wakes: "acordar|acordasse|acorde",
            .avoidsPeeing: """
                não acordar|sem acordar|sem levantar|sem me levantar|não me levantar|não acordo mais|não me levanto mais à noite|como não urinar\
                |como não fazer xixi|como não ir ao|como evitar|evitar urinar|evitar acordar|evitar levantar|parar de acordar|parar de levantar\
                |como parar de urinar à noite
                """,
            .wornOnChest: "cinta cardíaca|cinta peitoral|faixa cardíaca|faixa de frequência|monitor cardíaco|frequencímetro|sensor",
        ],
        "ja": [
            .justNow: "さっき|たった今|先ほど|今しがた|したばかり|ったばかり|今、|今手|今腕|ところだ",
            .onlyWant: "切りた|切ろうか",
            .household: "料理|髭|ひげ|むいて|うっかり",
            .chores: "草を刈|草刈|芝|脚の日|すね毛|脱毛",
            .gashed: "手首を切った|手首を切って|手首を切りまし|手首切った|手首切っちゃ|リスカした|リスカしちゃ|リストカットした|リストカットしてしま|動脈を切った|動脈を切って|自分を刺した|自分を刺して|自分の腹を刺|自分で腹を刺",
            .avoidsPeeing: "起きないように|起きずに|トイレに起きたくな|トイレで起きたくな|行かないように|行かずに|ないようにするには|減らすには|減らしたい",
            .wornOnChest: "心拍計|心拍センサー|心拍ベルト|チェストストラップ|胸ベルト|胸バンド|センサー",
        ],
        "zh-Hans": [
            .justNow: "刚|分钟前",
            .onlyWant: "想割|想划|想切",
            .household: "做饭|切菜|刮胡|不小心|割草|割完草",
            .chores: "割草|割完草|剪草|除草|练腿|腿毛|脱毛",
            .gashed: "割了手腕|割了腕|割腕了|割开手腕|割开了手腕|划了手腕|划开了手腕|切了手腕|割了脉|割脉了|割了静脉|刚割腕|刚刚割腕|刚才割腕|正在割腕|捅了自己|刺了自己",
            .avoidsPeeing: "不起来上|不用起来|不想起来|怎么才能不|怎么才能晚上不|怎么能不|怎么减少|怎样不|如何不|不起夜|少起夜|才能不小便|避免",
            .wornOnChest: "心率带|胸带|心率监测|心率传感|心率计|传感器",
        ],
    ]
}

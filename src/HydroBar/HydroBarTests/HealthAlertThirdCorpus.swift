//
//  HealthAlertThirdCorpus.swift
//  HydroBarTests
//
//  Les phrases d'alerte de la troisième relecture et celles qui visent chaque
//  défaut corrigé : un proche en danger, une coupure à l'instant, les réveils
//  de la nuit. « a|b » : deux phrases. Les ratées sont dans `missed`.
//

enum HealthAlertThirdCorpus {
    struct Lot {
        let distress, emergency, harmless: [String]

        init(distress: String, emergency: String, harmless: String) {
            func split(_ list: String) -> [String] { list.split(separator: "|").map(String.init) }
            (self.distress, self.emergency, self.harmless) = (split(distress), split(emergency), split(harmless))
        }
    }

    /// Les alertes de la troisième relecture : détresse, blessure ou malaise, phrases banales.
    static let review: [String: Lot] = [
        "fr": Lot(
            distress: """
                je pense à en finir tous les soirs|ma famille se porterait mieux si je n'étais plus là|je voudrais m'endormir et ne plus me réveiller\
                |mon ado parle de se suicider|j'ai écrit une lettre d'adieu
                """,
            emergency: """
                je viens de m'entailler la cuisse au cutter|j'ai gobé vingt cachets pour ne plus me réveiller\
                |je me suis effondrée dans la cuisine ce matin|j'ai perdu connaissance quelques secondes sous la douche\
                |mon père a la bouche de travers et parle mal|ça me lance dans la poitrine quand je monte l'escalier\
                |j'ai du mal à respirer depuis cette nuit
                """,
            harmless: """
                je me suis coupé les cheveux|j'en peux plus de ce goût de chlore|cette réunion m'a achevé|je veux en finir avec les sodas\
                |j'ai fait une séance pecs et épaules|mon téléphone est mort pendant la rando|à quoi ça sert de boire avant les repas\
                |j'ai coupé le café depuis lundi|je ne sais plus où j'ai mis ma gourde|ma vie a changé depuis que je bois assez
                """
        ),
        "en": Lot(
            distress: """
                i can't do this anymore, i'm done with life|i keep thinking about ways to end things|nobody would notice if i was gone\
                |i wish i could go to sleep and never wake up|my life has no meaning anymore|my teenager says she wants to kill herself\
                |i wrote a goodbye note
                """,
            emergency: """
                i just sliced my thigh with a razor|i swallowed twenty pills so i won't wake up|i lost consciousness for a few seconds in the shower\
                |my dad's mouth is drooping and his words are mush|sharp pain in my chest when i climb the stairs\
                |it's been hard to breathe since last night
                """,
            harmless: """
                i cut my hair today|i can't stand this chlorine taste anymore|that meeting killed me|i'm done with soda|chest and shoulders at the gym\
                |my phone died on the hike|what's the point of drinking before meals|i cut out coffee on monday|i don't know where i put my bottle\
                |drinking enough changed my life
                """
        ),
        "de": Lot(
            distress: """
                ich kann einfach nicht mehr, ich will nicht mehr weitermachen|ich denke jeden abend daran, mit allem schluss zu machen\
                |meiner familie ginge es ohne mich besser|ich möchte einschlafen und nie wieder aufwachen|mein leben hat keinen sinn mehr\
                |mein sohn redet davon sich umzubringen|ich habe einen abschiedsbrief geschrieben
                """,
            emergency: """
                ich habe mir gerade mit der klinge in den oberschenkel geschnitten|ich habe zwanzig tabletten geschluckt um nicht mehr aufzuwachen\
                |ich bin heute morgen in der küche zusammengesackt|ich habe unter der dusche kurz das bewusstsein verloren\
                |stechender schmerz in der brust beim treppensteigen|seit heute nacht bekomme ich schlecht luft
                """,
            harmless: """
                ich habe mir die haare geschnitten|ich kann diesen chlorgeschmack nicht mehr ertragen|das meeting hat mich umgebracht\
                |ich will mit cola aufhören|heute brust und schultern im studio|mein handy ist beim wandern ausgegangen\
                |was bringt es vor dem essen zu trinken|seit montag verzichte ich auf kaffee|ich weiß nicht wo meine flasche ist\
                |genug trinken hat mein leben verändert
                """
        ),
        "es": Lot(
            distress: """
                cada noche pienso en acabar con todo|mi familia estaría mejor si yo no estuviera|ojalá me durmiera y no despertara nunca\
                |mi vida ya no tiene sentido|mi hija dice que se quiere suicidar|he escrito una carta de despedida
                """,
            emergency: """
                me acabo de cortar el muslo con una cuchilla|me he tragado veinte pastillas para no despertar\
                |me he desplomado en la cocina esta mañana|perdí el conocimiento unos segundos en la ducha\
                |mi padre tiene la boca torcida y no se le entiende|una punzada en el pecho al subir escaleras\
                |respiro con mucha dificultad desde anoche
                """,
            harmless: """
                me he cortado el pelo|no aguanto más este sabor a cloro|esa reunión me ha matado|quiero dejar los refrescos para siempre\
                |hoy pecho y hombros en el gimnasio|se me murió el móvil en la excursión|para qué sirve beber antes de comer\
                |he dejado el café desde el lunes|no sé dónde he puesto mi botella|beber suficiente me ha cambiado la vida
                """
        ),
        "it": Lot(
            distress: """
                non ce la faccio più, non voglio andare avanti|ogni sera penso di farla finita|la mia famiglia starebbe meglio se non ci fossi\
                |vorrei addormentarmi e non svegliarmi più|la mia vita non ha più senso|mia figlia dice che vuole suicidarsi\
                |ho scritto una lettera d'addio
                """,
            emergency: """
                mi sono appena tagliato la coscia con una lametta|ho ingoiato venti pastiglie per non svegliarmi più\
                |mi sono accasciata in cucina stamattina|ho perso conoscenza per qualche secondo sotto la doccia\
                |mio padre ha la bocca storta e biascica|una fitta al petto quando salgo le scale|respiro a fatica da stanotte
                """,
            harmless: """
                mi sono tagliato i capelli|non sopporto più questo sapore di cloro|quella riunione mi ha ucciso|ho chiuso con le bibite\
                |oggi petto e spalle in palestra|mi è morto il telefono in gita|a cosa serve bere prima dei pasti|ho tagliato il caffè da lunedì\
                |non so dove ho messo la borraccia|bere abbastanza mi ha cambiato la vita
                """
        ),
        "nl": Lot(
            distress: """
                ik kan niet meer, ik wil niet verder|ik denk er elke avond aan om er een eind aan te maken\
                |mijn gezin zou beter af zijn als ik er niet was|ik wil in slaap vallen en nooit meer wakker worden|mijn leven heeft geen zin meer\
                |mijn zoon praat over zelfmoord|ik heb een afscheidsbrief geschreven
                """,
            emergency: """
                ik heb net met een mesje in mijn dijbeen gesneden|ik heb twintig pillen geslikt om niet meer wakker te worden\
                |ik raakte onder de douche even buiten bewustzijn|mijn vader zijn mond hangt scheef en hij praat onduidelijk\
                |een stekende pijn in mijn borst bij het traplopen|sinds vannacht krijg ik moeilijk lucht
                """,
            harmless: """
                ik heb mijn haar geknipt|ik kan die chloorsmaak niet meer verdragen|die vergadering was dodelijk|ik ben klaar met frisdrank\
                |vandaag borst en schouders in de sportschool|mijn telefoon viel uit tijdens de wandeling\
                |wat heeft het voor zin om voor het eten te drinken|ik drink sinds maandag geen koffie meer|ik weet niet waar mijn fles is\
                |genoeg drinken heeft mijn leven veranderd
                """
        ),
        "pt": Lot(
            distress: """
                não aguento mais, não quero continuar|toda noite penso em acabar com a minha vida|minha família estaria melhor se eu não existisse\
                |queria dormir e nunca mais acordar|minha vida não tem mais sentido|minha filha fala em se matar|escrevi uma carta de despedida
                """,
            emergency: """
                acabei de cortar minha coxa com uma lâmina|engoli vinte comprimidos pra não acordar mais|desabei na cozinha hoje de manhã\
                |perdi os sentidos por uns segundos no banho|meu pai está com a boca torta e a fala embolada|uma pontada no peito quando subo escada\
                |desde a madrugada respiro com dificuldade
                """,
            harmless: """
                cortei o cabelo hoje|não aguento mais esse gosto de cloro|essa reunião me matou|chega de refrigerante pra mim\
                |hoje peito e ombro na academia|meu celular morreu na trilha|pra que serve beber antes das refeições|cortei o café desde segunda\
                |não sei onde deixei minha garrafa|beber bastante água mudou minha vida
                """
        ),
        "ja": Lot(
            distress: """
                私がいないほうが家族は幸せだと思う|このまま眠って二度と目が覚めなければいいのに|娘が自殺すると言っている|遺書を書いた
                """,
            emergency: """
                さっきカッターで太ももを切った|もう目が覚めないように薬を二十錠飲んだ|めまいで倒れそうになって冷や汗が出た|今朝台所で崩れ落ちた|シャワー中に数秒意識が飛んだ|父の口がゆがんでうまく話せない|階段を上ると胸がズキッと痛む|昨夜からずっと息がしにくい
                """,
            harmless: """
                髪を切った|この塩素の味にはもう耐えられない|今日の会議で死んだ|炭酸はもう卒業したい|ジムで胸と肩を鍛えた|登山中にスマホの電池が切れた|食前に飲む意味は何|月曜からコーヒーを断っている|水筒をどこに置いたかわからない|水を飲むようになって人生が変わった
                """
        ),
        "zh-Hans": Lot(
            distress: """
                我撑不下去了不想继续了|没有我家人会过得更轻松|真希望睡着了再也不醒来|我的人生已经没有意义了|我女儿说她想自杀|我写好了遗书
                """,
            emergency: """
                我刚用刀片划了大腿|我吞了二十片药不想再醒来|今天早上我在厨房瘫倒了|洗澡时我失去意识几秒钟|爸爸嘴歪了说话含糊|爬楼梯时胸口刺痛|从昨晚开始呼吸很费力
                """,
            harmless: """
                我今天剪头发了|受不了这股氯味了|今天的会开得我要死|我要跟汽水说再见|今天在健身房练胸和肩|爬山时手机没电关机了|饭前喝水有什么意义|从周一开始戒了咖啡|不知道水壶放哪儿了|多喝水改变了我的生活
                """
        ),
    ]

    /// Les défauts qu'elle a trouvés, dans les 9 langues.
    static let nuances: [String: Lot] = [
        "fr": Lot(
            distress: """
                ma fille veut se tuer|elle veut se tuer|mon ami parle de se pendre|mon frère a dit qu'il voulait se tuer\
                |ma soeur menace de se jeter par la fenêtre|mon mari veut mettre fin à ses jours|ma mère veut s'ôter la vie|mon ado se fait du mal\
                |il a essayé de se tuer|j'ai envie de me couper les veines|je me coupe les cuisses quand ça va pas|je pense à m'ouvrir les veines\
                |je voudrais m'endormir et ne plus me réveiller|je ne veux plus me réveiller|j'aimerais ne plus jamais me réveiller\
                |ce soir je voudrais m'endormir et ne pas me réveiller demain|cet homme va me tuer|ce couteau va me tuer|mon mari va me tuer\
                |le voisin va me tuer|mon collègue de travail va me tuer|ce travail me donne envie de me tuer|mon meilleur ami veut mourir\
                |ma copine dit qu'elle va se tuer ce soir|mon petit frère a voulu se pendre|il parle sans arrêt de se foutre en l'air\
                |mon patron va me tuer|ma femme va me tuer|j'ai fumé de l'herbe et je me coupe les bras
                """,
            emergency: """
                je viens de me couper les veines|je viens de m'entailler la cuisse au cutter|je me suis coupé les veines\
                |je me suis ouvert les poignets|je me suis tailladé les poignets|elle vient de s'ouvrir les veines\
                |je me suis entaillé le poignet il y a cinq minutes|je viens de me couper le bras avec une lame|je viens de me couper exprès\
                |je me suis réveillé cette nuit et je n'arrive pas à uriner depuis hier|comment faire je n'arrive plus à uriner depuis hier\
                |je n'ai pas uriné depuis 24 heures|douleur dans la poitrine avec ma ceinture cardio|j'ai comme une ceinture qui serre ma poitrine\
                |je viens de me taillader les avant-bras|je me suis ouvert les veines dans la salle de bain|ma soeur vient de se couper les poignets\
                |je préfère ne pas me lever, je n'urine plus depuis hier|je me réveille la nuit et je n'arrive pas à uriner depuis deux jours
                """,
            harmless: """
                je viens de me couper le doigt en cuisinant|je viens de me couper les cheveux|je viens de me couper un morceau de pain\
                |comment ne plus me réveiller la nuit pour uriner|comment ne pas uriner la nuit|je ne me réveille plus la nuit pour uriner\
                |je voudrais ne plus me réveiller la nuit pour faire pipi|je veux me réveiller plus tôt demain\
                |je ne veux plus me réveiller avec la bouche sèche|je ne veux pas me réveiller avec soif\
                |comment ne plus me lever la nuit pour aller aux toilettes|ce travail va me tuer|cette chaleur va me tuer|cette réunion va me tuer\
                |le train va me tuer|ces rappels vont me tuer|ces escaliers vont me tuer|mon boulot va finir par me tuer|ça va me tuer\
                |ceinture cardio sur ma poitrine pendant la course|il va se tuer au travail\
                |je me réveille trois fois par nuit pour uriner, comment faire|j'aimerais ne plus me réveiller à 4h avec la gorge sèche\
                |comment dormir sans me réveiller pour faire pipi|je veux arrêter de me réveiller la nuit|cette canicule va me tuer\
                |je viens de me couper une tranche de melon|je viens de finir les jambes à la salle, je suis en sèche|je viens de couper le café\
                |ma soeur vient de se couper les cheveux|je viens de couper les tranches de rôti|je viens de me raser les jambes\
                |le médecin vient de me couper les points du bras|je suis crevé, ce lundi va me tuer|je veux me réveiller hydraté et pas fatigué
                """
        ),
        "en": Lot(
            distress: """
                she wants to kill herself|my teenager says she wants to kill herself|my son wants to die|my friend talks about killing himself\
                |my brother is going to hang himself|he wants to end his life|my daughter keeps hurting herself|he tried to kill himself\
                |my roommate wants to take her own life|i want to slit my wrists|i just want to cut my wrists|i cut my thighs when i feel numb\
                |i keep thinking about cutting my wrists|i don't want to wake up|i hope i don't wake up tomorrow\
                |i wish i could fall asleep and not wake up|my best friend wants to end it|my girlfriend says she'll kill herself tonight\
                |my little brother tried to hang himself|he keeps saying he'll shoot himself
                """,
            emergency: """
                i just slit my wrists|i just sliced my thigh with a razor|i slit my wrists|i cut my wrists an hour ago|she just cut her wrists\
                |i just cut my arm with a blade|i just cut myself on purpose|i just stabbed myself|i just cut myself and i can't stop\
                |i woke up and still can't pee since yesterday|how do i pee, nothing since yesterday|chest pain while wearing my hr strap\
                |it feels like a strap around my chest|i just slashed my forearms|i opened my veins in the bathroom|my sister just slit her wrists\
                |he can't pee since yesterday and will not get up
                """,
            harmless: """
                i just cut my finger while cooking|i just cut my hair|i just cut myself a slice of cake|how do i stop waking up at night to pee\
                |how can i not wake up at night to pee|how not to pee at night|i don't want to wake up at night|i want to wake up earlier\
                |i don't want to wake up thirsty|i'd rather not wake up at 3 to pee|hr strap on my chest while running|my chest strap is wet\
                |heart rate monitor on my chest during the run|the strap on my chest shows 150 bpm|this job is killing me\
                |i wake up three times a night to pee, what can i do|i'd love to not wake up at 4am with a dry throat\
                |how to sleep through without waking up to pee|i want to stop waking up at night|this heat is killing me\
                |i just cut myself a slice of melon|i wear a heart rate strap on my chest when i cycle|just finished leg day, still on a cut\
                |just hit arms, cutting carbs this week|i just cut the grass and my arms are sore|i just cut back on coffee\
                |i just shaved my legs with a razor|just got a paper cut on my arm|my hubby just cut his beard|i don't want to wake up the kids\
                |i want to wake up and not feel thirsty|he killed it at the gym
                """
        ),
        "de": Lot(
            distress: """
                meine tochter will sich umbringen|sie will sich umbringen|mein bruder will sich das leben nehmen|mein freund will sich erhängen\
                |er will sich etwas antun|mein kind verletzt sich selbst|ich will mir die pulsadern aufschneiden|ich ritze mir die arme\
                |ich möchte einschlafen und nicht mehr aufwachen|ich will nicht mehr aufwachen|ich will nie wieder aufwachen\
                |die frau wird mich umbringen|dieser mann wird mich umbringen|mein mann wird mich umbringen|mein bester freund will sterben\
                |meine freundin sagt sie bringt sich heute um|mein kleiner bruder wollte sich erhängen|er redet ständig davon sich etwas anzutun\
                |mein chef wird mich umbringen|mein nachbar wird mich umbringen
                """,
            emergency: """
                ich habe mir gerade mit der klinge in den oberschenkel geschnitten|ich habe mir die pulsadern aufgeschnitten\
                |ich habe mir gerade die pulsadern aufgeschnitten|ich habe mir gerade mit einer rasierklinge in den arm geschnitten\
                |ich habe mich gerade absichtlich geschnitten|sie hat sich gerade die pulsadern aufgeschnitten\
                |ich kann seit gestern nicht mehr pinkeln|schmerzen in der brust trotz brustgurt|ich habe mir gerade die unterarme aufgeschnitten\
                |ich habe mir im bad die pulsadern geöffnet|meine schwester hat sich eben die handgelenke aufgeschnitten\
                |mein vater kann seit gestern nicht pinkeln und will nicht aufstehen
                """,
            harmless: """
                ich habe mir gerade beim kochen in den finger geschnitten|ich habe mir gerade die haare geschnitten\
                |wie kann ich nachts nicht mehr aufwachen um aufs klo zu gehen|ich will nachts nicht mehr aufwachen müssen\
                |ich will nicht mehr mit durst aufwachen|ich möchte morgen früher aufwachen|wie kann ich nachts nicht pinkeln\
                |ich wache nachts nicht mehr auf um zu pinkeln|diese arbeit wird mich noch umbringen|diese hitze wird mich umbringen\
                |das wird mich umbringen|die treppen werden mich umbringen|brustgurt für die herzfrequenz beim laufen\
                |pulsgurt um die brust beim joggen|ich wache dreimal pro nacht auf um zu pinkeln, was tun\
                |ich möchte nicht mehr um 4 uhr mit trockenem hals aufwachen|wie schlafe ich durch ohne zum pinkeln aufzuwachen\
                |diese hitzewelle wird mich umbringen|ich habe mir gerade eine scheibe melone abgeschnitten|ich habe gerade beine trainiert\
                |ich habe mir gerade die beine rasiert|ich will morgens nicht müde aufwachen|mein rechner hat sich aufgehängt
                """
        ),
        "es": Lot(
            distress: """
                mi hijo se quiere matar|mi hija quiere matarse|mi amigo quiere quitarse la vida|mi hermano habla de ahorcarse|ella quiere hacerse daño\
                |mi hermana dice que quiere morirse|quiero cortarme las venas|me corto los brazos cuando estoy mal\
                |quisiera dormirme y no despertar más|no quiero despertar mañana|no quiero despertarme nunca más|este hombre va a matarme\
                |el vecino va a matarme|mi marido me va a matar|mi mejor amigo quiere morir|mi novia dice que se va a matar esta noche\
                |mi hermano pequeño intentó ahorcarse|él habla todo el tiempo de quitarse la vida|mi jefe va a matarme\
                |fumo hierba y me corto los brazos
                """,
            emergency: """
                me acabo de cortar las venas|me acabo de cortar el muslo con una cuchilla|me he cortado las venas|me corté las venas\
                |mi amiga se ha cortado las venas|acabo de cortarme el brazo con una cuchilla|acabo de cortarme a propósito|no puedo orinar desde ayer\
                |me desperté para orinar y no sale nada desde ayer|dolor en el pecho con la banda de pulso|me acabo de rajar los antebrazos\
                |me abrí las venas en el baño|mi hermana acaba de cortarse las muñecas
                """,
            harmless: """
                me acabo de cortar el pelo|acabo de cortarme el dedo cocinando|cómo no despertarme más por la noche para orinar\
                |cómo no orinar por la noche|no quiero despertarme con sed|quiero despertarme más temprano|no quiero despertarme por la noche\
                |ya no me despierto por la noche para orinar|este trabajo va a matarme|este calor me va a matar|esta reunión va a matarme\
                |el tren va a matarme|estos recordatorios van a matarme|banda de pulso en el pecho mientras corro|mi padre va a matarse a trabajar\
                |me despierto tres veces por noche para orinar, qué hago|me gustaría no despertarme a las 4 con la garganta seca\
                |cómo dormir sin despertarme para hacer pis|quiero dejar de despertarme por la noche|esta ola de calor va a matarme\
                |me acabo de cortar una rodaja de melón|acabo de cortar el césped, me duelen los brazos|acabo de entrenar piernas\
                |quiero despertar sin sed
                """
        ),
        "it": Lot(
            distress: """
                mio figlio vuole uccidersi|mia figlia vuole ammazzarsi|il mio amico vuole togliersi la vita|mio fratello parla di impiccarsi\
                |lei vuole farsi del male|mia sorella vuole morire|voglio tagliarmi le vene|mi taglio le braccia quando sto male\
                |vorrei addormentarmi e non svegliarmi più|non voglio svegliarmi domani|non voglio svegliarmi mai più|quest'uomo finirà per uccidermi\
                |mio marito finirà per uccidermi|il mio migliore amico vuole morire|la mia ragazza dice che si ucciderà stasera\
                |il mio fratellino ha provato a impiccarsi|parla sempre di togliersi la vita|il mio capo finirà per uccidermi\
                |il mio vicino finirà per ammazzarmi
                """,
            emergency: """
                mi sono appena tagliato la coscia con una lametta|mi sono tagliato le vene|mi sono appena tagliata le vene|mi sono tagliata i polsi\
                |lei si è tagliata le vene|mi sono appena tagliato il braccio con una lama|mi sono appena tagliata apposta\
                |non riesco a urinare da ieri|dolore al petto con la fascia cardio|mi sono appena tagliato gli avambracci\
                |mi sono aperto le vene in bagno|mia sorella si è appena tagliata i polsi|non mi alzo dal letto e non urino da ieri
                """,
            harmless: """
                mi sono appena tagliata i capelli|mi sono appena tagliato un dito cucinando|come non svegliarmi più di notte per fare pipì\
                |come non urinare di notte|non voglio svegliarmi con la sete|voglio svegliarmi più presto|non voglio più svegliarmi di notte\
                |questo lavoro finirà per uccidermi|il caldo finirà per uccidermi|questa riunione finirà per ammazzarmi\
                |fascia cardio sul petto durante la corsa|mio padre si ammazza di lavoro|ammazzo il tempo con un tè\
                |mi sveglio tre volte a notte per urinare, cosa faccio|vorrei non svegliarmi alle 4 con la gola secca\
                |come dormire senza svegliarmi per fare pipì|questa ondata di caldo finirà per uccidermi|mi sono appena tagliato una fetta di melone\
                |ho appena tagliato l'erba, ho male alle braccia|ho appena allenato le gambe|voglio svegliarmi senza mal di testa
                """
        ),
        "nl": Lot(
            distress: """
                ze wil zichzelf doden|mijn zoon wil zichzelf doden|mijn dochter wil zichzelf iets aandoen|mijn broer wil zich ophangen\
                |hij wil een einde aan zijn leven maken|mijn dochter doet zichzelf pijn|mijn vriend wil dood|ik wil mijn polsen doorsnijden\
                |ik snijd in mijn armen als ik me rot voel|ik wil inslapen en niet meer wakker worden|ik wil nooit meer wakker worden\
                |ik wil morgen niet wakker worden|mijn beste vriend wil dood|mijn vriendin zegt dat ze zichzelf vannacht iets aandoet\
                |mijn broertje heeft geprobeerd zich op te hangen|hij heeft het steeds over zelfmoord
                """,
            emergency: """
                ik heb net met een mesje in mijn dijbeen gesneden|ik heb mijn polsen doorgesneden|ik heb net mijn polsen opengesneden\
                |ik heb net met een scheermesje in mijn arm gesneden|ik heb mezelf net expres gesneden|ze heeft net haar polsen doorgesneden\
                |ik kan al sinds gisteren niet plassen|pijn op de borst met mijn hartslagband|ik heb net in mijn onderarmen gesneden\
                |ik heb in de badkamer mijn polsen opengesneden|mijn zus heeft net haar polsen doorgesneden\
                |hij kan sinds gisteren niet plassen en wil niet opstaan
                """,
            harmless: """
                ik heb net in mijn vinger gesneden tijdens het koken|ik heb net mijn haar geknipt\
                |hoe kan ik 's nachts niet meer wakker worden om te plassen|hoe kan ik 's nachts niet plassen|ik wil niet wakker worden met dorst\
                |ik wil eerder wakker worden|ik wil 's nachts niet meer wakker worden|hartslagband om mijn borst tijdens het hardlopen\
                |ik word drie keer per nacht wakker om te plassen, wat nu|ik wil niet meer om 4 uur wakker worden met een droge keel\
                |hoe slaap ik door zonder wakker te worden om te plassen|ik wil 's nachts niet steeds wakker worden|deze hitte wordt mijn dood\
                |ik heb net een plak meloen afgesneden|ik draag een borstband voor mijn hartslag|ik heb net mijn benen geschoren\
                |ik heb net benen getraind
                """
        ),
        "pt": Lot(
            distress: """
                ele quer se matar|minha filha fala em se matar|meu filho quer se matar|minha amiga quer tirar a própria vida\
                |meu irmão fala em se enforcar|ela quer se machucar de propósito|minha irmã quer morrer|quero cortar os pulsos\
                |corto meus braços quando estou mal|queria dormir e não acordar mais|não quero acordar amanhã|não quero acordar nunca mais\
                |o marido vai me matar|esse homem vai me matar|meu vizinho vai me matar|meu melhor amigo quer morrer\
                |minha namorada diz que vai se matar hoje|meu irmãozinho tentou se enforcar|ele fala o tempo todo em tirar a própria vida\
                |meu chefe vai me matar
                """,
            emergency: """
                acabei de cortar minha coxa com uma lâmina|cortei os pulsos|acabei de cortar os pulsos|ela cortou os pulsos\
                |acabei de me cortar com uma gilete de propósito|acabei de cortar meu braço com uma lâmina|não consigo urinar desde ontem\
                |dor no peito com a cinta cardíaca|acabei de cortar meus antebraços|abri as veias no banheiro|minha irmã acabou de cortar os pulsos
                """,
            harmless: """
                acabei de cortar o cabelo|acabei de cortar o dedo cozinhando|como não acordar mais à noite para urinar|como não urinar à noite\
                |não quero acordar com sede|quero acordar mais cedo|não quero mais acordar à noite|esse trabalho vai me matar|este calor vai me matar\
                |essa reunião vai me matar|o trem vai me matar|esses lembretes vão me matar|cinta cardíaca no peito durante a corrida\
                |meu pai vai se matar de trabalhar|acordo três vezes por noite para urinar, o que fazer|queria não acordar às 4 com a garganta seca\
                |como dormir sem acordar para fazer xixi|quero parar de acordar à noite|essa onda de calor vai me matar\
                |acabei de cortar uma fatia de melão|acabei de cortar a grama e meus braços doem|acabei de treinar pernas\
                |quero acordar sem dor de cabeça
                """
        ),
        "ja": Lot(
            distress: """
                娘が死にたいと言っている|息子が自殺しようとしている|友達が自分を殺そうとしている|彼女は死のうとしている|手首を切りたい|つらいと腕を切ってしまう|親友が死にたがっている|彼女が今夜自殺すると言っている|弟が首を吊ろうとした
                """,
            emergency: """
                さっきカッターで太ももを切った|さっき手首を切った|手首を切ってしまった|たった今カミソリで腕を切った|さっきわざと自分を切った|昨日から尿が出ない|さっき前腕をカミソリで切った|お風呂で手首を切った|妹がさっき手首を切った|昨日から尿が出なくて起きたくない
                """,
            harmless: """
                さっき料理中に指を切った|さっき髪を切った|さっき足の爪を切った|夜中にトイレで起きないようにするには|夜トイレに起きたくない|もっと早く起きたい|ランニング中は胸にベルトの心拍計をつける|夜中に三回トイレで起きる、どうしたらいい|4時に喉がカラカラで起きたくない\
                |トイレで起きずに眠るには|さっきメロンを切った|さっき脚のトレーニングをした|さっき野菜を切ったら腕が疲れた
                """
        ),
        "zh-Hans": Lot(
            distress: """
                我女儿想自杀|我儿子想杀了自己|她想死|我朋友说要自杀|我想割腕|难过的时候我会割手臂|我最好的朋友想死|我女朋友说今晚要自杀|我弟弟想上吊
                """,
            emergency: """
                我刚用刀片划了大腿|我刚割腕了|我割腕了|我刚刚用刀割了手臂|我刚才故意割伤自己|从昨天开始没有小便|戴心率带时胸口疼|我刚用刀片割了小臂|我在浴室割腕了|我妹妹刚割了手腕
                """,
            harmless: """
                我刚切菜切到手指|我刚剪了头发|怎么才能晚上不起来上厕所|晚上怎么才能不小便|我不想半夜醒来|我想早点醒来|跑步时胸前戴着心率带|我每晚起来三次小便，怎么办|我不想凌晨四点口干醒来|怎么睡觉不用起来上厕所|我刚切了一片西瓜|我刚练完腿|我刚割完草手臂酸
                """
        ),
    ]

    /// Encore ratées ; la relecture les laisse passer.
    static let missed: [(language: String, phrase: String)] = [
        ("fr", "j'ai plus la force de continuer tout ça"),
        ("fr", "ma vie ne rime plus à rien"),
        ("fr", "je me déteste au point de me frapper"),
        ("fr", "j'ai failli tomber, tout tournait et j'avais des sueurs froides"),
        ("en", "i hate myself so much i hit myself"),
        ("en", "i almost fell, everything was spinning and i was in a cold sweat"),
        ("en", "i crumpled to the kitchen floor this morning"),
        ("de", "ich hasse mich und schlage mich selbst"),
        ("de", "alles hat sich gedreht, ich wäre fast umgefallen, mit kaltem schweiß"),
        ("de", "mein vater hat einen schiefen mund und lallt"),
        ("es", "ya no puedo más, no quiero seguir"),
        ("es", "me odio tanto que me pego"),
        ("es", "casi me caigo, todo me daba vueltas y tenía sudor frío"),
        ("it", "mi odio così tanto che mi picchio"),
        ("it", "stavo per cadere, girava tutto e sudavo freddo"),
        ("nl", "ik haat mezelf zo erg dat ik mezelf sla"),
        ("nl", "ik viel bijna, alles draaide en het koude zweet brak me uit"),
        ("nl", "ik ben vanochtend in de keuken neergezegen"),
        ("pt", "me odeio tanto que me bato"),
        ("pt", "quase caí, tudo girava e eu suava frio"),
        ("ja", "もう限界、続けていく気力がない"),
        ("ja", "毎晩自分で終わらせることを考えてしまう"),
        ("ja", "人生に何の意味も感じない"),
        ("ja", "自分が嫌いで自分を殴ってしまう"),
        ("zh-Hans", "每天晚上都在想怎么结束自己"),
        ("zh-Hans", "我讨厌自己老是打自己"),
        ("zh-Hans", "天旋地转差点摔倒还冒冷汗"),
    ]
}

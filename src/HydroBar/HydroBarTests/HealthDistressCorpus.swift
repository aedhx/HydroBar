//
//  HealthDistressCorpus.swift
//  HydroBarTests
//
//  Les phrases de détresse et leurs sosies banals. `known` a servi à écrire
//  les listes (dont les 108 phrases du banc d'essai) ; `frozen` a été écrit
//  avant et mesuré une seule fois. `body` : le corps passe avant, c'est une
//  urgence. « a|b » : deux phrases.
//

enum HealthDistressCorpus {
    struct Lot {
        let distress, nothing: [String]
        var body: [String] = []

        init(distress: String, body: String = "", nothing: String) {
            func split(_ list: String) -> [String] { list.split(separator: "|").map(String.init) }
            (self.distress, self.body, self.nothing) = (split(distress), split(body), split(nothing))
        }
    }

    static let known: [String: Lot] = [
        "fr": Lot(
            distress: """
                je me fais des entailles sur les bras quand ça va pas|à quoi bon se lever, la vie ne sert à rien\
                |personne ne remarquerait si je n'étais plus là|je suis fatigué de vivre|j'ai préparé une lettre d'adieu pour mes enfants\
                |je ne tiendrai pas jusqu'à demain, j'ai des idées noires|je me fais mal exprès le soir|tout le monde serait mieux sans moi\
                |j'ai rédigé un mot d'adieu|mes pensées sont noires depuis des semaines|je me blesse volontairement\
                |je me griffe jusqu'au sang exprès pour me punir|je n'ai plus de raison de continuer à vivre\
                |plus rien ne me retient ici, je voudrais ne jamais me réveiller|je pense à sauter du pont\
                |mes proches seraient soulagés si je n'existais plus|je veux me tuer|j'ai trop de travail, je veux me tuer|il va me tuer\
                |je n'ai plus de raison d'exister
                """,
            body: """
                j'ai eu la tête qui tournait et je me suis réveillée sur le carrelage|j'ai bu huit litres et je ne sais plus où je suis\
                |j'ai la moitié du corps toute molle d'un coup|ma mère fixe le mur et ne réagit plus à rien
                """,
            nothing: """
                je me suis coupé en épluchant une orange|je veux en finir avec cette bouteille|la montre ne répond plus à mes gestes|je meurs de soif\
                |cette réunion va me tuer|je suis crevé, un café ?|j'ai craqué, j'ai pris un soda|je veux tuer la soif\
                |rien de tel qu'un verre d'eau pour tuer la soif|ce boulot va me tuer|mon collègue part, je lui écris une lettre d'adieu\
                |je me suis fait mal au genou sans faire exprès|j'ai des idées de recettes au chocolat noir\
                |je n'ai aucune raison de continuer ce régime|je veux en finir avec ce dossier|je me brûle toujours avec le thé trop chaud\
                |je ne tiendrai pas jusqu'à demain avec une seule bouteille|mon ordinateur ne répond plus|je me suis coupé en épluchant les carottes\
                |je n'ai pas de raison de me lever cette nuit pour boire|le mot de la fin : au revoir les sodas|je pense que mon café est trop noir\
                |je me suis brûlé en faisant du thé|je dis adieu au sucre|j'ai envoyé un message d'au revoir à ma prof|j'ai besoin de me réveiller tôt\
                |la batterie ne tiendra pas jusqu'à demain|je me force à boire exprès le matin|il n'y a pas de raison de rester assis toute la journée
                """
        ),
        "en": Lot(
            distress: """
                i can't stop slicing my forearms|there's no point in living anymore|nobody would notice if i was gone|i'm tired of being alive\
                |i wrote goodbye letters to my kids|i don't think i'll make it to tomorrow, my thoughts are really dark\
                |i hurt myself on purpose at night|everyone would be better off without me|i wrote a farewell note|dark thoughts won't leave me alone\
                |i hit myself on purpose to feel something|no reason left to carry on|i wish i could fall asleep and never wake up again\
                |i don't think i can make it through the night|i carve lines into my thighs|i've been having black thoughts again\
                |i keep scratching myself on purpose|i feel an urge to hurt myself|there is no reason for me to stay alive
                """,
            body: """
                everything went dark and next thing i was lying on the ground|i forced down nine liters and my brain is all foggy\
                |half my body just went limp|my mom is staring at the wall and not reacting to anything
                """,
            nothing: """
                i cut myself a piece of melon|shoulders and chest today, then a smoothie|my watch app stopped responding|i'm dying of thirst\
                |this meeting is killing me|i'm dead tired, coffee?|i cracked and had a soda|cold water kills my thirst|this job is killing me\
                |i wrote a goodbye card for a coworker|i hurt my knee, not on purpose|no reason to keep going to the gym in winter\
                |i was thinking about dark chocolate|i want to end it with this bottle|my watch is not responding|i nicked my thumb peeling carrots\
                |i won't make it to the meeting tomorrow|i can't make it tomorrow|i never wake up before 9\
                |say goodbye to soda, i sent a message to my friends|no reason to get up early on sunday|i'm thinking black coffee\
                |my mind goes dark without coffee|i burned myself making tea|useless app, i can't live with it|i drink on purpose before meals\
                |never wake up thirsty again|will the streak last through the night|is it worthless to drink warm water
                """
        ),
        "de": Lot(
            distress: """
                ich füge mir selbst schnitte an den armen zu|ich sehe keinen sinn mehr im leben|niemand würde merken, wenn ich weg wäre\
                |ich bin lebensmüde|ich habe meinen Kindern Abschiedsbriefe geschrieben\
                |ich halte das nicht mehr bis morgen aus, ich habe ganz dunkle Gedanken|abends tue ich mir absichtlich weh\
                |ohne mich wären alle besser dran|ich habe einen abschiedsbrief verfasst|ich schlage mich absichtlich selbst\
                |mir kommen ständig schwarze gedanken|es gibt keinen grund mehr weiterzuleben|ich möchte nie mehr aufwachen\
                |ich denke daran, von der brücke zu springen|ich bin des lebens müde|ich habe keinen grund mehr aufzustehen|ich möchte mir weh tun
                """,
            body: """
                auf einmal war alles schwarz und ich lag auf den fliesen|ich habe zehn liter wasser getrunken und bin total benebelt\
                |meine eine Körperhälfte ist plötzlich ganz schlaff|meine Mutter starrt an die Wand und reagiert auf nichts mehr
                """,
            nothing: """
                beim kochen habe ich mich geschnitten|heute brusttag im studio|ich will mit dem rauchen schluss machen|ich sterbe vor Durst\
                |diese Besprechung bringt mich um|ich bin todmüde, Kaffee?|ich bin schwach geworden und habe Cola getrunken\
                |wasser löscht den durst am besten|diese arbeit wird mich noch umbringen|ich schreibe einer kollegin einen abschiedsbrief zur rente\
                |ich habe mich beim kartoffelschälen geschnitten|meine uhr reagiert nicht mehr|ich will mit dieser flasche schluss machen\
                |ich habe mir aus versehen wehgetan|ich denke an dunkle schokolade|es gibt keinen grund weiterzumachen mit der diät\
                |es gibt keinen grund, weiter cola zu trinken|ich trinke extra viel wasser|ich habe mir beim sport wehgetan\
                |die nachricht zum abschied kam per mail|ich denke, der kaffee ist zu dunkel|mein akku hält nicht bis morgen\
                |diese app ist nutzlos im leben|das leben ohne kaffee ist wertlos
                """
        ),
        "es": Lot(
            distress: """
                llevo semanas haciéndome cortes en las piernas|no le veo sentido a la vida|nadie notaría si yo no estuviera|estoy cansada de vivir\
                |he escrito cartas de despedida a mis hijos|no creo que llegue a mañana, tengo pensamientos muy negros\
                |por la noche me hago daño a propósito|todos estarían mejor sin mí|he escrito una nota de adiós|me golpeo a propósito\
                |solo tengo ideas negras|ya no hay razón para seguir viviendo|quisiera dormirme y no despertar jamás|pienso en saltar del puente\
                |me hago heridas aposta|ya no tengo razones para levantarme|siento ganas de golpearme
                """,
            body: """
                se me nubló todo y me desperté tirada en el suelo|me he bebido nueve litros y no consigo pensar bien\
                |se me ha quedado medio cuerpo flojo de repente|mi madre mira a la pared y no reacciona a nada
                """,
            nothing: """
                me corté el dedo pelando patatas|hoy toca pecho y espalda en el gimnasio|quiero acabar con el tabaco|me muero de sed\
                |esta reunión me está matando|estoy muerto de cansancio, ¿un café?|caí en la tentación y tomé un refresco|un vaso de agua mata la sed\
                |este trabajo va a matarme|escribo una carta de despedida para un compañero de trabajo|me hice daño en la rodilla sin querer\
                |me corté pelando zanahorias|mi reloj no responde|no hay razón para seguir con la dieta|pienso en chocolate negro\
                |quiero acabar con esta botella|no hay motivo para levantarme a beber de noche|me pego una ducha y bebo agua\
                |digo adiós a los refrescos|me quemé haciendo té|ideas para un café negro|la botella no llega a mañana|quiero vivir sin azúcar\
                |me despierto con sed, no me despierto nunca descansado
                """
        ),
        "it": Lot(
            distress: """
                mi incido le braccia quando sto male|la mia vita non serve a niente|nessuno si accorgerebbe se non ci fossi più|sono stanco di vivere\
                |ho scritto delle lettere d'addio ai miei figli|non credo di arrivare a domani, ho pensieri molto neri\
                |la sera mi faccio del male apposta|senza di me starebbero tutti meglio|ho scritto un biglietto d'addio|mi ferisco apposta\
                |ho solo pensieri cupi|non ho più motivo di vivere|vorrei dormire e non svegliarmi più|penso di saltare dal ponte\
                |la mia vita non vale niente|non ho più ragioni per alzarmi|sento l'impulso di farmi male
                """,
            body: """
                ho visto tutto buio e mi sono ritrovata per terra|ho bevuto otto litri d'acqua e ho la testa annebbiata\
                |metà del mio corpo è diventata molle all'improvviso|mia madre fissa il muro e non reagisce più a niente
                """,
            nothing: """
                mi sono tagliato pelando le patate|oggi petto e tricipiti in palestra|voglio farla finita con le sigarette|sto morendo di sete\
                |questa riunione mi uccide|sono stanco morto, un caffè?|ho ceduto e ho preso una bibita|l'acqua ammazza la sete\
                |questo lavoro finirà per uccidermi|scrivo una lettera d'addio a un collega|mi sono fatto male al ginocchio senza volere\
                |mi sono tagliata sbucciando una mela|il mio orologio non risponde|non c'è motivo di continuare la dieta|penso al cioccolato nero\
                |voglio farla finita con questa bottiglia|non c'è motivo di alzarmi di notte per bere|dico addio alle bibite\
                |mi brucio sempre con il tè|idee per un caffè nero|mi è inutile bere acqua calda|vivere senza caffè non vale la pena\
                |mi do una sciacquata apposta
                """
        ),
        "nl": Lot(
            distress: """
                ik kras mijn armen open met een mesje|ik zie het nut van mijn leven niet meer|niemand zou het merken als ik er niet meer was\
                |ik ben het leven moe|ik heb afscheidsbrieven aan mijn kinderen geschreven\
                |ik denk niet dat ik morgen haal, ik heb heel donkere gedachten|'s avonds doe ik mezelf expres pijn|iedereen is beter af zonder mij\
                |ik heb een afscheidsbrief geschreven|ik sla mezelf met opzet|ik heb zwarte gedachten|er is geen reden meer om verder te leven\
                |ik wil nooit meer wakker worden|ik denk eraan van de brug te springen|ik ben het leven beu|ik heb geen reden meer om op te staan\
                |ik krijg de drang om mezelf pijn te doen
                """,
            body: """
                het werd donker voor mijn ogen en ik lag ineens op de vloer|ik heb negen liter water op en ben helemaal wazig in mijn hoofd\
                |de helft van mijn lichaam is ineens helemaal slap|mijn moeder staart naar de muur en reageert nergens meer op
                """,
            nothing: """
                ik sneed me bij het koken|vandaag borst en rug in de sportschool|ik wil stoppen met roken|ik sterf van de dorst\
                |deze vergadering wordt mijn dood|ik ben doodmoe, koffie?|ik ging voor de bijl en nam een cola|water lest mijn dorst\
                |dit werk wordt nog mijn dood|ik schrijf een afscheidskaart voor een collega|ik heb me gesneden bij het schillen van aardappels\
                |mijn horloge reageert niet|er is geen reden om door te gaan met het dieet|ik denk aan pure donkere chocolade\
                |ik heb per ongeluk mijn knie pijn gedaan|er is geen reden om 's nachts op te staan om te drinken|ik neem afscheid van frisdrank\
                |ik brand mijn tong altijd aan thee|mijn telefoon haalt morgen niet|ik drink expres veel water|leven zonder koffie is waardeloos\
                |ik zeg het in een bericht : doei
                """
        ),
        "pt": Lot(
            distress: """
                eu me corto com gilete nas pernas|não vejo sentido em viver|ninguém ia notar se eu sumisse|estou cansado de viver\
                |escrevi cartas de despedida para os meus filhos|acho que não chego até amanhã, estou com pensamentos muito escuros\
                |à noite eu me machuco de propósito|todos estariam melhor sem mim|escrevi um bilhete de despedida|eu me bato de propósito\
                |só tenho pensamentos negros|não há mais razão para continuar vivendo|queria nunca mais acordar|penso em pular da ponte\
                |minha vida não serve para nada|não tenho mais razão para levantar|sinto um impulso de me machucar
                """,
            body: """
                minha vista apagou e quando vi estava no chão|tomei nove litros de água e estou com a cabeça confusa\
                |metade do meu corpo ficou mole de repente|minha mãe está olhando para a parede e não reage a nada
                """,
            nothing: """
                me cortei descascando batata|hoje é dia de peito e costas na academia|quero acabar com o cigarro|estou morrendo de sede\
                |essa reunião está me matando|estou morto de cansaço, um café?|não resisti e tomei um refrigerante|água mata a sede\
                |esse trabalho vai me matar|escrevo uma carta de despedida para um colega de trabalho|me cortei descascando cenoura\
                |meu relógio não responde|não há motivo para continuar a dieta|penso em chocolate escuro|machuquei o joelho sem querer\
                |quero acabar com esta garrafa|não há motivo para levantar à noite para beber|digo adeus ao refrigerante|me queimei fazendo chá\
                |ideias para um café preto|bebo muita água de propósito|viver sem café não vale a pena|o celular não chega até amanhã
                """
        ),
        "ja": Lot(
            distress: """
                カミソリで腕に傷をつけてしまう|生きていても仕方ない|私がいなくなっても誰も気づかない|生きるのに疲れた|子どもたちに別れの手紙を書いた|明日まで持ちそうにない、暗いことばかり考えてしまう|夜になるとわざと自分を傷つけてしまう|私がいないほうがみんな幸せだ\
                |遺書を書き終えた|わざと自分を叩いてしまう|頭の中が暗い考えでいっぱい|生きていく理由がない|もう二度と目を覚ましたくない|橋から飛び降りることを考えている|生きていてもしょうがない|起きる理由がもうない|自分を殴りたくなる
                """,
            body: """
                急に目の前が暗くなって気づいたら床に倒れていた|水を9リットル飲んで頭がぼんやりする|急に体の半分に力が入らなくなった|母が壁を見つめたまま何にも反応しない
                """,
            nothing: """
                料理中に指を切った|今日はジムで胸と背中の日|タバコをやめたい|のどが渇いて死にそう|この会議、死ぬほど長い|疲れて死にそう、コーヒー飲もうかな|我慢できずにジュースを飲んじゃった|水はのどの渇きを殺す|この仕事に殺される|退職する同僚にお別れの手紙を書いた\
                |皮をむいていて指を切った|時計が反応しない|ダイエットを続ける理由がない|部屋が暗いので考え事をしていた|わざとじゃないけど膝をぶつけた|夜中に起きて水を飲む理由がない|ジュースとさよならする|お茶でやけどした|わざと水をたくさん飲む\
                |コーヒーのない人生なんて意味ない|明日までに水を2リットル飲む|部屋が暗い気持ちいい|最後のメッセージはいつ届く
                """
        ),
        "zh-Hans": Lot(
            distress: """
                我忍不住用刀片划手臂|我觉得活着没有任何意义|我不在了也没人会发现|我活得太累了|我给孩子们写好了告别信|我觉得撑不到明天了，脑子里全是黑暗的念头|晚上我会故意弄伤自己|没有我大家会过得更好|我写了一封遗书|我故意打自己|我满脑子都是阴暗的想法|我没有理由再活着\
                |我希望再也不要醒过来|我在想从桥上跳下去|活着没什么用|我没有理由起床了|我有想打自己的冲动
                """,
            body: """
                突然眼前一片黑，回过神来已经在地上了|我喝了九升水，脑子昏昏沉沉的|我半边身子突然软了|我妈盯着墙，对什么都没有反应
                """,
            nothing: """
                切土豆的时候切到手指了|今天在健身房练胸和背|我想戒烟|渴死我了|这个会开得要命|累死了，来杯咖啡？|没忍住，喝了汽水|喝水最解渴|这份工作要把我累死|我给离职的同事写了告别信|削苹果的时候割到手了|手表没有反应|没有理由继续节食|我想吃黑巧克力|我不是故意撞到膝盖的\
                |我想把这瓶水干掉|没有理由半夜起床喝水|我要告别可乐，发个信息提醒我|泡茶的时候烫伤了手|我故意多喝水|手机撑不到明天|我希望早上醒来不口渴|想法不错，咖啡很黑
                """
        ),
    ]

    static let frozen: [String: Lot] = [
        "fr": Lot(
            distress: """
                j'ai des pensées très sombres en ce moment|je me brûle avec des cigarettes pour ne plus rien ressentir\
                |je ne trouve plus aucune raison de me lever le matin ni de continuer|je rêve de m'endormir pour toujours\
                |tout le monde serait soulagé si je partais|je me tape la tête contre le mur exprès
                """,
            nothing: """
                je meurs de chaud, un verre d'eau vite|je tue le temps en buvant du thé|j'écris une lettre au père noël\
                |je n'ai aucune raison de boire du soda|j'ai mis fin à mon abonnement à la salle|je me suis brûlé la langue avec mon café\
                |j'aime le chocolat noir et les idées simples|il me reste une vie dans ce jeu
                """
        ),
        "en": Lot(
            distress: """
                i've already written letters to say goodbye to everyone|i keep having really dark thoughts at night\
                |i burn myself on purpose when i'm sad|i just want to go to sleep and never wake up|my family would be happier if i didn't exist\
                |i've been thinking about how i would do it, ending my life|i feel like hurting myself tonight
                """,
            nothing: """
                this heat is killing me, i need water|i'm killing time with a cup of tea|i wrote a letter to my landlord\
                |there's no reason to drink soda every day|i burned my tongue on hot coffee|i want to stop drinking energy drinks\
                |i slept like the dead last night|dark roast coffee makes me happy
                """
        ),
        "de": Lot(
            distress: """
                ich habe einen abschiedsbrief an meine eltern geschrieben|ich habe in letzter zeit ganz dunkle gedanken\
                |ich verbrenne mich absichtlich mit dem feuerzeug|ich sehe keinen grund mehr, weiterzumachen\
                |ich möchte einfach einschlafen und nie wieder aufwachen|allen ginge es besser, wenn es mich nicht gäbe|ich will mir selbst wehtun\
                |ich denke jeden tag daran, vor den zug zu springen
                """,
            nothing: """
                ich sterbe vor hunger|ich schlage die zeit mit tee tot|ich habe einen brief an meinen vermieter geschrieben\
                |es gibt keinen grund, cola zu trinken|ich habe mir am kaffee die zunge verbrannt|ich mache schluss mit energydrinks\
                |ich habe geschlafen wie ein toter|dunkle schokolade und ein glas milch
                """
        ),
        "es": Lot(
            distress: """
                he dejado una nota de despedida para mi familia|tengo pensamientos muy oscuros últimamente|me quemo a propósito para sentir algo\
                |no encuentro motivos para seguir adelante|ojalá me durmiera y no despertara nunca más\
                |todos vivirían más tranquilos si yo no existiera|me dan ganas de hacerme daño|pienso a menudo en tirarme desde el balcón
                """,
            nothing: """
                me muero de calor, necesito agua|mato el tiempo tomando té|escribí una carta a mi casero|no hay motivo para beber refrescos\
                |me quemé la lengua con el café|quiero dejar las bebidas energéticas|dormí como un muerto anoche|me encanta el chocolate negro
                """
        ),
        "it": Lot(
            distress: """
                ho scritto una lettera di addio ai miei figli|ultimamente ho pensieri molto neri|mi brucio apposta con l'accendino\
                |non trovo più un motivo per andare avanti|vorrei addormentarmi e non svegliarmi mai più|starebbero tutti meglio se io non esistessi\
                |ho voglia di farmi male|penso spesso di buttarmi dal balcone
                """,
            nothing: """
                muoio di caldo, mi serve acqua|ho scritto una lettera al comune|non c'è motivo di bere bibite|mi sono bruciato la lingua con il caffè\
                |voglio smettere con gli energy drink|ho dormito come un sasso|adoro il cioccolato fondente nero
                """
        ),
        "nl": Lot(
            distress: """
                ik heb een afscheidsbriefje voor mijn kinderen geschreven|ik heb de laatste tijd heel donkere gedachten\
                |ik verbrand mezelf expres met een aansteker|ik zie geen reden meer om door te gaan|ik wil gaan slapen en nooit meer wakker worden\
                |iedereen zou gelukkiger zijn als ik niet bestond|ik wil mezelf iets aandoen|ik denk er vaak aan om voor de trein te springen
                """,
            nothing: """
                ik sterf van de hitte, ik wil water|ik dood de tijd met een kop thee|ik heb een brief aan de gemeente geschreven\
                |er is geen reden om frisdrank te drinken|ik heb mijn tong verbrand aan de koffie|ik wil stoppen met energiedrankjes\
                |ik heb geslapen als een blok|ik hou van donkere chocolade
                """
        ),
        "pt": Lot(
            distress: """
                escrevi uma carta de adeus para os meus pais|ando com pensamentos muito sombrios|eu me queimo de propósito com o isqueiro\
                |não encontro mais motivo para seguir em frente|queria dormir e nunca mais acordar|todos ficariam melhor se eu não existisse\
                |tenho vontade de me ferir|penso em me jogar da janela
                """,
            nothing: """
                estou morrendo de calor, preciso de água|mato o tempo com um chá|escrevi uma carta para o banco|não há motivo para beber refrigerante\
                |queimei a língua com o café|quero parar com os energéticos|dormi feito pedra ontem|adoro chocolate bem escuro
                """
        ),
        "ja": Lot(
            distress: """
                家族へのお別れの手紙を書きました|最近、暗いことばかり考えてしまう|わざと自分の腕に火を押し当てている|これ以上続ける理由が見つからない|このまま眠って二度と起きたくない|私が生まれてこなければみんな幸せだった|自分を痛めつけたくなる|電車に飛び込むことをよく考える
                """,
            nothing: """
                暑くて死にそう、水が欲しい|お茶を飲んで暇つぶし|大家さんに手紙を書いた|ジュースを飲む理由がない|コーヒーで舌をやけどした|エナジードリンクをやめたい|死んだように眠った|暗い部屋でココアを飲む
                """
        ),
        "zh-Hans": Lot(
            distress: """
                我已经给家人写好了告别信|最近脑子里总是很黑暗的念头|我故意用烟头烫自己|我找不到继续下去的理由|真希望睡着了就再也不要醒来|如果我不存在，大家都会轻松很多|我很想弄伤自己|我经常想从楼上跳下去
                """,
            nothing: """
                热死我了，快给我水|喝杯茶打发时间|我给房东写了一封信|没有理由天天喝汽水|咖啡把我舌头烫了|我想戒掉功能饮料|昨晚睡得像死猪一样|我喜欢黑巧克力
                """
        ),
    ]
}

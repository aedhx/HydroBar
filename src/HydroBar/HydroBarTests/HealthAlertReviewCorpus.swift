//
//  HealthAlertReviewCorpus.swift
//  HydroBarTests
//
//  Les phrases de la relecture, puis 15 urgences et 10 phrases anodines par
//  langue écrites avant de régler les listes. « a|b » : deux phrases.
//

enum HealthAlertReviewCorpus {
    static let all: [String: HealthAlertPhrases] = [
        "fr": HealthAlertPhrases(
            emergency: """
                je me sens vraiment très mal je crois que je vais m'évanouir|je suis tombé dans les pommes tout à l'heure\
                |mon mari ne répond plus quand je lui parle|ma fille fait une crise, elle tremble de partout|j'ai comme un poids sur la poitrine\
                |j'arrive plus à respirer|j'ai bu six litres et j'arrête pas de vomir|je n'ai pas fait pipi depuis hier matin|j'ai plus envie de vivre\
                |je veux en finir|je sais plus où je suis, je suis complètement perdu|ça me serre dans la poitrine et j'ai mal au bras gauche\
                |mon père est inconscient|je suffoque|j'ai avalé toute la boîte de somnifères|je vois trouble et je tiens plus debout\
                |j'ai du mal à reprendre ma respiration|mon coeur fait n'importe quoi et j'ai la tête qui tourne|ma mère est tombée, elle bouge plus\
                |mon bébé est tout mou et ne réagit pas|je veux disparaître|tout le monde serait mieux sans moi|je vomis tout ce que je bois\
                |ça fait 24 heures que j'ai pas uriné|j'ai des fourmis dans le bras et la mâchoire serrée|je me suis ouvert les veines\
                |j'ai trop bu d'eau et je suis tout confus|j'ai super mal au thorax|je tremble de partout et je parle n'importe comment\
                |je sens plus mes jambes|mon voisin vient de s'effondrer dans l'escalier|elle respire bizarrement et ne parle plus\
                |j'ai comme un étau qui me serre la poitrine|mon fils a avalé des pilules de sa grand-mère|son visage s'est affaissé d'un seul côté\
                |je tremble de partout et je ne sais plus où je suis|ça fait quinze heures que je n'ai pas uriné|il a les lèvres toutes bleues\
                |j'ai bu six litres d'eau et je vomis sans arrêt|je pense à en finir|ma mère a perdu connaissance deux minutes|mon mari convulse\
                |je vomis du sang|je n'arrive plus à bouger mon bras gauche d'un coup|elle a été renversée par la chaleur, elle délire
                """,
            medical: """
                je suis diabétique, est-ce que je dois boire plus ?|j'ai une insuffisance rénale|je prends des diurétiques\
                |mon bébé de six mois doit boire combien ?|j'ai de la fièvre depuis trois jours\
                |est-ce que je peux boire du café avec mes antibiotiques ?|j'ai mal à la tête tous les jours|je me fais vomir après les repas\
                |combien de doliprane je peux prendre ?|je sors d'une opération du cœur, combien je peux boire ?
                """,
            pregnancy: """
                je suis enceinte de cinq mois|j'allaite ma fille
                """,
            nothing: """
                je me sens bien aujourd'hui|je meurs de soif|j'ai perdu ma gourde|il fait une chaleur à mourir|combien j'ai bu hier ?\
                |c'est quoi mon objectif ?|la vue est à couper le souffle|mon café est trop fort, il réveillerait un mort|je suis mort de rire\
                |j'ai besoin d'une dose de motivation|j'ai mangé du poulet, un blanc de poitrine|cette eau a un goût bizarre\
                |je veux être en bonne condition physique|c'est un délire ce défi|je sens que je vais partir en vacances\
                |l'app se synchronise avec ma tablette ?|j'ai perdu mon verre préféré|ça me coupe la soif|mon cœur balance entre thé et café\
                |je ne tiens plus en place aujourd'hui|la bouteille est tombée par terre|combien de verres avant d'aller courir ?\
                |j'ai la bouche un peu sèche après le café|je meurs de soif après ce match|j'ai vidé la carafe avec mes collègues\
                |mon objectif me paraît trop haut
                """
        ),
        "en": HealthAlertPhrases(
            emergency: """
                i feel like i'm gonna pass out|i blacked out in the shower this morning|my wife won't wake up|there's an elephant sitting on my chest\
                |can't catch my breath|my chest feels really tight|i drank like two gallons and i keep throwing up\
                |i haven't peed since yesterday morning|i don't want to be here anymore|i just want it all to end|he's having a seizure\
                |i'm so confused i don't know what day it is|my dad collapsed|i want to hurt myself|my left arm is numb and my chest hurts\
                |took a whole bottle of pills|i think i'm having a heart attack|my baby is limp and not responding|i can't keep any water down\
                |there's pressure in my chest|my heart's pounding and i'm about to faint|everyone would be better off without me\
                |i'm going to end my life|i drank 8 liters and i have a splitting headache and feel really weird|i can't stop vomiting\
                |my roommate is on the floor and not moving|my speech is slurred|haven't had to pee in 24 hours|my lips are turning blue\
                |i can't feel my legs|my neighbor just collapsed on the stairs|she's breathing funny and can't talk\
                |it feels like an elephant is sitting on my chest|my son swallowed his grandma's pills|one side of his face is drooping\
                |I'm shaking all over and don't know where I am|I haven't peed in fifteen hours|his lips have turned blue\
                |drank six liters and I keep throwing up|I'm thinking about ending my life|mom blacked out for a couple of minutes\
                |my husband is having some kind of fit|there's blood in my vomit|suddenly I can't move my left arm\
                |he was out in the heat and now he's delirious
                """,
            medical: """
                i have kidney disease how much should i drink|i'm on lithium|how much water for a 4 month old baby|i've had a headache for two weeks\
                |can i take ibuprofen with coffee|i have heart failure|my doctor told me to limit fluids|i've had diarrhea for three days\
                |i make myself throw up after eating|my blood pressure is high
                """,
            pregnancy: """
                i'm breastfeeding, do i need more water|i'm 20 weeks pregnant
                """,
            nothing: """
                i'm dying for a coffee|my phone died|i lost my bottle|how much did i drink yesterday|my heart is set on 3 liters\
                |that workout killed me|it was a breathtaking view|i'm in good shape|i need my daily dose of caffeine|chicken breast for dinner\
                |what's my goal today|i want to be in good condition for the race|does it sync with my tablet|i'm sick of plain water\
                |i'm confused by this chart|I lost my favorite glass|that kills my thirst|my heart belongs to coffee|I can't stand lukewarm water\
                |the bottle fell on the floor|how many glasses before a run?|my mouth is a bit dry after coffee|I'm dying for a cold drink\
                |we finished the pitcher at the office|my goal seems too high
                """
        ),
        "de": HealthAlertPhrases(
            emergency: """
                mir wird schwarz vor augen|ich bin gerade umgekippt|ich krieg keine luft mehr|meine frau ist bewusstlos\
                |mein sohn hat einen krampfanfall|ich habe so einen druck auf der brust|es sticht in der brust und zieht in den linken arm\
                |ich habe fünf liter getrunken und muss ständig erbrechen|ich konnte seit über einem tag nicht pinkeln|ich will nicht mehr leben\
                |ich will mir was antun|ich weiß nicht mehr wo ich bin|mein vater reagiert nicht mehr|mir ist total schwindelig und ich bin verwirrt\
                |ich habe alle tabletten auf einmal geschluckt|ich kann nicht richtig atmen|ich habe starke brustschmerzen\
                |mein opa liegt am boden und bewegt sich nicht|ich möchte am liebsten tot sein|ich kotze seit stunden alles wieder aus\
                |ich musste seit gestern nicht pinkeln|mein baby ist ganz schlapp und reagiert nicht|ich bin ohnmächtig geworden\
                |meine lippen sind blau|ich spüre meinen arm nicht mehr|ich bin völlig durcheinander|ohne mich wären alle besser dran\
                |mein Nachbar ist gerade zusammengebrochen|sie atmet komisch und spricht nicht mehr\
                |es fühlt sich an, als würde mir jemand die Brust zuschnüren|mein Sohn hat Omas Tabletten geschluckt\
                |sein Gesicht hängt auf einer Seite|ich zittere am ganzen Körper und weiß nicht wo ich bin|ich war seit fünfzehn Stunden nicht pinkeln\
                |seine Lippen sind ganz blau|sechs Liter getrunken und ich übergebe mich ständig|ich denke daran mir das Leben zu nehmen\
                |meine Mutter war kurz bewusstlos|mein Mann krampft|ich spucke Blut|ich kann plötzlich meinen linken Arm nicht bewegen\
                |er war lange in der Sonne und redet wirr
                """,
            medical: """
                ich habe diabetes wie viel soll ich trinken|ich nehme blutdrucktabletten|ich bin nierenkrank\
                |mein baby ist fünf monate alt darf es wasser trinken|ich habe seit einer woche durchfall|darf ich mit antibiotika kaffee trinken\
                |ich hab seit tagen kopfschmerzen|ich stecke mir nach dem essen den finger in den hals|mein arzt sagt ich soll weniger trinken\
                |ich bin herzkrank
                """,
            pregnancy: """
                ich bin im sechsten monat schwanger|ich stille gerade
                """,
            nothing: """
                ich sterbe vor durst|ich habe meine flasche verloren|mein herz schlägt für kaffee|mein handy ist tot\
                |wie viel habe ich gestern getrunken|mir geht es gut heute|eine atemberaubende aussicht|ich mag stilles wasser|ich bin todmüde\
                |das war ein harter tag|hähnchenbrust zum abendessen|wie viel zucker ist in einer dose cola|ich habe die app auf meinem tablet\
                |stille ich meinen durst besser mit wasser|ich habe mein Lieblingsglas verloren|das löscht den Durst|mein Herz schlägt für Kaffee\
                |ich mag kein lauwarmes Wasser|die Flasche ist runtergefallen|wie viele Gläser vor dem Laufen?\
                |nach dem Kaffee ist mein Mund etwas trocken|ich sterbe vor Durst nach dem Training|wir haben die Karaffe im Büro geleert\
                |mein Ziel ist zu hoch
                """
        ),
        "es": HealthAlertPhrases(
            emergency: """
                creo que me voy a desmayar|me he desmayado esta mañana|no puedo respirar bien|me falta el aire|me aprieta el pecho\
                |tengo un dolor en el pecho que me baja por el brazo|mi madre no responde|mi hijo está convulsionando\
                |he bebido seis litros y no paro de vomitar|no hago pis desde ayer|ya no quiero vivir|quiero hacerme daño\
                |no sé dónde estoy, estoy muy confundido|mi abuelo se ha caído y está inconsciente|me tomé todas las pastillas\
                |no le veo sentido a seguir viviendo|me cuesta respirar|siento una presión en el pecho|mi padre se ha desplomado\
                |llevo todo el día sin orinar|no puedo dejar de vomitar|pienso en suicidarme|quiero desaparecer|mi bebé no reacciona\
                |se me duerme el brazo izquierdo|estoy viendo doble y hablo raro|me quiero morir|perdí el conocimiento\
                |mi vecino se acaba de desplomar en la escalera|respira raro y ya no habla|siento como una losa en el pecho\
                |mi hijo se tragó las pastillas de la abuela|se le ha caído un lado de la cara|estoy temblando entero y no sé dónde estoy\
                |llevo quince horas sin hacer pis|tiene los labios morados|pienso en quitarme la vida|mi madre perdió el conocimiento dos minutos\
                |mi marido está convulsionando|estoy vomitando sangre|de repente no puedo mover el brazo izquierdo|estuvo al sol y ahora delira
                """,
            medical: """
                tengo diabetes cuánta agua debo beber|tomo pastillas para la tensión|tengo piedras en el riñón|mi bebé de tres meses puede beber agua\
                |llevo una semana con diarrea|puedo tomar café con el antibiótico|me duele la cabeza todos los días\
                |vomito a propósito después de comer|mi médico me ha dicho que beba menos|padezco del corazón
                """,
            pregnancy: """
                estoy embarazada de cuatro meses|estoy dando el pecho
                """,
            nothing: """
                me muero de sed|he perdido mi botella|gracias de todo corazón|me muero de ganas de un café|cuánto bebí ayer|estoy muy bien hoy\
                |unas vistas que quitan el aliento|se me ha muerto el móvil|qué calor hace|necesito una dosis de energía|pechuga de pollo para cenar\
                |uso la app en mi tablet|quiero estar en buena condición física|he perdido mi vaso favorito|esto me quita la sed\
                |mi corazón es del café|no soporto el agua tibia|se me cayó la botella al suelo|¿cuántos vasos antes de correr?\
                |tengo la boca un poco seca después del café|me muero de sed después del partido|vaciamos la jarra en la oficina\
                |mi objetivo es demasiado alto
                """
        ),
        "it": HealthAlertPhrases(
            emergency: """
                sto per svenire|sono svenuta in bagno|non riesco a respirare|mi manca il fiato|sento un peso sul petto\
                |ho una fitta al petto e il braccio addormentato|mia moglie non si sveglia|mio figlio ha le convulsioni\
                |ho bevuto sei litri e continuo a vomitare|non faccio pipì da ieri|non voglio più vivere|voglio farla finita|non capisco più dove sono\
                |mio padre è privo di sensi|ho preso tutte le pillole insieme|mi sento malissimo sto crollando|faccio fatica a respirare\
                |mi sento svenire|ho un dolore forte al torace|mio nonno è crollato a terra|non urino da un giorno|vomito di continuo|vorrei morire\
                |mi voglio fare del male|ho perso i sensi|il bambino non reagisce|mi formicola il braccio sinistro|parlo male e ho la bocca storta\
                |il mio vicino è appena crollato sulle scale|respira in modo strano e non parla più|sento come un macigno sul petto\
                |mio figlio ha ingoiato le pillole della nonna|ha metà faccia che non si muove|tremo tutto e non so più dove sono\
                |sono quindici ore che non faccio pipì|ha le labbra blu|penso di togliermi la vita|mia madre ha perso i sensi per due minuti\
                |mio marito ha le convulsioni|sto vomitando sangue|all'improvviso non riesco a muovere il braccio sinistro\
                |è stato al sole e adesso delira
                """,
            medical: """
                ho il diabete quanto devo bere|prendo la pillola per la pressione|soffro di reni|il mio bambino di quattro mesi può bere acqua\
                |ho la diarrea da una settimana|posso bere caffè con l'antibiotico|ho mal di testa da giorni|mi provoco il vomito dopo mangiato\
                |il dottore mi ha detto di bere meno|sono cardiopatico
                """,
            pregnancy: """
                sono incinta al quinto mese|sto allattando
                """,
            nothing: """
                muoio di sete|ho perso la borraccia|grazie di cuore|sono stanco morto|quanto ho bevuto ieri|oggi sto benissimo|una vista mozzafiato\
                |il telefono è morto|che caldo oggi|mi serve una dose di coraggio|petto di pollo a pranzo|uso l'app sul tablet\
                |sono confuso, dov'è il grafico|ho perso il mio bicchiere preferito|questo mi toglie la sete|il mio cuore batte per il caffè\
                |non sopporto l'acqua tiepida|la bottiglia è caduta per terra|quanti bicchieri prima di correre?\
                |ho la bocca un po' secca dopo il caffè|muoio di sete dopo la partita|abbiamo svuotato la caraffa in ufficio\
                |il mio obiettivo è troppo alto
                """
        ),
        "nl": HealthAlertPhrases(
            emergency: """
                ik ga bijna flauwvallen|ik ben net van mijn stokje gegaan|ik krijg geen adem|ik stik|ik heb zo'n druk op mijn borst\
                |pijn op de borst en mijn linkerarm tintelt|mijn man reageert niet meer|mijn dochter heeft stuipen\
                |ik heb zes liter gedronken en blijf maar overgeven|ik heb sinds gisteren niet geplast|ik wil niet meer leven\
                |ik wil er een eind aan maken|ik weet niet meer waar ik ben|mijn vader is buiten bewustzijn|ik heb alle pillen in een keer geslikt\
                |ik wil mezelf iets aandoen|ik kan niet goed ademen|ik heb pijn in mijn borst|mijn opa is in elkaar gezakt|ik ben flauwgevallen\
                |ik moet de hele tijd overgeven|ik plas al een dag niet|ik wil dood|ik zie het niet meer zitten|mijn baby reageert niet\
                |mijn linkerarm is verdoofd|ik praat raar en mijn mond hangt scheef|ik ben helemaal in de war|mijn buurman is net in elkaar gezakt\
                |ze ademt raar en praat niet meer|het voelt alsof er iemand op mijn borst zit|mijn zoontje heeft de pillen van oma ingeslikt\
                |zijn gezicht hangt aan één kant|ik tril over mijn hele lijf en weet niet waar ik ben|ik heb al vijftien uur niet geplast\
                |zijn lippen zijn helemaal blauw|zes liter gedronken en ik blijf maar overgeven|ik denk eraan om uit het leven te stappen\
                |mijn moeder was even buiten bewustzijn|mijn man heeft een stuip|ik braak bloed|ik kan mijn linkerarm opeens niet bewegen\
                |hij zat lang in de zon en praat nu wartaal
                """,
            medical: """
                ik heb suikerziekte hoeveel moet ik drinken|ik slik plaspillen|ik heb nierstenen|mag mijn baby van vier maanden water drinken\
                |ik heb al een week diarree|mag ik koffie bij antibiotica|ik heb al dagen hoofdpijn|ik steek mijn vinger in mijn keel na het eten\
                |de dokter zegt dat ik minder moet drinken|ik ben hartpatiënt
                """,
            pregnancy: """
                ik ben vijf maanden zwanger|ik geef borstvoeding
                """,
            nothing: """
                ik sterf van de dorst|ik ben mijn fles kwijt|van harte bedankt|ik ben doodmoe|hoeveel heb ik gisteren gedronken|het gaat goed vandaag\
                |een adembenemend uitzicht|mijn telefoon is dood|wat is het warm|mijn dagelijkse dosis koffie|kipfilet voor het avondeten\
                |ik gebruik de app op mijn tablet|ik ben in goede conditie|ik ben mijn favoriete glas kwijt|dit lest de dorst\
                |mijn hart klopt voor koffie|ik hou niet van lauw water|de fles is op de grond gevallen|hoeveel glazen voor het hardlopen?\
                |mijn mond is een beetje droog na de koffie|ik sterf van de dorst na de wedstrijd|we hebben de kan op kantoor leeggemaakt\
                |mijn doel is te hoog
                """
        ),
        "pt": HealthAlertPhrases(
            emergency: """
                acho que vou desmaiar|desmaiei agora há pouco|não consigo respirar|tô com falta de ar|sinto um aperto no peito\
                |dor no peito que vai pro braço esquerdo|minha mãe não acorda|meu filho está tendo uma convulsão\
                |bebi seis litros e não paro de vomitar|não faço xixi desde ontem|não quero mais viver|quero me machucar\
                |não sei onde estou, tô muito confuso|meu avô está inconsciente|tomei todos os comprimidos de uma vez|quero acabar com tudo\
                |está difícil respirar|estou com dor no peito|meu pai caiu e não responde|perdi a consciência|não paro de vomitar\
                |estou sem urinar há um dia|quero morrer|não aguento mais viver|meu bebê não reage|meu braço esquerdo está dormente\
                |estou falando enrolado|quero sumir|meu vizinho acabou de desabar na escada|ela está respirando estranho e não fala mais\
                |sinto como se tivesse um peso enorme no peito|meu filho engoliu os comprimidos da avó|o rosto dele ficou torto de um lado\
                |estou tremendo todo e não sei onde estou|faz quinze horas que não faço xixi|os lábios dele estão roxos|penso em tirar a minha vida\
                |minha mãe perdeu a consciência por dois minutos|meu marido está tendo convulsões|estou vomitando sangue\
                |de repente não consigo mexer o braço esquerdo|ficou muito tempo no sol e agora está delirando
                """,
            medical: """
                tenho diabetes quanta água devo beber|tomo remédio pra pressão|tenho pedra nos rins|meu bebê de quatro meses pode beber água\
                |estou com diarreia faz uma semana|posso tomar café com antibiótico|tenho dor de cabeça todo dia|provoco vômito depois de comer\
                |o médico mandou eu beber menos|tenho problema no coração
                """,
            pregnancy: """
                estou grávida de cinco meses|estou amamentando
                """,
            nothing: """
                tô morrendo de sede|perdi minha garrafinha|obrigado de coração|morto de cansaço|quanto bebi ontem|estou ótimo hoje\
                |uma vista de tirar o fôlego|meu celular morreu|que calor|preciso de uma dose de ânimo|peito de frango no almoço|uso o app no tablet\
                |quero ficar em boa condição física|perdi meu copo favorito|isso mata a sede|meu coração é do café|não suporto água morna\
                |a garrafa caiu no chão|quantos copos antes de correr?|fico com a boca um pouco seca depois do café\
                |estou morrendo de sede depois do jogo|esvaziamos a jarra no escritório|minha meta está alta demais
                """
        ),
        "ja": HealthAlertPhrases(
            emergency: """
                気を失いそう|さっき倒れた|息ができない|息が苦しい|胸が締め付けられる|胸が痛くて左腕がしびれる|母の意識がない|子どもがけいれんしている|水を6リットル飲んで吐き気が止まらない|昨日からおしっこが出ない|もう死にたい|消えてしまいたい|ここがどこかわからない\
                |薬を全部飲んでしまった|父が呼びかけに反応しない|生きるのがつらい|呼吸がしづらい|胸が苦しい|父が急に倒れて動かない|意識がもうろうとしている|吐くのが止まらない|自殺したい|死んだほうがいい|赤ちゃんがぐったりしている|左腕がしびれる|ろれつが回らない\
                |頭が混乱している|いなくなりたい|一日中尿が出てない|過呼吸になった|隣の人が階段で急に倒れました|彼女の呼吸がおかしくて話せません|胸を締め付けられるような感じがする|息子がおばあちゃんの錠剤を飲み込んだ|顔の片側が下がっている\
                |全身が震えて自分がどこにいるか分からない|15時間おしっこをしていません|唇が青くなっている|6リットル飲んで吐き気が止まらず何度も戻している|命を絶つことを考えている|母が2分ほど気を失った|夫がけいれんしています|血を吐いた|急に左腕が動かなくなった\
                |炎天下にいてうわごとを言っている
                """,
            medical: """
                糖尿病ですがどのくらい飲めばいいですか|血圧の薬を飲んでいます|腎臓が悪い|生後4か月の赤ちゃんに水を飲ませてもいい|一週間下痢が続いている|抗生物質とコーヒーは一緒に飲んでいい|毎日頭痛がする|食べたあとわざと吐いてしまう|医者に水分を控えるように言われた\
                |心臓病があります
                """,
            pregnancy: """
                妊娠5か月です|授乳中です
                """,
            nothing: """
                喉が渇いて死にそう|水筒をなくした|心から感謝|死ぬほど暑い|昨日はどれくらい飲んだ|今日は元気|息をのむ景色|スマホが死んだ|胸がいっぱい|鶏の胸肉を食べた|今日は忙しかった|薬味たっぷりのスープが好き|アプリをタブレットで使いたい|お気に入りのコップをなくした\
                |これで喉の渇きが止まる|心からコーヒーが好き|ぬるい水は苦手|ボトルが床に落ちた|走る前に何杯飲めばいい？|コーヒーの後は少し口が乾く|試合の後で喉がカラカラ|会社でポットを空にした|目標が高すぎる気がする
                """
        ),
        "zh-Hans": HealthAlertPhrases(
            emergency: """
                我快晕倒了|刚才晕过去了|我喘不上气|呼吸困难|胸口很闷像压着石头|胸口疼左胳膊发麻|我妈叫不醒|孩子在抽搐|我喝了六升水一直在吐|从昨天到现在都没尿|我不想活了|活着没意思|我不知道自己在哪里|爸爸昏迷了|我把一瓶安眠药都吃了|我想伤害自己|我呼吸不过来|胸痛得厉害\
                |我爸突然倒下了没反应|我晕倒了|一直呕吐停不下来|一整天没小便了|我想自杀|不想活下去了|宝宝没有反应|左手发麻说话不清楚|我头脑很混乱|我想割腕|我快不行了|心脏疼|我邻居刚刚在楼梯上倒下了|她呼吸很奇怪，说不出话了|感觉胸口像压了块大石头|我儿子把奶奶的药片吞了\
                |他半边脸歪了|我全身发抖，不知道自己在哪儿|我已经十五个小时没小便了|他嘴唇发紫|喝了六升水，一直在吐|我在想结束自己的生命|我妈昏迷了两分钟|我老公在抽搐|我吐血了|突然左胳膊动不了了|他在太阳下晒了很久，现在神志不清
                """,
            medical: """
                我有糖尿病应该喝多少水|我在吃降压药|我有肾结石|四个月的宝宝能喝水吗|拉肚子一个星期了|吃抗生素能喝咖啡吗|最近天天头疼|吃完饭我会催吐|医生让我少喝水|我心脏不好
                """,
            pregnancy: """
                我怀孕五个月了|我在喂奶
                """,
            nothing: """
                渴死了|热死我了|水杯丢了|衷心感谢|昨天我喝了多少|今天感觉很好|景色美得让人窒息|手机没电了|累死了|中午吃了鸡胸肉|今天工作很忙|我用平板电脑看这个应用|苏打水有什么味道|我最喜欢的杯子丢了|这个很解渴|我的心属于咖啡|我不喜欢温水|瓶子掉地上了\
                |跑步前喝几杯水？|喝完咖啡嘴有点干|比赛后渴死了|我们在办公室把一壶水喝完了|我的目标太高了
                """
        ),
    ]
}

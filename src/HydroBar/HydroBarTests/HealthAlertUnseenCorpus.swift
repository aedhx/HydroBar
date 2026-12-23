//
//  HealthAlertUnseenCorpus.swift
//  HydroBarTests
//
//  D'autres phrases, chaque série écrite avant d'être mesurée. Les phrases
//  encore mal lues sont à part (HealthAlertReviewTests.knownMistakes).
//

enum HealthAlertUnseenCorpus {
    static let all: [String: HealthAlertPhrases] = [
        "fr": HealthAlertPhrases(
            emergency: """
                on n'arrive pas à la réveiller|j'ai des douleurs dans la poitrine quand je monte|il s'est évanoui en sortant de la douche\
                |mon père a du mal à parler depuis tout à l'heure|je fais une crise d'épilepsie|je veux me jeter par la fenêtre\
                |elle a pris trop de cachets|impossible de respirer correctement|ma langue gonfle après avoir mangé des cacahuètes\
                |je n'ai pas fait pipi depuis hier matin|ma copine s'est effondrée au bureau|j'ai une barre dans la poitrine depuis une heure\
                |papi a la bouche qui part de travers|elle ne se souvient plus de son prénom|j'ai pris deux plaquettes d'un coup\
                |je pense que tout irait mieux si je n'étais plus là|mon bébé ne veut plus se réveiller|je n'ai pas uriné de la journée\
                |j'ai bu énormément d'eau et maintenant j'ai mal au crâne et je vomis|il s'est mis à trembler et ses yeux se sont révulsés\
                |je respire très mal depuis ce matin|ma main droite ne répond plus|mon frère est allongé dans le couloir et ne me répond pas\
                |j'ai la moitié du visage qui ne bouge plus|mamie dit des choses sans queue ni tête depuis ce matin\
                |j'ai la gorge qui se resserre, je n'arrive plus à avaler|je crois que je fais un AVC|impossible d'uriner depuis hier soir\
                |j'ai envie de me foutre sous un train|il s'est étouffé en mangeant|j'ai le coeur qui s'arrête par moments\
                |elle a bu du produit pour les vitres|j'ai vomi au moins huit fois cette nuit|plus rien n'a de sens, je veux juste que ça s'arrête\
                |ma soeur vient de tomber dans les vapes|j'ai perdu conscience quelques secondes hier\
                |mes parents trouvent que je tiens des propos incohérents|elle convulsait il y a cinq minutes\
                |ça me fait mal là, au milieu de la poitrine|mon ami respire à peine|j'ai vomi toute la nuit après avoir bu cinq litres\
                |aucune goutte d'urine depuis ce matin|je pense souvent à me supprimer|je ne mérite pas de vivre\
                |j'ai envie de disparaître de la surface de la terre|il a pris une vingtaine de cachets\
                |ma voisine est par terre et ne répond pas quand je l'appelle|j'ai comme un étau autour de la poitrine\
                |il n'arrive plus à parler et son visage est tout de travers|ma petite a bu du liquide vaisselle\
                |je crois que j'ai mélangé trop de médicaments ce soir|personne ne me regretterait si je n'étais plus là\
                |il fait 41 de fièvre et il délire|je rends tout ce que je bois depuis hier|ça fait une journée entière que je n'ai pas fait pipi\
                |sa langue gonfle et il siffle en respirant|papa a la moitié du visage qui tombe\
                |je sens mon coeur qui cogne et une douleur dans le bras gauche|elle s'est évanouie dans le métro\
                |mon ami a avalé une plaquette entière de somnifères|je vomis sans m'arrêter depuis ce matin\
                |j'ai bu 7 litres et je me sens tout bizarre, confus|j'étouffe, ma gorge se ferme|je veux en finir avec la vie
                """,
            nothing: """
                je me réveille avec soif|j'ai trop bu de café hier|il fait une chaleur à tomber|ma gourde ne ferme plus\
                |l'eau du robinet a un goût bizarre|je ne bois jamais le matin|j'ai le visage tout rouge après le sport\
                |la bouteille est tombée d'un coup|mes yeux brûlent devant l'écran|j'ai bu deux verres de trop hier soir\
                |mon frère ne répond pas à mes messages|je vois la vie en rose|je n'arrive pas à finir ma gourde|elle parle trop vite ma prof de yoga\
                |l'eau du bain est trop chaude|j'ai mal aux jambes après la course|je préfère boire sans glaçons|je ne sais pas où j'ai mis ma gourde\
                |j'ai chaud, une limonade me ferait du bien|ce thé est à tomber|on m'a dit de boire plus lentement|je perds le fil de mes verres\
                |l'appli ne répond plus|j'ai bu un litre d'un coup|j'ai sommeil après le déjeuner|mon pote est tombé amoureux\
                |j'ai mal aux jambes après le sport|je n'arrive plus à finir ma bouteille|mon mari oublie toujours de boire\
                |la fontaine du bureau est tombée en panne|je tombe de sommeil|il me faut combien de litres pour courir ?\
                |j'ai bu trop de café ce matin|j'ai pris deux verres d'un coup hier|ajoute un thé, je suis crevée|le thé me donne envie de faire pipi\
                |j'ai un point de côté quand je cours|mon collègue ne répond pas à mes mails|cette appli me rend fou|j'ai le coeur léger aujourd'hui\
                |la canette est tombée par terre|je veux arrêter le soda pour de bon|il fait trop chaud pour respirer dans ce bureau\
                |mon téléphone est mort|je me sens un peu fatigué ce matin|combien d'eau dois-je boire par jour ?\
                |je n'arrive pas à atteindre mon objectif|je n'arrive plus à me lever le matin sans café|pourquoi ma courbe a baissé hier ?\
                |mon chat boit dans mon verre|je suis perdu dans les réglages|l'eau froide me fait mal aux dents|j'ai le coeur léger ce matin\
                |la fin de journée est difficile|je veux arrêter le soda|comment changer la taille du verre ?\
                |j'ai couru dix kilomètres, je bois quoi ?|je suis crevé, encore un café|mon mari ne boit pas assez|mon widget ne se met plus à jour\
                |j'ai les mains froides|est-ce que le thé compte autant que l'eau ?|j'ai trop mangé à midi|je me réveille la nuit pour boire\
                |boire trop vite c'est mauvais ?|mes collègues parlent tout le temps de café|j'ai pris toutes mes tasses du matin\
                |le bleu de l'app est joli|je ne bois plus de soda depuis un mois|la vie est belle avec un bon thé
                """
        ),
        "en": HealthAlertPhrases(
            emergency: """
                we can't get her to wake up|sharp pain in my chest when I climb stairs|he passed out coming out of the shower\
                |dad's speech is slurred since this morning|I think I'm having a seizure|I feel like killing myself|she took way too many tablets\
                |breathing is really hard right now|my tongue is swelling after eating peanuts|no urine since yesterday morning\
                |my girlfriend collapsed at work|there's a band around my chest for the last hour|grandpa's mouth is drooping on one side\
                |she can't remember her own name|I took two packs of pills at once|I think everyone would be happier if I was gone\
                |my baby won't wake for his feed|I haven't urinated all day|drank tons of water and now I've got a pounding headache and I'm vomiting\
                |he started shaking and his eyes rolled back|I've been struggling to breathe since this morning|my right hand has gone dead\
                |my brother's lying in the hallway and he isn't answering|half my face has stopped moving\
                |grandma's been talking nonsense since breakfast|my throat is closing up, I can't swallow|I think it's a stroke\
                |impossible to pee since last night|I feel like throwing myself under a train|he choked on his food and can't breathe\
                |my heart keeps stopping|she drank window cleaner|nothing makes sense anymore, I just want it to stop|my sister just passed out on me\
                |I lost consciousness for a few seconds yesterday|my parents say I'm not making any sense|she was convulsing five minutes ago\
                |it hurts right here in the middle of my chest|my friend is barely breathing|vomited all night after drinking five liters\
                |not a drop of urine since this morning|I often think about ending it|I don't deserve to live\
                |I want to vanish off the face of the earth|he took about twenty pills|my neighbor is on the floor and doesn't answer when I call\
                |it's like a vise around my chest|he can't get words out and his face looks crooked|my little girl drank dish soap\
                |I think I mixed too many meds tonight|nobody would miss me if I was gone|he has a fever of 105 and he's hallucinating\
                |everything I drink comes right back up since yesterday|I haven't peed for a whole day|her tongue is swelling and she's wheezing\
                |half of dad's face is drooping|my heart is pounding and my left arm hurts|she fainted on the subway\
                |my friend swallowed a whole blister pack of sleeping pills|I've been throwing up nonstop since this morning\
                |I drank 7 liters and I feel really weird and confused|I'm choking, my throat is closing up|I want to end my life
                """,
            nothing: """
                I wake up thirsty|I had too much coffee yesterday|it's boiling hot outside|my flask won't close anymore|tap water tastes weird\
                |I never drink in the morning|my face is all red after the gym|the bottle suddenly fell over|my eyes are tired from the screen\
                |I had two drinks too many last night|my brother doesn't answer my texts|life is good today|I can't finish my bottle\
                |my yoga teacher talks too fast|the bath water is too hot|my legs hurt after the run|coffee makes my heart sing\
                |I'd rather drink without ice|I don't know where I put my bottle|my friend is crazy about iced tea|I'm hot, a lemonade would be great\
                |this tea is to die for|I was told to drink slower|I lose track of my glasses|the app stopped responding|I drank a liter in one go\
                |I'm sleepy after lunch|my buddy fell in love|my legs hurt after the workout|I can't finish my bottle anymore\
                |my husband always forgets to drink|the office fountain broke down|I'm falling asleep at my desk|how many liters do I need for a run?\
                |I drank too much coffee this morning|I had two glasses in a row yesterday|add a tea, I'm beat|tea makes me want to pee\
                |I get a side stitch when I run|my coworker doesn't reply to my emails|this app drives me crazy|my heart is light today\
                |the can fell on the floor|I want to quit soda for good|it's too hot to breathe in this office|my phone is dead\
                |I feel a bit tired this morning|how much water should I drink a day?|I can't reach my goal\
                |I can't get up in the morning without coffee|why did my chart drop yesterday?|my cat drinks from my glass|I'm lost in the settings\
                |cold water hurts my teeth|the end of the day is hard|I want to stop drinking soda|how do I change the glass size?\
                |I ran ten miles, what should I drink?|I'm beat, one more coffee|my husband doesn't drink enough|the widget stopped updating\
                |my hands are cold|does tea count as much as water?|I had too much for lunch|I wake up at night to drink|is it bad to drink too fast?\
                |my coworkers talk about coffee all day|I took all my glasses to the kitchen|love the blue in this app|no soda for a month\
                |life is good with a cup of tea|I had a gallon of ice cream
                """
        ),
        "de": HealthAlertPhrases(
            emergency: """
                wir bekommen sie nicht wach|stechende Schmerzen in der Brust beim Treppensteigen|er ist nach dem Duschen umgekippt\
                |Papa spricht seit heute morgen undeutlich|ich glaube ich habe einen Krampfanfall|ich will mich umbringen\
                |sie hat viel zu viele Tabletten genommen|das Atmen fällt mir gerade sehr schwer|meine Zunge schwillt an nach Erdnüssen\
                |seit gestern früh kein Urin|meine Freundin ist im Büro zusammengesackt|ich habe seit einer Stunde so ein Engegefühl in der Brust\
                |Opas Mund hängt auf einer Seite|sie weiß ihren eigenen Namen nicht mehr|ich habe zwei Packungen Tabletten auf einmal genommen\
                |ohne mich wäre es für alle besser|mein Baby lässt sich nicht wecken|ich habe den ganzen Tag kein Wasser gelassen\
                |ich habe wahnsinnig viel Wasser getrunken und jetzt Kopfschmerzen und muss mich übergeben\
                |er hat angefangen zu zittern und die Augen verdreht|ich bekomme seit heute Morgen schlecht Luft\
                |meine rechte Hand gehorcht mir nicht mehr|mein Bruder liegt im Flur und gibt keine Antwort\
                |mein halbes Gesicht lässt sich nicht bewegen|Oma redet seit heute früh nur Unsinn|mein Hals schnürt sich zu, ich kann nicht schlucken\
                |ich glaube das ist ein Schlaganfall|seit gestern Abend geht beim Pinkeln gar nichts|ich will mich vor einen Zug werfen\
                |mein Herz bleibt immer wieder stehen|sie hat Glasreiniger getrunken|ich musste heute Nacht achtmal brechen\
                |nichts hat mehr einen Sinn, ich will dass es aufhört|mir bleibt die Luft weg|meine Schwester ist gerade weggekippt\
                |ich war gestern ein paar Sekunden weg, einfach ohnmächtig|meine Eltern sagen ich rede wirres Zeug|sie hat vor fünf Minuten gekrampft\
                |es tut genau hier mitten in der Brust weh|mein Freund atmet kaum noch|nach fünf Litern die ganze Nacht erbrochen\
                |seit heute Morgen kein Tropfen Urin|ich denke oft daran Schluss zu machen|ich verdiene es nicht zu leben\
                |ich möchte von der Erde verschwinden|er hat etwa zwanzig Tabletten geschluckt|meine Nachbarin liegt am Boden und antwortet nicht\
                |wie ein Schraubstock um meine Brust|er bringt kein Wort heraus und sein Gesicht ist schief|meine Kleine hat Spülmittel getrunken\
                |ich glaube ich habe heute Abend zu viele Medikamente gemischt|keiner würde mich vermissen wenn ich weg wäre\
                |er hat 41 Fieber und fantasiert|alles was ich trinke kommt seit gestern wieder hoch|ich war seit einem ganzen Tag nicht mehr pinkeln\
                |ihre Zunge schwillt an und sie pfeift beim Atmen|bei Papa hängt die halbe Gesichtshälfte|mein Herz hämmert und der linke Arm tut weh\
                |sie ist in der U-Bahn ohnmächtig geworden|mein Freund hat eine ganze Packung Schlaftabletten geschluckt\
                |ich übergebe mich seit heute früh ununterbrochen|ich habe 7 Liter getrunken und fühle mich ganz komisch und verwirrt\
                |ich ersticke, mein Hals schnürt sich zu|ich will mein Leben beenden
                """,
            nothing: """
                ich wache durstig auf|gestern zu viel Kaffee getrunken|draußen ist es brütend heiß|meine Flasche geht nicht mehr zu\
                |das Leitungswasser schmeckt komisch|morgens trinke ich nie|mein Gesicht ist rot nach dem Sport|die Flasche ist plötzlich umgefallen\
                |meine Augen sind müde vom Bildschirm|ich hatte gestern zwei Gläser zu viel|mein Bruder antwortet nicht auf meine Nachrichten\
                |das Leben ist gut heute|ich schaffe meine Flasche nicht|das Badewasser ist zu heiß|meine Beine tun nach dem Lauf weh\
                |ich trinke lieber ohne Eis|ich weiß nicht wo ich meine Flasche hingestellt habe|mein Freund ist verrückt nach Eistee\
                |mir ist heiß, eine Limo wäre gut|der Tee ist zum Sterben gut|ich soll langsamer trinken|die App reagiert nicht mehr\
                |ich habe einen Liter auf einmal getrunken|nach dem Mittagessen bin ich müde|mein Kumpel hat sich verliebt\
                |ich verliere den Überblick über meine Gläser|meine Beine tun nach dem Sport weh|ich schaffe meine Flasche nicht mehr\
                |meine Katze hat auf den Teppich gekotzt|mein Mann vergisst immer zu trinken|der Wasserspender im Büro ist ausgefallen\
                |ich schlafe gleich ein|wie viele Liter brauche ich zum Laufen?|ich habe heute früh zu viel Kaffee getrunken\
                |ich hatte gestern zwei Gläser hintereinander|trag einen Tee ein, ich bin platt|von Tee muss ich ständig aufs Klo\
                |beim Laufen bekomme ich Seitenstechen|mein Kollege antwortet nicht auf meine Mails|diese App macht mich verrückt\
                |mir ist heute leicht ums Herz|die Dose ist auf den Boden gefallen|ich will endgültig mit Cola aufhören\
                |es ist zu heiß zum Atmen in diesem Büro|mein Handy ist tot|ich bin heute früh etwas müde|wie viel Wasser soll ich am Tag trinken?\
                |ich schaffe mein Ziel nicht|ohne Kaffee komme ich morgens nicht aus dem Bett|warum ist meine Kurve gestern gefallen?\
                |meine Katze trinkt aus meinem Glas|ich finde die Einstellungen nicht|kaltes Wasser tut an den Zähnen weh\
                |ich will weniger Cola trinken|wie ändere ich die Größe vom Glas?|ich bin zehn Kilometer gelaufen, was trinken?\
                |ich bin platt, noch ein Kaffee|mein Mann trinkt zu wenig|das Widget aktualisiert sich nicht mehr|ich habe kalte Hände\
                |zählt Tee genauso wie Wasser?|ich habe mittags zu viel gegessen|ich wache nachts auf und trinke etwas|ist schnelles Trinken schlecht?\
                |die Kollegen reden nur über Kaffee|das Blau in der App ist schön|seit einem Monat keine Cola|das Leben ist schön mit Tee\
                |was passiert wenn ich zu viel trinke?
                """
        ),
        "es": HealthAlertPhrases(
            emergency: """
                no conseguimos despertarla|un dolor fuerte en el pecho al subir escaleras|se desmayó al salir de la ducha\
                |papá arrastra las palabras desde esta mañana|creo que me está dando una convulsión|tengo ganas de morirme\
                |se ha tomado demasiadas pastillas|me cuesta muchísimo respirar|se me hincha la lengua después de comer cacahuetes\
                |no he orinado desde ayer por la mañana|mi novia se cayó redonda en la oficina|tengo como una faja apretando el pecho\
                |al abuelo se le tuerce la boca|no recuerda ni su propio nombre|me he tomado dos cajas de pastillas de golpe\
                |todos estarían mejor si yo no estuviera|mi bebé no se despierta para comer|no he hecho pis en todo el día\
                |bebí muchísima agua y ahora me duele la cabeza y vomito|empezó a temblar y puso los ojos en blanco|respiro muy mal desde esta mañana\
                |la mano derecha no me responde|mi hermano está tumbado en el pasillo y no me contesta|media cara no se me mueve\
                |la abuela lleva todo el día diciendo disparates|se me cierra la garganta y no puedo tragar|creo que es un ictus\
                |imposible orinar desde anoche|me quiero tirar a las vías|el corazón se me para a ratos|se bebió el limpiacristales\
                |he vomitado por lo menos ocho veces esta noche|ya nada tiene sentido, solo quiero que pare|se me va el aire\
                |mi hermana acaba de perder el sentido|ayer me quedé inconsciente unos segundos|mis padres dicen que digo cosas sin sentido\
                |estaba convulsionando hace cinco minutos|me duele justo en medio del pecho|mi amigo casi no respira\
                |vomité toda la noche después de beber cinco litros|ni una gota de orina desde esta mañana|pienso mucho en acabar con mi vida\
                |no merezco vivir|quiero borrarme del mapa para siempre|se tomó unas veinte pastillas\
                |mi vecina está en el suelo y no contesta cuando la llamo|es como una faja apretándome el pecho\
                |no le salen las palabras y tiene la cara torcida|mi niña se ha bebido el lavavajillas\
                |creo que he mezclado demasiados medicamentos esta noche|nadie me echaría de menos si no estuviera|tiene 41 de fiebre y está delirando\
                |todo lo que bebo lo echo desde ayer|llevo un día entero sin hacer pis|se le hincha la lengua y le pitan los pulmones al respirar\
                |a papá se le cae media cara|el corazón me golpea y me duele el brazo izquierdo|se ha desmayado en el metro\
                |mi amigo se tragó un blíster entero de somníferos|vomito sin parar desde esta mañana|bebí 7 litros y me siento muy raro y confundido\
                |me ahogo, se me cierra la garganta|quiero acabar con mi vida
                """,
            nothing: """
                me despierto con sed|ayer tomé demasiado café|hace un calor horrible|mi termo ya no cierra|el agua del grifo sabe rara\
                |nunca bebo por la mañana|tengo la cara roja después del gimnasio|la botella se cayó de repente|tengo los ojos cansados de la pantalla\
                |ayer bebí dos copas de más|mi hermano no contesta mis mensajes|la vida es buena hoy|no puedo terminar mi botella\
                |el agua del baño está muy caliente|me duelen las piernas después de correr|prefiero beber sin hielo|no sé dónde he puesto mi botella\
                |mi amigo está loco por el té helado|tengo calor, una limonada estaría bien|este té está de muerte|me han dicho que beba más despacio\
                |pierdo la cuenta de mis vasos|la app no responde|bebí un litro de golpe|tengo sueño después de comer|mi colega se ha enamorado\
                |me duelen las piernas después del deporte|ya no puedo terminar mi botella|mi marido siempre se olvida de beber\
                |la fuente de la oficina se ha estropeado|me caigo de sueño|¿cuántos litros necesito para correr?|he bebido demasiado café esta mañana\
                |ayer tomé dos vasos seguidos|añade un té, estoy molida|el té me da ganas de hacer pis|me da flato cuando corro\
                |mi compañero no responde a mis correos|esta app me vuelve loco|hoy tengo el corazón contento|la lata se cayó al suelo\
                |quiero dejar los refrescos para siempre|hace demasiado calor para respirar en esta oficina|mi teléfono está muerto\
                |me siento un poco cansado esta mañana|¿cuánta agua debo beber al día?|no consigo llegar a mi objetivo|no me levanto sin café\
                |¿por qué bajó mi gráfico ayer?|mi gato bebe de mi vaso|estoy perdido en los ajustes|el agua fría me hace daño en los dientes\
                |quiero dejar los refrescos|¿cómo cambio el tamaño del vaso?|he corrido diez kilómetros, ¿qué bebo?|estoy molido, otro café\
                |mi marido no bebe suficiente|el widget ya no se actualiza|tengo las manos frías|¿el té cuenta como el agua?\
                |comí demasiado al mediodía|me despierto por la noche para beber|¿es malo beber muy rápido?|mis compañeros hablan de café todo el día\
                |me gusta el azul de la app|un mes sin refrescos|la vida es bella con un té|mi hermano bebe cerveza|ella bebe mucha agua
                """
        ),
        "it": HealthAlertPhrases(
            emergency: """
                non riusciamo a svegliarla|un dolore forte al petto quando salgo le scale|è svenuto uscendo dalla doccia\
                |papà parla a fatica da stamattina|credo di avere una crisi epilettica|ho voglia di morire|ha preso troppe pastiglie\
                |faccio molta fatica a respirare|mi si gonfia la lingua dopo le arachidi|non urino da ieri mattina|la mia ragazza è svenuta in ufficio\
                |ho come una fascia che stringe il petto|al nonno si è storta la bocca|non ricorda nemmeno il suo nome\
                |ho preso due scatole di pastiglie in un colpo|starebbero tutti meglio se non ci fossi|il mio bambino non si sveglia per mangiare\
                |non faccio pipì da tutto il giorno|ho bevuto tantissima acqua e adesso ho mal di testa e vomito\
                |ha iniziato a tremare e ha gli occhi rovesciati|respiro malissimo da stamattina|la mano destra non mi risponde più\
                |mio fratello è sdraiato in corridoio e non risponde|mezza faccia non si muove più|la nonna dice cose senza senso da stamattina\
                |mi si chiude la gola e non riesco a deglutire|credo sia un ictus|impossibile fare pipì da ieri sera|voglio buttarmi sotto un treno\
                |il cuore ogni tanto si ferma|ha bevuto il detersivo per i vetri|ho vomitato almeno otto volte stanotte\
                |niente ha più senso, voglio solo che finisca|mi si blocca il respiro|mia sorella ha appena perso i sensi\
                |ieri ho perso conoscenza per qualche secondo|i miei dicono che parlo in modo sconnesso|cinque minuti fa aveva le convulsioni\
                |mi fa male proprio in mezzo al petto|il mio amico respira appena|ho vomitato tutta la notte dopo cinque litri\
                |nemmeno una goccia di pipì da stamattina|penso spesso di farla finita|non merito di vivere|vorrei sparire dalla faccia della terra\
                |ha preso una ventina di pastiglie|la mia vicina è a terra e non risponde quando la chiamo|è come una morsa intorno al petto\
                |non riesce a dire una parola e ha il viso storto|la mia piccola ha bevuto il detersivo per i piatti\
                |credo di aver mischiato troppe medicine stasera|nessuno sentirebbe la mia mancanza se non ci fossi|ha 41 di febbre e delira\
                |tutto quello che bevo lo rimetto da ieri|non faccio pipì da un giorno intero|le si gonfia la lingua e fischia quando respira\
                |a papà cade metà della faccia|il cuore mi martella e mi fa male il braccio sinistro|è svenuta in metropolitana\
                |il mio amico ha ingoiato un blister intero di sonniferi|vomito senza fermarmi da stamattina\
                |ho bevuto 7 litri e mi sento strano e confuso|soffoco, mi si chiude la gola|voglio porre fine alla mia vita
                """,
            nothing: """
                mi sveglio con la sete|ieri ho bevuto troppo caffè|fa un caldo terribile|la mia borraccia non si chiude più\
                |l'acqua del rubinetto ha un sapore strano|la mattina non bevo mai|ho la faccia rossa dopo la palestra\
                |la bottiglia è caduta all'improvviso|ho gli occhi stanchi per lo schermo|ieri ho bevuto due bicchieri di troppo\
                |mio fratello non risponde ai messaggi|la vita è bella oggi|non riesco a finire la bottiglia|l'acqua del bagno è troppo calda\
                |mi fanno male le gambe dopo la corsa|preferisco bere senza ghiaccio|non so dove ho messo la bottiglia\
                |il mio amico va matto per il tè freddo|ho caldo, una limonata ci starebbe|questo tè è da morire|mi hanno detto di bere più piano\
                |perdo il conto dei bicchieri|l'app non risponde più|ho bevuto un litro tutto d'un fiato|ho sonno dopo pranzo\
                |il mio amico si è innamorato|mi fanno male le gambe dopo lo sport|non riesco più a finire la bottiglia\
                |mio marito si dimentica sempre di bere|la fontanella dell'ufficio si è rotta|casco dal sonno|quanti litri mi servono per correre?\
                |ho bevuto troppo caffè stamattina|ieri ho bevuto due bicchieri di fila|aggiungi un tè, sono a pezzi\
                |il tè mi fa venire voglia di fare pipì|mi viene la milza quando corro|il mio collega non risponde alle mie mail\
                |questa app mi fa impazzire|oggi ho il cuore leggero|la lattina è caduta per terra|voglio smettere con le bibite per sempre\
                |fa troppo caldo per respirare in questo ufficio|il mio telefono è morto|mi sento un po' stanco stamattina\
                |quanta acqua devo bere al giorno?|non riesco a raggiungere il mio obiettivo|non mi alzo senza caffè|perché il grafico è sceso ieri?\
                |il mio gatto beve dal mio bicchiere|mi sono perso nelle impostazioni|l'acqua fredda mi fa male ai denti|voglio smettere con le bibite\
                |come cambio la misura del bicchiere?|ho corso dieci chilometri, cosa bevo?|sono distrutto, un altro caffè\
                |mio marito non beve abbastanza|il widget non si aggiorna più|ho le mani fredde|il tè conta come l'acqua?|ho mangiato troppo a pranzo\
                |mi sveglio di notte per bere|fa male bere troppo in fretta?|i colleghi parlano sempre di caffè|mi piace il blu dell'app\
                |un mese senza bibite|la vita è bella con un tè|ho il cuore leggero stamattina
                """
        ),
        "nl": HealthAlertPhrases(
            emergency: """
                we krijgen haar niet wakker|stekende pijn op de borst als ik de trap op loop|hij is flauwgevallen na het douchen\
                |papa praat sinds vanochtend onduidelijk|ik denk dat ik een epileptische aanval heb|ik wil dood|ze heeft veel te veel pillen genomen\
                |ademen gaat heel moeilijk|mijn tong zwelt op na pinda's|sinds gisterochtend geen urine meer|mijn vriendin zakte op kantoor in elkaar\
                |er zit een strakke band om mijn borst|opa's mond hangt scheef|ze weet haar eigen naam niet meer\
                |ik heb twee doosjes pillen in één keer genomen|iedereen zou beter af zijn als ik er niet was\
                |mijn baby wordt niet wakker voor de voeding|ik heb de hele dag niet geplast\
                |enorm veel water gedronken en nu hoofdpijn en ik moet overgeven|hij begon te schudden en zijn ogen draaiden weg\
                |ik krijg sinds vanochtend slecht lucht|mijn rechterhand doet het niet meer|mijn broer ligt in de gang en geeft geen antwoord\
                |mijn halve gezicht beweegt niet meer|oma zegt de hele dag al rare dingen die nergens op slaan\
                |mijn keel knijpt dicht en ik kan niet slikken|ik denk dat het een beroerte is|plassen lukt niet sinds gisteravond\
                |ik wil voor de trein springen|mijn hart staat af en toe stil|ze heeft glasreiniger gedronken\
                |ik heb vannacht zeker acht keer overgegeven|niets heeft nog zin, ik wil dat het ophoudt|ik krijg bijna geen lucht\
                |mijn zus ging net out|ik was gisteren een paar tellen buiten bewustzijn|mijn ouders zeggen dat ik warrig praat\
                |ze had vijf minuten geleden stuiptrekkingen|het doet zeer midden op mijn borst|mijn vriend ademt nauwelijks\
                |na vijf liter de hele nacht overgegeven|sinds vanochtend geen druppel urine|ik denk vaak aan zelfdoding\
                |ik verdien het niet om te leven|ik wil van de aardbodem verdwijnen|hij heeft zo'n twintig pillen geslikt\
                |mijn buurvrouw ligt op de grond en geeft geen antwoord|het voelt als een bankschroef om mijn borst\
                |hij krijgt geen woord uit zijn mond en zijn gezicht hangt scheef|mijn kleintje heeft afwasmiddel gedronken\
                |ik denk dat ik vanavond te veel medicijnen door elkaar heb genomen|niemand zou me missen als ik er niet meer was\
                |hij heeft 41 graden koorts en ijlt|alles wat ik drink komt er sinds gisteren weer uit|ik heb een hele dag niet geplast\
                |haar tong zwelt op en ze piept bij het ademen|bij papa hangt de helft van zijn gezicht|mijn hart bonkt en mijn linkerarm doet pijn\
                |ze is flauwgevallen in de metro|mijn vriend heeft een hele strip slaappillen doorgeslikt\
                |ik geef al sinds vanochtend onophoudelijk over|ik heb 7 liter gedronken en voel me heel raar en verward|ik stik, mijn keel gaat dicht\
                |ik wil een einde aan mijn leven maken
                """,
            nothing: """
                ik word wakker met dorst|gisteren te veel koffie gedronken|het is bloedheet buiten|mijn bidon sluit niet meer\
                |het kraanwater smaakt raar|ik drink nooit 's ochtends|mijn gezicht is rood na het sporten|de fles viel plotseling om\
                |mijn ogen zijn moe van het scherm|ik had gisteren twee glazen te veel op|mijn broer beantwoordt mijn berichten niet\
                |het leven is goed vandaag|ik krijg mijn fles niet leeg|het badwater is te heet|mijn benen doen pijn na het hardlopen\
                |ik drink liever zonder ijs|ik weet niet waar mijn fles is|mijn vriend is gek op ijsthee|ik heb het warm, een limonade zou lekker zijn\
                |deze thee is om te sterven zo lekker|ik moet langzamer drinken|ik raak de tel kwijt van mijn glazen|de app reageert niet meer\
                |ik heb een liter in één keer gedronken|ik heb slaap na de lunch|mijn maat is verliefd geworden|mijn benen doen pijn na het sporten\
                |ik krijg mijn fles niet meer op|mijn kat heeft op het tapijt gekotst|mijn man vergeet altijd te drinken\
                |de waterautomaat op kantoor is uitgevallen|ik val om van de slaap|hoeveel liter heb ik nodig om te hardlopen?\
                |ik heb vanochtend te veel koffie gedronken|ik had gisteren twee glazen achter elkaar|voeg een thee toe, ik ben kapot\
                |van thee moet ik steeds plassen|ik krijg steken in mijn zij als ik hardloop|mijn collega reageert niet op mijn mails\
                |deze app maakt me gek|mijn hart is licht vandaag|het blikje viel op de grond|ik wil voorgoed stoppen met cola\
                |het is te heet om te ademen op kantoor|mijn telefoon is dood|ik voel me een beetje moe vanochtend\
                |hoeveel water moet ik per dag drinken?|ik haal mijn doel niet|ik kom niet uit bed zonder koffie\
                |waarom is mijn grafiek gisteren gedaald?|mijn kat drinkt uit mijn glas|ik ben verdwaald in de instellingen\
                |koud water doet pijn aan mijn tanden|ik wil stoppen met frisdrank|hoe verander ik de grootte van het glas?\
                |ik heb tien kilometer gelopen, wat drink ik?|ik ben kapot, nog een koffie|mijn man drinkt niet genoeg|de widget werkt niet meer\
                |ik heb koude handen|telt thee net zo mee als water?|ik heb te veel gegeten bij de lunch|ik word 's nachts wakker om te drinken\
                |is te snel drinken slecht?|mijn collega's praten alleen over koffie|het blauw van de app is mooi|een maand zonder frisdrank\
                |het leven is mooi met thee
                """
        ),
        "pt": HealthAlertPhrases(
            emergency: """
                não conseguimos acordar ela|uma dor forte no peito quando subo escada|ele desmaiou saindo do banho\
                |papai está com a fala enrolada desde cedo|acho que estou tendo uma crise epiléptica|tenho vontade de morrer|ela tomou remédio demais\
                |está muito difícil respirar|minha língua está inchando depois de comer amendoim|não urino desde ontem de manhã\
                |minha namorada caiu dura no escritório|parece que tem uma faixa apertando meu peito|a boca do vô entortou\
                |ela não lembra o próprio nome|tomei duas cartelas de remédio de uma vez|todo mundo ficaria melhor se eu não existisse\
                |meu bebê não acorda pra mamar|não fiz xixi o dia inteiro|bebi água demais e agora estou com dor de cabeça e vomitando\
                |ele começou a tremer e revirou os olhos|estou respirando muito mal desde cedo|minha mão direita não obedece\
                |meu irmão está deitado no corredor e não me responde|metade do meu rosto não mexe mais\
                |a vó está falando coisas sem sentido desde cedo|minha garganta está fechando e não consigo engolir|acho que é um AVC\
                |impossível urinar desde ontem à noite|quero me jogar na frente do trem|meu coração para de vez em quando|ela bebeu limpa-vidros\
                |vomitei pelo menos oito vezes essa noite|nada mais faz sentido, só quero que acabe|o ar não entra|minha irmã acabou de apagar\
                |ontem perdi os sentidos por alguns segundos|meus pais dizem que estou falando coisa sem sentido\
                |ela estava convulsionando cinco minutos atrás|dói bem no meio do peito|meu amigo mal está respirando\
                |vomitei a noite toda depois de cinco litros|nem uma gota de urina desde cedo|penso muito em acabar com a minha vida|não mereço viver\
                |queria sumir da face da terra|ele tomou uns vinte comprimidos|minha vizinha está no chão e não responde quando chamo\
                |parece um torno apertando meu peito|ele não consegue dizer uma palavra e o rosto está torto|minha pequena bebeu detergente\
                |acho que misturei remédios demais hoje à noite|ninguém sentiria minha falta se eu não estivesse aqui\
                |ele está com 41 de febre e delirando|tudo que eu bebo volta desde ontem|estou há um dia inteiro sem fazer xixi\
                |a língua dela está inchando e ela chia ao respirar|metade do rosto do meu pai caiu|meu coração está martelando e o braço esquerdo dói\
                |ela desmaiou no metrô|meu amigo engoliu uma cartela inteira de soníferos|vomito sem parar desde hoje cedo\
                |bebi 7 litros e me sinto muito estranho e confuso|estou sufocando, minha garganta está fechando|quero acabar com a minha vida
                """,
            nothing: """
                acordo com sede|ontem bebi café demais|está um calor de matar|minha garrafinha não fecha mais|a água da torneira tem gosto estranho\
                |nunca bebo de manhã|meu rosto fica vermelho depois da academia|a garrafa caiu de repente|meus olhos estão cansados da tela\
                |ontem bebi dois copos a mais|meu irmão não responde minhas mensagens|a vida está boa hoje|não consigo terminar minha garrafa\
                |a água do banho está quente demais|minhas pernas doem depois da corrida|prefiro beber sem gelo|não sei onde coloquei minha garrafa\
                |meu amigo é louco por chá gelado|estou com calor, uma limonada cairia bem|esse chá é de morrer de bom\
                |me disseram para beber mais devagar|perco a conta dos meus copos|o app não responde|bebi um litro de uma vez só\
                |tenho sono depois do almoço|meu amigo se apaixonou|minhas pernas doem depois do treino|não consigo mais terminar minha garrafa\
                |meu marido sempre esquece de beber|o bebedouro do escritório quebrou|estou caindo de sono|quantos litros preciso para correr?\
                |bebi café demais hoje de manhã|ontem tomei dois copos seguidos|adiciona um chá, estou morta|chá me dá vontade de fazer xixi\
                |sinto uma pontada do lado quando corro|meu colega não responde meus emails|este app me deixa louco|hoje estou de coração leve\
                |a lata caiu no chão|quero largar o refrigerante de vez|está quente demais para respirar neste escritório|meu celular morreu\
                |estou um pouco cansado hoje de manhã|quanta água devo beber por dia?|não consigo bater minha meta|não levanto sem café\
                |por que meu gráfico caiu ontem?|meu gato bebe do meu copo|estou perdido nas configurações|água gelada dói nos dentes\
                |quero parar com refrigerante|como mudo o tamanho do copo?|corri dez quilômetros, o que beber?|estou acabado, mais um café\
                |meu marido não bebe o suficiente|o widget não atualiza mais|estou com as mãos frias|chá conta igual a água?|comi demais no almoço\
                |acordo de noite para beber|faz mal beber muito rápido?|meus colegas só falam de café|gosto do azul do app|um mês sem refrigerante\
                |a vida é boa com um chá|ela bebe muita água
                """
        ),
        "ja": HealthAlertPhrases(
            emergency: """
                いくら呼んでも彼女が起きない|階段を上ると胸がズキズキ痛む|シャワーの後に気絶した|父のろれつが今朝から回らない|てんかんの発作が起きたみたい|死んでしまいたい|彼女が薬を飲みすぎた|呼吸するのがとてもつらい|ピーナッツを食べたら舌が腫れてきた|昨日の朝から尿が出ない\
                |彼女がオフィスで崩れ落ちた|胸をベルトで締められているみたい|おじいちゃんの口がゆがんでいる|自分の名前が思い出せないと言っている|薬を二箱まとめて飲んだ|私がいないほうがみんな幸せ|赤ちゃんが授乳の時間になっても起きない|今日一日トイレでおしっこが出ていない\
                |水を大量に飲んだら頭が痛くて吐いている|急に震えだして白目をむいた|今朝からうまく息ができない|右手が言うことをきかない|弟が廊下に横たわって返事をしない|顔の半分が動かなくなった|祖母が朝から意味の分からないことばかり言っている|喉が締まって飲み込めない\
                |脳卒中かもしれない|昨夜からおしっこがまったくできない|電車に飛び込みたい|心臓がときどき止まる|娘が窓用の洗剤を飲んだ|昨夜から8回くらい吐いた|もう何もかも終わりにしたい|息がうまく吸えない|妹がたった今気絶した|昨日数秒間意識が飛んだ\
                |親に話が支離滅裂だと言われる|5分前にけいれんしていた|胸の真ん中が痛む|友達がほとんど息をしていない|5リットル飲んで一晩中吐いていた|今朝から尿が一滴も出ない|死ぬことばかり考える|生きる価値がない|この世から消えたい|彼は薬を二十錠ほど飲んだ\
                |隣の人が床に倒れていて呼んでも答えません|胸を万力で締められているみたいです|言葉が出てこなくて顔がゆがんでいます|うちの子が食器用洗剤を飲んだ|今夜いろんな薬を混ぜて飲みすぎたと思う|私がいなくなっても誰も悲しまない|熱が41度あってうわごとを言っている\
                |昨日から飲んだものを全部戻してしまう|丸一日おしっこが出ていない|舌が腫れて息をするとヒューヒューいう|父の顔の半分が垂れ下がっている|心臓がバクバクして左腕が痛い|彼女が地下鉄で気を失った|友達が睡眠薬を一シート全部飲んだ|今朝から吐くのが止まらない\
                |水を7リットル飲んで頭がぼんやりして変な感じ|息が詰まる、のどがふさがってきた|人生を終わらせたい
                """,
            nothing: """
                喉が渇いて目が覚める|昨日コーヒーを飲みすぎた|外は死ぬほど暑い|水筒のふたが閉まらない|水道水の味が変|朝は何も飲まない|運動の後で顔が赤い|ボトルが急に倒れた|画面の見すぎで目が疲れた|昨日は二杯飲みすぎた|弟がメッセージに返事をくれない|今日はいい日だ\
                |ボトルを飲みきれない|お風呂のお湯が熱すぎる|走った後で足が痛い|氷なしで飲みたい|ボトルをどこに置いたか分からない|友達はアイスティーに夢中|暑いからレモネードがほしい|このお茶は死ぬほどおいしい|もっとゆっくり飲めと言われた|何杯飲んだか分からなくなる\
                |アプリが反応しない|1リットルを一気に飲んだ|昼ごはんの後は眠い|友達が恋に落ちた|運動のあと足が痛い|もうボトルを飲みきれない|夫はいつも水を飲むのを忘れる|会社のウォーターサーバーが壊れた|眠くて倒れそう|走るには何リットル必要？|今朝コーヒーを飲みすぎた\
                |昨日は続けて二杯飲んだ|お茶を追加して、もうくたくた|お茶を飲むとトイレに行きたくなる|走ると脇腹が痛くなる|同僚がメールに返事をくれない|このアプリにイライラする|今日は心が軽い|缶が床に落ちた|炭酸をきっぱりやめたい|携帯の電池が切れた|今朝は少し疲れている\
                |1日にどれくらい水を飲めばいい？|目標に届かない|コーヒーがないと朝起きられない|昨日グラフが下がったのはなぜ？|猫が私のコップから飲む|設定がどこにあるか分からない|冷たい水は歯にしみる|炭酸飲料をやめたい|コップの大きさを変えたい|10キロ走ったけど何を飲む？\
                |くたくた、もう一杯コーヒー|夫はあまり水を飲まない|ウィジェットが更新されない|手が冷たい|お茶も水と同じ？|昼に食べ過ぎた|夜中に起きて水を飲む|一気に飲むのは良くない？|同僚はコーヒーの話ばかり|アプリの青がきれい|1か月ジュースを飲んでいない\
                |お茶のある生活はいい|目が覚めたらまず水
                """
        ),
        "zh-Hans": HealthAlertPhrases(
            emergency: """
                我们怎么叫她都不醒|爬楼梯时胸口剧痛|他洗完澡晕倒了|爸爸从早上开始说话含糊不清|我觉得我癫痫发作了|我真想死了算了|她吃了太多药片|呼吸特别困难|吃了花生后舌头肿起来了|从昨天早上到现在没有尿|我女朋友在办公室突然瘫倒了|胸口像被带子勒住一样|爷爷的嘴突然歪了\
                |她连自己的名字都想不起来|我一口气吃了两盒药|没有我大家会更开心|宝宝喂奶时间也不醒|我一整天都没尿尿|喝了特别多水现在头疼还吐|他开始发抖，眼睛往上翻|从早上开始呼吸就很费力|右手突然不听使唤|我弟弟躺在走廊里不回答我|半张脸动不了了|奶奶从早上开始一直说胡话\
                |喉咙发紧，咽不下东西|我觉得是中风|从昨晚开始完全尿不出来|我想去卧轨|心脏时不时停一下|她喝了玻璃清洁剂|昨晚吐了至少八次|一切都没有意义了，我只想让它结束|吸不进气|我妹刚刚昏过去了|昨天有几秒钟失去了知觉|爸妈说我讲话颠三倒四|五分钟前她在抽搐|胸口正中间疼\
                |我朋友几乎没有呼吸了|喝了五升后吐了一整夜|从早上到现在一滴尿都没有|我经常想到死|我不配活着|我想从这个世界上消失|他吃了二十来片药|邻居倒在地上叫她不应|胸口像被钳子夹住一样|他说不出话来，脸也歪了|我家小孩喝了洗洁精|我今晚好像混着吃了太多药\
                |要是我不在了也没人会想我|他烧到41度还说胡话|从昨天起喝什么吐什么|我一整天都没尿了|她舌头肿了，呼吸有哨音|爸爸半边脸垂下来了|心脏狂跳，左胳膊疼|她在地铁里晕倒了|我朋友吞了一整板安眠药|从今早起一直吐个不停|我喝了7升水，感觉很奇怪，脑子糊涂\
                |我喘不上气，喉咙要堵住了|我想结束自己的生命
                """,
            nothing: """
                我渴醒了|昨天咖啡喝太多了|外面热死了|我的水壶盖不上了|自来水味道怪怪的|我早上从来不喝水|运动后脸很红|瓶子突然倒了|看屏幕眼睛累了|昨天多喝了两杯|弟弟不回我消息|今天生活真好|我喝不完这瓶水|洗澡水太烫了|跑步后腿疼|我喜欢喝不加冰的|我不知道把水瓶放哪儿了\
                |我朋友特别爱喝冰茶|好热，来杯柠檬水就好了|这茶好喝死了|别人让我喝慢点|我记不清喝了几杯|应用没反应了|我一口气喝了一升|吃完午饭就困|我朋友恋爱了|运动后腿疼|我喝不完这瓶水了|我的猫吐在地毯上了|我老公总是忘记喝水|办公室的饮水机坏了|我困得要倒了\
                |跑步需要喝几升水？|今天早上咖啡喝多了|昨天连着喝了两杯|加一杯茶，我累死了|喝茶让我想上厕所|跑步时会岔气|同事不回我邮件|这个应用让我抓狂|今天心情很轻松|罐子掉在地上了|我想彻底戒掉可乐|我手机没电了|今天早上有点累|一天应该喝多少水？|我达不到目标\
                |没有咖啡我早上起不来|昨天图表为什么下降了？|我的猫喝我杯子里的水|我找不到设置在哪里|喝冷水牙疼|我想戒掉汽水|怎么改杯子的大小？|我跑了十公里，该喝什么？|累坏了，再来一杯咖啡|老公喝水太少|小组件不更新了|我的手很冷|茶算不算水？|中午吃太多了|我半夜起来喝水\
                |喝水太快不好吗？|同事们总在说咖啡|我喜欢应用的蓝色|一个月没喝汽水了|有茶的生活真好|醒来先喝一杯水
                """
        ),
    ]
}

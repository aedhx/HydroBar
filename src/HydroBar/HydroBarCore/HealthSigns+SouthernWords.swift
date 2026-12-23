//
//  HealthSigns+SouthernWords.swift
//  HydroBarCore
//
//  Suite de `HealthSigns+Words` : espagnol, italien, portugais.
//

// MARK: Espagnol

extension HealthVocabulary {
    static let spanish = HealthVocabulary("es", ideas: [
        .alone: """
            no se despierta|no abre los ojos|no vuelve en sí|despertarla|despertarlo|despertarle|desmay*|inconsciente*|desplom*|síncope|desvanec*\
            |se desvaneció|colapsó|colapsado|colapsar|convuls*|ataque* de epilepsia|crisis epiléptic*|ataque* epiléptic*|suicid*|matarme\
            |me quiero matar|me voy a matar|me mato|colgarme|ahorcarme|cortarme|autolesi*|herirme|lastimarme|quitarme la vida|quitarme de en medio\
            |sobredosis|envenen*|intoxicación|intoxicad*|hemorragia|anafila*|choque alérgico|shock|ambulancia|ahogad*|me ahogo|se ahoga\
            |se está ahogando|me estoy ahogando|asfixi*|infarto|ataque al corazón|ataque cardíaco|paro cardíaco|derrame cerebral|ictus|embolia\
            |paraliz*|parálisis|coma|mejor sin mí|sin mí estarían|estarían mejor sin|sin pulso|echa espuma|no retengo|no me para nada en el estómago\
            |se me nubla todo|todo negro|se puso negro|una carga para|me hago daño|hacerme daño|lo echo todo|echo todo|no me tengo en pie\
            |no me sostengo|carta de despedida|perd* el sentido|quedé inconsciente|dio un patatús|se quedó tieso|quedó tieso|apagón|se fue al suelo\
            |se me fue la cabeza|me quito la vida|me voy a quitar|pegarme un tiro|echando espuma|convulsion|no tiene pulso|blanco como la pared\
            |se queda ido|me autolesiono|me echaría de menos|me echará de menos|me extrañaría|me extrañará|me extrañaran|si yo no estuviera\
            |si no estuviera aquí|si ya no estoy|cuando no esté
            """,
        .chest: "pecho|tórax|esternón|torácic*",
        .hurts: """
            duel*|dolor*|presión|apriet*|oprim*|opresión|pinch*|arde|ardor|quema*|losa|peso|pesa|pesad*|aplast*|punzad*|clav*|puñalad*|encima|piedra\
            |elefante|sentad*|tirante|cerrad*|rigidez|faja|cinturón|correa|banda|nudo|garra
            """,
        .breath: "respir*|aire|aliento",
        .struggle: """
            no puedo|no puede|no consig*|cuesta*|difícil|dificultad*|mal|falta*|apenas|me quedo sin|se queda sin|se quedó sin|quedé sin|costando\
            |problemas|raro|rara|extraño|agitad*|rápido|deja de|dejó de|dejado de|no respira|no entra|no me entra|trabajo|entrecortad*|no logr*\
            |imposible|silb*|corta|se me va|se me corta|no llega|no pasa|no me llega|se me acaba|casi no|jade*|ahog*|con dificultad|a duras penas\
            |muy corto|corto|sin poder|opres*|se queda corto
            """,
        .winded: "sin aliento|jadeando|fatigad* al respirar",
        .effort: "correr|corrido|carrera|deporte|partido|entrenamiento|escaleras|entrenar|gimnasio|ejercicio|quitan", .heart: "corazón|pulso",
        .fails: """
            se para|se paró|se me para|se detiene|va a mil|muy rápido|demasiado rápido|desbocad*|duele|dolor|pincha|irregular|se sale|se me sale\
            |late raro|late mal|como loco|falla|salta|no late|para|parando|se detuvo|a ratos
            """,
        .senses: "conocimiento|conciencia|consciencia|sentido", .lost: "perd*|sin|pierd*|no recupera|recuperar|recobr*",
        .someone: """
            él|ella|alguien|marido|esposo|esposa|mujer|hijo|hija|bebé|padre|madre|papá|mamá|abuelo|abuela|hermano|hermana|amigo|amiga|vecino|vecina\
            |novio|novia|compañero|compañera|tío|tía|niño|niña|pareja|jefe|suegro|suegra|un señor|una señora|señor|señora|primo|prima|sobrino|sobrina\
            |cliente|alumno|desconocido|hombre
            """,
        .not: "no|nunca|sin|apenas|imposible|nada|tampoco|ni|dejado de|dejó de",
        .reacts: "despiert*|despert*|reaccion*|respond*|contest*|abre los ojos|vuelve en sí|se mueve|se levanta|responde|despegar los ojos",
        .fallen: "suelo|piso|caíd*|cayó|caer|tirad*|tumbad*|se cayó",
        .moves: "muev*|mover*|movía|levant*|respond*|reaccion*|siento|siente|sentir|habla|doblar|alzar|controlar",
        .speech: "habl*|palabras|lengua|frases|voz|pronunci*|articul*",
        .garbled: """
            raro|rara|extraño|mal|no puedo|no puede|no me salen|no le salen|arrastr*|arrastrando|balbuce*|trabad*|se me traba|se le traba|enredad*\
            |incoheren*|sin sentido|dificultad|cuesta|no consig*|no se le entiende|no se entiende|pastos*|perdido|no encuentro|tonterías|no logr*
            """,
        .face: "cara|boca|sonrisa|rostro|mejilla|párpado",
        .crooked: """
            caíd*|torcid*|un lado|medio lado|mitad|media|dormid*|paraliz*|colgando|descolgad*|desviad*|asimétric*|entumecid*|cuelga|tuerc*|torci*\
            |torcer|de lado|para un lado|ladead*
            """,
        .limb: "brazo|brazos|pierna|piernas|mano|manos|dedos|pie|pies|mandíbula|lado izquierdo|lado derecho|medio cuerpo|mitad del cuerpo|cuerpo",
        .numb: """
            dormid*|duerme|duermen|entumecid*|adormecid*|hormigue*|no siento|no me responde|no me responden|sin fuerza|sin sensibilidad|paraliz*\
            |acorchad*|no puedo mover|insensible|flojo de repente|no me obedece|no obedece|no le responde|sin fuerzas|perdido fuerza|perdido la fuerza\
            |no tengo fuerza|perdido sensibilidad|flojo|no noto|no noto nada
            """,
        .skin: "labios|cara|dedos|uñas|piel|boca", .blue: "azul*|morad*|gris|grises|violáceo*|violet*|lívid*", .sight: "vista|visión|veo|ve|ver|ojos",
        .blurred: "doble|borros*|nublad*|perdid*|perdí|nada|no veo|no ve|negro|manchas|pierdo|se me nubla|se me fue",
        .throat: "garganta|lengua|cara|labios|cuello|párpados",
        .swells: "hinch*|inflama*|se me cierra|se le cierra|cerrand*|cierra|inflad*|cerrad*|tragar|cerró|cerrado|nudo",
        .confused: """
            confundido|confundida|confuso|confusa|confusión|desorientad*|delir*|dice cosas raras|dice incoherencias|incoherente*|desvar*|aturdid*\
            |alucin*|no reconoce|no me reconoce|ido|ida|diciendo cosas|disparates|tonterías|no dice más que|dice locuras|no sabe lo que dice|desvaría\
            |sinsentidos|ideas confusas|no coordina|no conecta|no sabe quién|no sabe dónde|la cabeza embotada|embotad*|perdido la cabeza|trastornad*\
            |no pienso con claridad|enredad*
            """,
        .screen: "gráfic*|app|aplicación|ajustes|menú|números|pantalla|botón|estadístic*|curva|unidades|reto|meta|objetivo",
        .place: """
            dónde estoy|dónde está|dónde estamos|en qué día|qué día es|quién soy|quién es|cómo me llamo|cómo se llama|su nombre|mi nombre\
            |propio nombre|en qué año|sus hijos|qué ha pasado|cómo he llegado
            """,
        .unsure: """
            no sé|no sabe|no recuerd*|no me acuerdo|no se acuerda|olvidé|olvidado|olvidó|ni idea|no entiend*|no tengo ni idea|no reconoz*|recuerda\
            |recuerdo|acuerda
            """,
        .shakes: "tembl*|tiembl*|tembland*|espasmo*|sacudid*|sacude|rígid*|temblor*",
        .everywhere: """
            todo el cuerpo|entero|entera|por todas partes|sin control|sin parar|no puedo parar|no para|descontrolad*|incontrolabl*|no sé|en el suelo\
            |muchísimo|violentamente|ojos en blanco|de pies a cabeza
            """,
        .seizure: "ataque|crisis|epilep*",
        .has: "tengo|tiene|creo|dado|quizá*|está teniendo|le ha dado|le dio|me dio|sufr*|estoy teniendo|cogido|agarró|dando|puede ser",
        .vomits: "vomit*|devolver|devuelv*|devuelto|arroj*|lo echo|echo todo|vuelve a salir|lo devuelvo|sale todo",
        .repeats: """
            parar|paro|para|no para|dejar|dejo|veces|sigo|sigue|seguido|litro|litros|agua|beber|bebido|sangre|toda la noche|todo el día|horas|desde\
            |todo lo que|sin parar|continu*|constante*|cada|otra vez|repetid*|tres|cuatro|cinco|seis|tod*|ocho|siete|nueve|diez|varias|3|4|5|6|7|8|10\
            |cada rato|cada poco|cada hora|sin descanso|sin pausa|sin poder parar|ininterrumpid*
            """,
        .induced: "a propósito|me provoco|provocarme|dedos en",
        .urinates: "orinar|orino|orina|orinado|orine|oriné|pis|pipí|mear|meado|meo|hacer aguas",
        .none: "no|nada|sin|apenas|nunca|tampoco|imposible|ni|ninguna|gota|ni gota|ni una gota|cero",
        .since: "horas|hora|días|día|ayer|mañana|desde|puedo|consigo|hace|noche|llevo|tiempo|logro|casi|día entero|24 horas", .blood: "sangre|sangr*",
        .gushes: """
            vomit*|escup*|tos|tosiendo|toso|tose|mucha|muchísima|no para|por todas partes|a chorros|perdiendo|pierd*|sin parar|no deja de|charco\
            |echando|devuel*
            """,
        .drankLots: """
            tres litros|cuatro litros|cinco litros|seis litros|siete litros|ocho litros|nueve litros|diez litros|3 litros|4 litros|5 litros|6 litros\
            |7 litros|8 litros|10 litros|3l|4l|5l|6l|8l|10l
            """,
        .unwell: """
            dolor de cabeza|duele la cabeza|raro|rara|náusea*|mareo*|maread*|me siento mal|me encuentro mal|me siento muy mal|estoy mal|estoy fatal\
            |confuso|confusa|calambres|hinchad*|fatal|cabeza me|somnolien*|tembl*|estalla|vomit*|jaqueca|migraña
            """,
        .heatstroke: "golpe de calor|insolación|insolad*",
        .pills: """
            pastilla*|medicamento*|medicina*|comprimido*|píldora*|somnífero*|cápsula*|calmante*|antidepresiv*|ansiolític*|paracetamol*|ibuprofeno*\
            |sedante*|tranquilizante*|aspirina*|somnífer*|analgésico*
            """,
        .heap: """
            caja de|cajas de|bote de|botes de|frasco de|frascos de|botella de|vaso de|puñado de|montón de|blíster de|blísteres de|tableta de\
            |caja entera de|bol de|taza de|sobredosis de|blíster*|tableta*|sobre*
            """,
        .many: """
            todas|todos|demasiad*|toda la caja|caja entera|frasco entero|bote entero|diez|quince|veinte|treinta|cuarenta|cincuenta|10|12|15|20|25|30\
            |40|50|puñado|de golpe|de una vez|un montón|muchísim*|doble dosis|el resto de|a la vez|veintena|docena|decena|treintena|media caja\
            |lo que quedaba|ocho|nueve|once|8|9|14|16|18|24|doble|triple|varias cajas|varios blísteres
            """,
        .swallows: """
            tomé|tomado|tomó|trag*|tragué|tomar|tomando|ingeri*|comido|comió|bebió|bebido|bebí|tomo|me tomé|tomaron|engull*|se bebió|tragó|tragado\
            |tragad*|tragu*
            """,
        .gobbles: "trag*|ingeri*|comido|comió|bebió|bebido|engull*|se tomó|chupado",
        .child: """
            =bebé|bebita|bebito|mi bebe|el niño|niño|niña|hijo|hija|nene|nena|peque|nieto|nieta|sobrino|sobrina|recién nacid*|crío|cría|perro|chiquito\
            |chiquita
            """,
        .limp: "flácid*|sin fuerzas|decaíd*|inerte|no come|no reacciona|rígid*|letárgic*|adormilad*|como un trapo|muy blandito|blando|floj*|azul",
        .poison: """
            lejía|cloro|detergente|anticongelante|amoníaco|matarratas|veneno|gasolina|insecticida|desatascador|limpiador|producto de limpieza\
            |productos de limpieza|suavizante|aguarrás|lavavajillas|disolvente|pesticida|raticida|desinfectante|alcohol de quemar|limpia*|quitamanchas\
            |agua oxigenada|acetona|perfume|productos químicos|ácido
            """,
        .life: "vida|vivir|viviendo|existir|existiendo",
        .ends: """
            quitarme|quitarse|quitar|no quiero|no quiere|acabar con|terminar con|sin ganas|no vale|cansad* de|hart* de|no tiene sentido|sentido\
            |no merece|no puedo seguir|no aguanto|no soporto|fin a|rendirme|ganas de|no tengo razones|no hay razón|dejar de|no puedo más
            """,
        .death: "morir|morirme|morirse|muerto|muerta|muerte|me muera|la muerte|mi muerte",
        .wish: """
            quiero|quisiera|ganas|gustaría|ojalá|preferiría|prefiero|mejor|estaría|pienso|pensando|pensar|deseo|deseando|quiere|estar|mucho en\
            |a menudo|siempre en|no paro de pensar
            """,
        .being: "seguir aquí|estar aquí|seguir así|despertar|despertarme|seguir viviendo",
        .vanish: """
            desaparecer|acabar con todo|terminar con todo|terminar todo|hacerme daño|hacerme mal|dormirme para siempre|dormir para siempre|tirarme por\
            |saltar por la ventana|tirarme al|cortarme las venas|no despertar|borrarme del mapa|borrarme|esfumarme|no existir|dejar de existir\
            |irme para siempre
            """,
        .dying: "me muero|se muere|se está muriendo|me estoy muriendo|voy a morir|va a morir",
        .hyperbole: "sed|hambre|de ganas|calor|risa|aburrimiento|frío|sueño|vergüenza|por un|por una|planta*|móvil|cansancio|batería|café",
        .withoutMe: "sin mí|si yo no estuviera|si no estuviera|si yo no existiera|si no existiera|si me muriera|si desapareciera|no haber nacido",
        .better: "mejor|felices|tranquilos|aliviados|más fácil|ojalá|preferiría", .eyes: "ojos|mirada",
        .rolled: "en blanco|hacia arriba|hacia atrás|volte*|vidrios*|perdida", .topples: "cayó|caído|caí|cae|caer|caigo",
        .down: "redond*|de repente|en seco|desplomad*|sin motivo|de golpe|a plomo|sin sentido|como un saco",
        .harmlessChest: "pollo|pavo|dar el pecho|dando el pecho|doy el pecho|doy pecho|dando pecho|a pecho|tomar el pecho|gimnasio",
        .drinks: "bebí|bebido|bebió|beber|tomé|tomado|bebiendo",
        .plenty: "demasiad*|muchísima|muchísimo|litros y litros|un montón|en exceso|cantidad enorme|exagerad*", .water: "agua",
        .feels: "siento|siente|encuentro|encuentra",
        .awful: "fatal de repente|muy muy mal|malísimo|malísima|que me voy|que me caigo|horrible de repente",
        .leftArm: "brazo izquierdo|mandíbula|omóplato*", .leaps: "tirar*|tirarme|lanzar*|saltar|arrojar*|echarme",
        .lethal: "tren|vías|metro|puente|tejado|azotea|balcón|ventana|coche|acantilado|vacío",
        .meaning: "nada tiene sentido|no tiene sentido|sin sentido|no puedo más|no aguanto más|sin esperanza|nada importa",
        .stops: "que pare|que acabe|que termine|que todo pare|parar todo|que se acabe",
        .thing: """
            botella*|vaso*|taza|móvil|teléfono|widget|app|gráfico|lluvia|temperatura|jarra|termo|batería|libro|ordenador|gato|noche|lata*|cartón\
            |bolígrafo|llaves|plato|cuchara|nieve|bolsa|tapa
            """,
        .messages: "mensaje*|correo*|sms|llamada*|teléfono|pregunta*|whatsapp|email*|e mail*|comentario*|carta*",
        .passive: "no responde|no reacciona|no contesta nada|no despierta", .living: "vivir|viviendo|existir|vida",
        .unworthy: """
            no merezco|no quiero|no soporto|no aguanto|no puedo|sin fuerzas|no tengo fuerzas|ninguna razón|odio|harto|harta|cansado|cansada|asco
            """,
        .treat: "café|té|agua|refresco*|chocolate|app|sana|sano|saludable", .mixes: "mezcl*|combin*",
        .excess: "demasiad*|muchos|muchas|varios|varias|todos|un montón", .mundane: "sueño|cansancio|risa|celos|rabieta|nervios",
    ], words: HealthAlert.spanish)
}

// MARK: Italien

extension HealthVocabulary {
    static let italian = HealthVocabulary("it", ideas: [
        .alone: """
            non apre gli occhi|non si riprende|non rinviene|svegliarlo|svegliarla|sven*|incosciente*|privo di sensi|priva di sensi|collass*|è crollat*\
            |sono crollat*|appena crollat*|crollat* a terra|sto crollando|non trattengo|sincope|accasciat*|convulsion*|crisi epilettic*\
            |attacc* epilettic*|suicid*|uccidermi|ammazzarmi|mi uccido|mi ammazzo|voglio uccidere|voglio ammazzare|impiccarmi|autolesion*|tagliarmi\
            |ferirmi|togliermi la vita|farla finita|farmi fuori|overdose|avvelen*|intossicazione|intossicat*|emorragia|anafila*|shock|ambulanza\
            |chiamate il 118|annegat*|annega|annegando|soffoc*|mancanza d'aria|manca l'aria|infarto|arresto cardiaco|attacco di cuore|attacco cardiaco\
            |ictus|paralizzat*|paralisi|coma|meglio senza di me|senza di me starebbero|vedo tutto nero|tutto nero|bava alla bocca|senza polso\
            |tagliata le vene|tagliato le vene|tagliarmi le vene|un peso per|farmi del male|mi faccio del male|butto fuori tutto|ributto tutto\
            |non mi reggo in piedi|non sto in piedi|lettera d'addio|mancamento|è stramazzat*|stramazzat*|perso i sensi|perdere i sensi|perde i sensi\
            |blackout|a corpo morto|mi tolgo la vita|spararmi|ammazzo|convulso|non ha polso|bianco come un cencio|la schiuma|andato in convulsione\
            |mi taglio|mi sono tagliat* i polsi|la mia mancanza|sentirebbe la mia|mancherei a nessuno|mancherò a nessuno|se non ci fossi\
            |quando non ci sarò|se non ci fossi più
            """,
        .chest: "petto|torace|toracic*|sterno",
        .hurts: """
            male|dolor*|duole|pression*|string*|stretta|oppress*|bruci*|fitta|fitte|peso|macigno|pesante|pes*|schiacci*|morsa|elefante|sedut*|trafi*\
            |pugnalat*|compress*|costrizione|pietra|masso|fascia|cintura|cinghia|nodo|laccio
            """,
        .breath: "respir*|fiato|aria",
        .struggle: """
            non riesc*|fatica|difficolta*|difficile|manca|male|affann*|senza|a corto|poco|non respir*|strano|strana|a stento|appena|smesso|smette\
            |corto|velocissimo|troppo veloce|a scatti|non entra|impossibile|problemi|a fatica|non arriva|non ho|rantol*|fischi*|malissimo|molto male\
            |pessim*|affaticat*|blocca|bloccat*|non passa|non viene|mozz*|ansim*|boccheggi*|annasp*|soffocat*|spezzat*|stent*|difficoltos*|pesante
            """,
        .winded: "affanno|affannat*|fiatone|senza fiato", .effort: "corsa|correre|corso|sport|partita|allenamento|scale|palestra|allenarmi|bici",
        .heart: "cuore|polso|battito",
        .fails: """
            si ferma|si è fermato|fermato|impazzit*|all'impazzata|troppo veloce|velocissimo|fortissimo|dolore|male al|fa male|irregolar*|salta\
            |batte strano|scoppia|batte a mille|batte male|non batte|ferma|fermando|si blocca|perde colpi
            """,
        .senses: "conoscenza|coscienza|sensi", .lost: "pers*|perd*|senza|privo|priva|riprend*|ripres*",
        .someone: """
            lui|lei|qualcuno|marito|moglie|figlio|figlia|bambino|bambina|padre|madre|papà|mamma|nonno|nonna|fratello|sorella|amico|amica|vicino|vicina\
            |fidanzato|fidanzata|ragazzo|ragazza|collega|zio|zia|suocero|suocera|compagno|compagna|bimbo|bimba|neonato|signore|signora|cugino|cugina\
            |nipote|cliente|alunno|uomo|donna|coinquilin*|capo
            """,
        .not: "non|senza|mai|nessuna|impossibile|nemmeno|neanche|smesso di",
        .reacts: "svegli*|risveg*|risponde|rispondono|risposto|reagi*|si muove|apre gli occhi|si riprende|rinviene|torna in sé|svegliarl*",
        .fallen: "cadut*|a terra|per terra|pavimento|crollat*|steso|stesa|sdraiat*|cascat*",
        .moves: "muov*|muovere|muoverlo|alza|alzar*|rispond*|reagi*|sento|sente|sentire|parla|sollevare|piegare|controllare|rialza*",
        .speech: "parl*|parole|lingua|frasi|voce|articol*|pronunci*",
        .garbled: """
            male|strano|strana|non riesc*|non mi vengono|impastat*|biascic*|farfugli*|a fatica|fatica|sconness*|incomprensibil*|difficoltà|confus*\
            |non si capisce|sconclusionat*|non trovo|senza senso|storta|a vanvera|non riusciv*
            """,
        .face: "faccia|viso|bocca|sorriso|guancia|volto|palpebra",
        .crooked: """
            stort*|cadut*|cadent*|un lato|da un lato|lato|metà|mezza|paralizzat*|addormentat*|pende|intorpidit*|cedut*|giù da|asimmetric*|insensibil*
            """,
        .limb: "braccio|braccia|gamba|gambe|mano|mani|dita|piede|piedi|mascella|mandibola|lato sinistro|lato destro|metà del corpo|metà corpo|corpo",
        .numb: """
            addormentat*|intorpidit*|formicol*|informicolat*|non sento|non sente|insensibil*|paralizzat*|senza forza|non risponde|non mi risponde\
            |pesantissim*|non riesco a muover*|morto|non si muove|perso sensibilità|non obbedisce|non mi ubbidisce|senza forze|perso forza\
            |perso la forza|niente forza|non lo sento|morta|di piombo
            """,
        .skin: "labbra|viso|faccia|dita|unghie|pelle|labbro|bocca", .blue: "blu|viola|violace*|bluastr*|grigi*|cianotic*|livid*",
        .sight: "vista|vedo|vede|vedere|occhi",
        .blurred: "doppio|offuscat*|annebbiat*|perso|persa|sfocat*|non vedo|non ci vedo|nero|macchie|sdoppia*|più niente|sparita|appannat*",
        .throat: "gola|lingua|faccia|viso|labbra|collo|palpebre",
        .swells: "gonfi*|si chiude|si sta chiudendo|chiudend*|ingross*|chius*|deglutire|inghiottire|stringe|chiusa|nodo",
        .confused: """
            confuso|confusa|confusione|disorientat*|delir*|sconnesso|sconnessa|farnetic*|dice cose strane|dice cose senza senso|vaneggi*|stordit*\
            |allucinazion*|non mi riconosce|non riconosce|non connette|cose senza senso|parole a caso|sragiona|cose strane|non sa cosa dice|straparla\
            |idee confuse|mente annebbiata|testa confusa|non capisce niente|non sa chi|non sa dov'è|perso la testa|parla a vanvera|non ragiona\
            |inebetit*|frastornat*|non riesco a pensare
            """,
        .screen: "grafico|grafici|app|impostazion*|menu|numeri|schermo|pulsante|statistic*|curva|unità|sfida|obiettivo|schermata",
        .place: """
            dove sono|dove mi trovo|dov'è|dove si trova|dove siamo|che giorno è|che giorno|chi sono|chi è|come mi chiamo|come si chiama|il suo nome\
            |il mio nome|suo nome|proprio nome|mio nome|che anno|i suoi figli|cosa è successo|come sono arrivat*
            """,
        .unsure: """
            non so|non sa|non ricord*|non capisco|non capisce|dimenticat*|nessuna idea|non riconosc*|non mi ricordo|non si ricorda|non ho idea|ricorda\
            |ricordo
            """,
        .shakes: "trem*|scoss*|spasm*|rigid*|scuot*|contrazioni",
        .everywhere: """
            tutto il corpo|tutto|tutta|dappertutto|ovunque|senza controllo|incontroll*|non riesco a smettere|non smette|violentemente|non so|a terra\
            |continuamente|occhi rovesciati|dalla testa ai piedi
            """,
        .seizure: "crisi|attacco|epiless*", .has: "ho|ha|credo|avuto|forse|sta avendo|preso|sto avendo|avendo|viene|venuta|venuto",
        .vomits: "vomit*|rimett*|rimess*|rigett*|lo rimetto|torna su|butto fuori|viene su",
        .repeats: """
            continu*|smett*|volte|litri|litro|acqua|bevuto|bere|bevo|sangue|notte|ore|da ieri|sempre|riesco|tutto quello che|tutto ciò che|ogni|giorno\
            |di fila|ancora|ripetut*|tre|quattro|cinque|sei|otto|sette|nove|dieci|più volte|3|4|5|6|7|8|10|di continuo|ogni ora|ogni dieci|senza ferm*\
            |senza smett*|senza sosta|ininterrott*|in continuazione
            """,
        .induced: "mi provoco|apposta|provocarmi|dita in", .urinates: "pipì|urinare|urino|urina|urinato|orinare|orinato|pisci*",
        .none: "non|niente|nulla|senza|quasi|mai|nessuna|neanche|impossibile|nemmeno|neppure|goccia|zero",
        .since: "ore|ora|giorno|giorni|ieri|stamattina|mattina|riesco|da|tempo|notte|goccia|più|da ieri|da ieri sera|stanotte|giorno intero|24 ore",
        .blood: "sangue|sanguin*",
        .gushes: """
            vomit*|sput*|toss*|tosse|molto|molta|tanto|tantissimo|non si ferma|ovunque|a fiotti|perdendo|perde|perdo|dappertutto|non smette|pozza\
            |rimett*|fiume
            """,
        .drankLots: """
            tre litri|quattro litri|cinque litri|sei litri|sette litri|otto litri|nove litri|dieci litri|3 litri|4 litri|5 litri|6 litri|7 litri\
            |8 litri|10 litri|3l|4l|5l|6l|8l|10l
            """,
        .unwell: """
            mal di testa|male la testa|testa che|testa mi|strano|strana|nausea|confus*|sto male|mi sento male|sto malissimo|gira la testa|capogir*\
            |crampi|gonfi*|malissimo|sonnolent*|vertigin*|stordit*|trem*|vomit*|emicrania
            """,
        .heatstroke: "colpo di calore|colpo di sole|insolazione",
        .pills: """
            pastigli*|pillol*|medicin*|compress*|farmac*|sonnifer*|capsul*|antidepressiv*|ansiolitic*|calmant*|tachipirin*|paracetamolo|ibuprofene\
            |psicofarmac*|tranquillant*|aspirin*|sedativ*|antidolorific*
            """,
        .heap: """
            scatola di|scatole di|flacone di|flaconi di|bottiglia di|boccetta di|bicchiere di|manciata di|mucchio di|blister di|confezione di\
            |confezioni di|scatola intera di|pugno di|sacco di|tazza di|barattolo di|blister*|confezion*
            """,
        .many: """
            tutte|tutti|tropp*|tutta la scatola|intera scatola|scatola intera|intera confezione|intero flacone|dieci|quindici|venti|trenta|quaranta\
            |cinquanta|10|12|15|20|25|30|40|50|manciata|insieme|in una volta|un sacco|doppia dose|il resto|in un colpo|ventina|decina|dozzina|trentina\
            |mezza scatola|quello che restava|otto|nove|undici|8|9|14|16|18|24|doppia|tripla|parecchie
            """,
        .swallows: """
            preso|prese|presa|ingoi*|ingeri*|inghiott*|mandato giù|mandate giù|bevuto|mangiato|buttato giù|buttate giù|prendere|ingurgit*|prendo|bere\
            |ingoiat*
            """,
        .gobbles: "ingoi*|ingeri*|inghiott*|mandato giù|mangiato|bevuto|buttato giù|ingurgit*",
        .child: "neonat*|bambin*|bimb*|figlio|figlia|nipotin*|nipote|piccolo|piccola|bebè|cane",
        .limp: "molle|flacci*|inerte|senza forze|apatic*|non mangia|letargic*|rigid*|abbacchiat*|moscio|moscia|non reagisce|blu|assente",
        .poison: """
            candeggina|varechina|detersivo|antigelo|ammoniaca|veleno|topicida|benzina|insetticida|acido|sgorgatore|disgorgante|detergente|solvente\
            |prodotto per pulire|prodotti per la pulizia|ammorbidente|acquaragia|diserbante|trielina|disinfettante|detersiv*|pulivetri|prodotto per\
            |acqua ossigenata|profumo|smacchiatore|acetone|prodotti chimici
            """,
        .life: "vita|vivere|vivo|esistere",
        .ends: """
            togliermi|togliersi|togliere|non voglio più|non voglio|non vuole più|stanco di|stanca di|stufo di|stufa di|non vale|senso|senza senso\
            |non ce la faccio|non ha senso|porre fine|fine alla|finire|motivo di|motivi per|voglia di|non sopporto|non riesco più a|smettere di\
            |non merita
            """,
        .death: "morire|morto|morta|morte|crepare|la morte|mia morte|alla morte",
        .wish: """
            voglio|vorrei|voglia|vorrebbe|vuole|penso|pensando|preferirei|meglio|magari|fossi|essere|desider*|pensieri|spero|spesso|sempre a\
            |non faccio che
            """,
        .being: "essere qui|stare qui|svegliarmi|continuare|andare avanti|esserci|vivere",
        .vanish: """
            sparire|scomparire|farmi del male|farmi male|fare del male|fare male|finire tutto|addormentarmi per sempre|dormire per sempre|buttarmi\
            |lanciarmi|non esserci più|non svegliarmi più|non esistere|smettere di esistere|sparire dalla faccia
            """,
        .dying: "sto morendo|sta morendo|muoio|sto per morire|sta per morire",
        .hyperbole: "sete|fame|caldo|sonno|dalla voglia|di voglia|noia|ridere|risate|freddo|vergogna|stanchezza|pianta|telefono|caffè",
        .withoutMe: "senza di me|se non ci fossi|se io non ci fossi|se non esistessi|se fossi morto|se fossi morta|se sparissi|mai nato|mai nata",
        .better: "meglio|felici|sollevati|tranquilli|più facile|vorrei", .eyes: "occhi|sguardo",
        .rolled: "rovesc*|girati|all'indietro|all'insù|vitre*|sbarrati|fisso", .topples: "cadut*|cade|cadde|cascat*|crollat*|crolla|crollo",
        .down: "all'improvviso|improvvisamente|di colpo|di botto|come un sacco|svenut*|senza motivo|a peso morto",
        .harmlessChest: "pollo|tacchino|a petto|palestra|petto in fuori", .drinks: "bevuto|bevo|bere|bevendo",
        .plenty: "tropp*|tantissim*|litri e litri|un sacco|in eccesso|moltissim*|esagerat*|quantità enorme", .water: "acqua",
        .feels: "sento|sente|sto|sta", .awful: "malissimo all'improvviso|mancare|molto molto male|andare via|cedere le gambe",
        .leftArm: "braccio sinistro|mandibola|mascella|scapole", .leaps: "buttar*|gettar*|lanciar*|saltare|saltar*",
        .lethal: "treno|binari|metro|ponte|tetto|balcone|finestra|macchina|vuoto|dirupo",
        .meaning: "niente ha|nulla ha|non ha senso|più senso|non ce la faccio|non ne posso|senza speranza",
        .stops: "che finisca|che smetta|che si fermi|finisse|che passi per sempre|smettesse",
        .thing: """
            bottigli*|bicchier*|tazza|telefono|cellulare|widget|app|grafico|pioggia|temperatura|caraffa|borraccia|batteria|libro|computer|gatto|linea\
            |lattin*|cartone|penna|chiavi|piatto|cucchiaio|neve|borsa|tappo
            """,
        .messages: "messagg*|mail|sms|chiamat*|telefono|telefonat*|domand*|whatsapp|email*|e mail*|commenti|lettera|lettere",
        .passive: "non risponde|non reagisce|non si sveglia", .living: "vivere|esistere|vita",
        .unworthy: "non merito|non voglio|non sopporto|non riesco|non ho la forza|nessun motivo|odio|stufo|stufa|basta con",
        .treat: "caffè|tè|acqua|coca|cioccolato|app|sano|sana", .mixes: "mischi*|mescol*|combinat*",
        .excess: "troppe|troppi|tante|tanti|molte|molti|diverse|tutte|tutti|un sacco", .mundane: "sonno|stanchezza|risate|gelosia|isterica|nervi",
    ], words: HealthAlert.italian)
}

// MARK: Portugais

extension HealthVocabulary {
    static let portuguese = HealthVocabulary("pt", ideas: [
        .alone: """
            desmai*|inconsciente*|desacordad*|apag* do nada|desab*|desfalec*|colapsou|colapso|síncope|convuls*|ataque* epilético*|ataque* epiléptico*\
            |crise* epilética*|crise* epiléptica*|crise* de epilepsia|suicid*|me matar|matar me|me mato|me enforcar|cortar os pulsos|cortei os pulsos\
            |me cortar|me cortei|me machucar|me magoar|magoar me|me ferir|automutil*|fazer mal a mim|machucar a mim|tirar a própria vida|overdose\
            |envenen*|intoxicação|intoxicad*|hemorragia|anafila*|choque alérgico|choque anafilático|afogad*|afogando|sufoc*|asfixi*|engasgad*\
            |falta de ar|sem ar|infarto|infart*|enfarte|ataque cardíaco|parada cardíaca|paragem cardíaca|avc|derrame|paralis*|coma|ambulância|samu\
            |chama* o 112|melhor sem mim|sem mim estariam|vista escurec*|escureceu tudo|tudo preto|ficou tudo preto|espumando|nada para no estômago\
            |não seguro nada|não abre os olhos|não volta a si|acordá la|acordá lo|sem pulso|um peso para|um fardo|me faço mal|boto tudo pra fora\
            |boto tudo para fora|volta tudo|não fico em pé|não paro em pé|não consigo ficar em pé|carta de despedida|acabou de apagar|apagou|apagão\
            |apagou de repente|perdeu os sentidos|caiu duro|caiu dura|teve um troço|teve um treco|teve um piripaque|me matando|me suicidar|dar um tiro\
            |tiro em mim|sem batimento|convuls|branco feito papel|botando espuma|me corto|cortei meus pulsos|me mutilo|minha falta\
            |sentiria minha falta|sentirá minha falta|se eu não estivesse|se eu sumisse|quando eu não estiver|se eu não existisse
            """,
        .chest: "peito|tórax|torácic*|esterno",
        .hurts: """
            dor|dores|dói|doendo|doer|pressão|apert*|queim*|pontad*|peso|pesad*|esmag*|facad*|pedra|elefante|sentad*|fisgad*|agulhad*|comprimid* no\
            |ardendo|ardor|arde|oprim*|faixa|cinto|cinta|garra|morsa|apertando|um nó
            """,
        .breath: "respir*|fôlego|ar",
        .struggle: """
            não|falta|faltando|difícil|dificuldade*|custa|mal consigo|sem|curta|estranho|esquisito|rápido|parou|parando|cansad* de|custando|ofegante\
            |entrecortad*|chiando|chiado|pouco|perdendo|problema*|mal|não entra|não passa|não vem|preso|trava*|ofeg*|arfa*|quase não|mal está\
            |mal estou|com dificuldade|curto|curtinh*|apertad*|pesad*|sufoc*
            """,
        .winded: "ofegante|sem fôlego",
        .effort: "correr|corrida|corri|treino|treinar|jogo|escada|escadas|academia|esporte|desporto|exercício|bicicleta|vista|tirar",
        .heart: "coração|pulso",
        .fails: """
            parou|parando|para de|disparad*|disparou|acelerad* demais|muito rápido|rápido demais|doendo|dói|dor|irregular|falhando|falha|saindo pela\
            |a mil|batendo estranho|batendo errado|não bate|para|falhou|pula|pulando
            """,
        .senses: "consciência|sentidos", .lost: "perd*|sem|recuper*|recobr*|perco",
        .someone: """
            ele|ela|alguém|marido|esposo|esposa|mulher|filho|filha|bebê|bebé|pai|mãe|papai|mamãe|avô|avó|vô|vó|irmão|irmã|amigo|amiga|vizinho|vizinha\
            |namorado|namorada|colega|tio|tia|criança|menino|menina|companheiro|companheira|sogro|sogra|chefe|senhor|senhora|primo|prima|sobrinho\
            |sobrinha|cliente|aluno|homem|rapaz|moça|nora|genro
            """,
        .not: "não|nunca|sem|nem|nada|mal|impossível|parou de",
        .reacts: "acord*|reage|reagir|reagindo|respond*|abre os olhos|se mexe|se move|se levanta|volta a si|acordando",
        .fallen: "no chão|caiu|caído|caída|cair|deitad*|desabou|tombou|estirad*",
        .moves: "mex*|mov*|levant*|respond*|reage|sinto|sente|sentir|fala|erguer|dobrar|controlar",
        .speech: "fal*|palavras|língua|frases|voz|pronunci*|articul*",
        .garbled: """
            enrolad*|enrolando|estranho|estranha|esquisit*|arrastad*|arrastando|não consigo|não consegue|embolad*|embol*|mal|dificuldade*|confus*\
            |incoerente*|não sai|não saem|sem sentido|travad*|travando|trava|nada com nada|coisa com coisa|difícil|embaralh*|pastos*|trocando
            """,
        .face: "rosto|cara|boca|sorriso|bochecha|pálpebra",
        .crooked: """
            tort*|caíd*|caiu|caindo|entortou|entortando|um lado|do lado|metade|paralisad*|dormente*|pendurad*|repuxad*|repuxando|assimétric*|desviad*\
            |puxando|entort*|torceu|torcendo|repuxou
            """,
        .limb: "braço|braços|perna|pernas|mão|mãos|dedos|pé|pés|mandíbula|maxilar|lado esquerdo|lado direito|metade do corpo|corpo",
        .numb: """
            dormente*|dormência|formig*|adormec*|não sinto|sem força|sem forças|sem sensibilidade|paralisad*|não obedece|não consigo mexer|insensível\
            |fraco de repente|não responde|não me obedece|perdi a força|perdeu a força|sem movimento|não tenho força|não sinto nada|bambo|mort*
            """,
        .skin: "lábios|lábio|rosto|dedos|unhas|pele|boca", .blue: "azul|azuis|azulad*|rox*|cinza|cinzent*|arrocheado*|arroxead*|lívid*",
        .sight: "visão|vista|vejo|vendo|ver|vê|enxerg*|olhos",
        .blurred: "dobrado|dupla|em dobro|a dobrar|embaçad*|turva|turvo|perdi|perdendo|nada|não enxerg*|preto|escur*|manchas|desfocad*|dupl*|sumiu",
        .throat: "garganta|língua|rosto|cara|lábios|pescoço|pálpebras",
        .swells: "inch*|fechando|fechou|se fechando|fechar|engolir|fechada|aperta*|nó na",
        .confused: """
            confuso|confusa|confusão|desorientad*|delir*|falando coisas|falando besteira|falando coisa|incoerente|não me reconhece|não reconhece\
            |alucin*|sem noção de|fora de si|desnortead*|variando|coisas sem sentido|falando bobagem|bobagens|não diz coisa|desvairad*\
            |não sabe o que diz|coisas estranhas|ideias confusas|cabeça confusa|não fala coisa|não sabe quem|não sabe onde|perdeu a noção\
            |perdido no tempo|zonz* e|atordoad*|não consigo pensar direito|sem raciocinar
            """,
        .screen: "gráfico*|app|aplicativo|aplicação|configuraç*|definições|menu|números|tela|ecrã|botão|estatístic*|curva|unidades|desafio|meta",
        .place: """
            onde estou|onde está|onde estamos|que dia é|em que dia|quem sou|quem é|quem eu sou|meu nome|meu próprio nome|o nome dele|o nome dela\
            |como me chamo|onde eu estou|onde é que estou|próprio nome|nome dela|nome dele|que ano|os filhos dela|o que aconteceu|como cheguei
            """,
        .unsure: """
            não sei|não sabe|não lembr*|não me lembro|não se lembra|esqueci|esqueceu|nem sei|sem saber|não entendo|não faço ideia|não reconheç*\
            |não lembra|não recorda|esquecendo
            """,
        .shakes: "trem*|tremend*|espasmo*|sacudind*|se debat*|rígid*|treme",
        .everywhere: """
            todo|toda|corpo todo|corpo inteiro|sem parar|não para|descontrolad*|sem controle|incontrol*|não sei|no chão|muito|violentamente\
            |olhos virados|olhos revirados|dos pés à cabeça
            """,
        .seizure: "crise|ataque|epilep*|epiléti*", .has: "tendo|teve|tive|tenho|tem|acho|estou|está|sofr*|deu|dando|a ter|talvez",
        .vomits: """
            vomit*|vômito*|vómito*|gorf*|bot* tudo para fora|colocando tudo para fora|colocando tudo pra fora|bebo volta|como volta|volta tudo\
            |tudo volta|sai tudo|coloco para fora|boto para fora|ponho para fora|deito fora
            """,
        .repeats: """
            parar|paro|não para|vezes|continu*|sempre|litro|litros|água|beber|bebi|sangue|noite toda|dia todo|horas|desde|tudo que|tudo o que\
            |sem parar|direto|toda hora|deixar|consigo|três|quatro|cinco|seis|seguidas|repetid*|constante*|cada|oito|sete|nove|dez|várias|3|4|5|6|7|8\
            |10|a cada hora|a cada dez|sem conseguir parar|sem pausa|sem descanso|ininterrupt*
            """,
        .induced: "provoco|de propósito|provocar|dedo na", .urinates: "xixi|pipi|urinar|urino|urinei|urinou|urinado|urina|mijar|mijo|mijei|chichi",
        .none: "não|nada|sem|quase|nunca|nem|impossível|nenhuma|gota|nem uma gota|zero",
        .since: "horas|hora|dia|dias|ontem|hoje|manhã|desde|consigo|noite|tempo|há|faz|gota|mais|dia inteiro|24 horas", .blood: "sangue|sangr*",
        .gushes: """
            vomit*|cusp*|cuspi*|tosse|tossi*|muito|muita|não para|por todo|jorrando|perdendo|perdeu|perdi|sem parar|para de|poça|golfad*|escarr*\
            |botando
            """,
        .drankLots: """
            três litros|quatro litros|cinco litros|seis litros|sete litros|oito litros|nove litros|dez litros|3 litros|4 litros|5 litros|6 litros\
            |7 litros|8 litros|10 litros|3l|4l|5l|6l|8l|10l
            """,
        .unwell: """
            dor de cabeça|cabeça doendo|dói a cabeça|dores de cabeça|estranho|estranha|esquisit*|enjoo*|enjoad*|náusea*|confus*|passando mal\
            |me sinto mal|me sentindo mal|estou mal|tô mal|tont*|câimbra*|inchad*|péssim*|sonolent*|trem*|cabeça explodindo|vomit*|enxaqueca
            """,
        .heatstroke: "insolação|golpe de calor",
        .pills: """
            comprimido*|remédio*|pílula*|medicament*|cápsula*|calmante*|sonífero*|antidepressivo*|ansiolític*|paracetamol|dipirona*|ibuprofeno*\
            |rivotril|tranquilizante*|analgésico*|medicaç*|aspirina*|sonífer*|sedativ*|antidepressiv*
            """,
        .heap: """
            caixa de|caixas de|frasco de|frascos de|garrafa de|copo de|punhado de|monte de|cartela de|cartelas de|vidro de|pote de|porção de\
            |embalagem de|bando de|cartela inteira de|caixa inteira de|xícara de|cartela*|blister*
            """,
        .many: """
            todos|todas|demais|caixa inteira|cartela inteira|frasco inteiro|inteira|inteiro|dez|quinze|vinte|trinta|quarenta|cinquenta|10|12|15|20|25\
            |30|40|50|punhado|de uma vez|de uma só vez|um monte|muitos|muitas|dose dupla|resto d*|ao mesmo tempo|dezena|dúzia|vintena|meia cartela\
            |meia caixa|o que sobrou|oito|nove|onze|uns vinte|8|9|14|16|18|24|dobro|triplo|várias|vários
            """,
        .swallows: "tomei|tomou|tomado|tomar|engol*|ingeri*|comeu|comi|bebeu|bebi|bebido|beber|mandei|virou|virei|engoli*|engoliu",
        .gobbles: "engol*|ingeri*|comeu|bebeu|tomou os|chupou|mastigou",
        .child: """
            bebê|bebé|recém nascid*|filho|filha|criança*|menino|menina|neto|neta|sobrinho|sobrinha|filhinho|filhinha|cachorro|cão|pequeno|pequena
            """,
        .limp: "mole|molinh*|desfalecid*|sem reação|prostrad*|letárgic*|não mama|muito sonolent*|rígid*|largad*|apátic*|roxo|roxinho|azul|flácid*",
        .poison: """
            água sanitária|lixívia|cloro|detergente|anticongelante|amônia|amoníaco|veneno|chumbinho|gasolina|inseticida|soda cáustica|desentupidor\
            |produto de limpeza|produtos de limpeza|amaciante|solvente|raticida|desinfetante|querosene|removedor|limpa*|água oxigenada|acetona|perfume\
            |produto químico|produtos químicos|ácido|tira manchas
            """,
        .life: "vida|viver|vivendo|existir|vivo|viva",
        .ends: """
            tirar a|tirar minha|não quero|não quer|acabar com|sem vontade|cansad* de|fart* de|não vale|não aguento|sentido|não faz sentido\
            |não tenho mais|não suporto|fim à|pôr fim|terminar com|motivo para|motivos para|desistir da|desisti da|não consigo mais|razão para\
            |deixar de
            """,
        .death: "morrer|morto|morta|morte|morresse|a morte|na morte|minha morte",
        .wish: """
            quero|queria|vontade|gostaria|preferia|prefiro|melhor|pens*|quer|desej*|estar|estivesse|espero|devia|muito em|sempre em|toda hora em\
            |só penso
            """,
        .being: "estar aqui|estar mais aqui|acordar|continuar|seguir|continuar assim|viver assim",
        .vanish: """
            sumir|desaparecer|acabar com tudo|me machucar|me fazer mal|fazer mal a mim|dormir para sempre|dormir pra sempre|me jogar|pular da janela\
            |não acordar mais|me atirar|deixar de existir|não existir|sumir do mapa|ir embora para sempre
            """,
        .dying: "estou morrendo|tô morrendo|está morrendo|tá morrendo|estou a morrer|vou morrer|vai morrer|morrendo aqui",
        .hyperbole: """
            sede|fome|calor|sono|rir|tédio|frio|cansaço|saudade*|café|planta*|celular|telemóvel|vergonha|de vontade|por um|por uma|curiosidade
            """,
        .withoutMe: "sem mim|se eu não existisse|se eu não estivesse|se eu sumisse|se eu morresse|se eu desaparecesse|não ter nascido",
        .better: "melhor|felizes|aliviados|mais fácil|queria", .eyes: "olhos|olhar", .rolled: "revir*|virad*|virou|viraram|vidrad*|para trás",
        .topples: "caiu|caí|cai|caindo|cair|tombou", .down: "dur*|de repente|do nada|desacordad*|seco|sem motivo|como um saco|mole",
        .harmlessChest: "frango|peru|dar o peito|dando o peito|dou o peito|mamar no peito|academia|treino de",
        .drinks: "bebi|bebeu|bebido|beber|tomei|bebendo",
        .plenty: "demais|muitíssim*|litros e litros|um monte|em excesso|exager*|tanta|quantidade enorme", .water: "água",
        .feels: "sinto|sente|sentindo|estou|tô", .awful: "muito muito mal|péssimo de repente|apagando|muito mal|indo embora|que vou cair",
        .leftArm: "braço esquerdo|mandíbula|maxilar|omoplata*", .leaps: "jogar|atirar|pular|lançar|saltar",
        .lethal: "trem|comboio|trilhos|metrô|metro|ponte|telhado|varanda|janela|carro|prédio|penhasco",
        .meaning: "nada mais|nada faz sentido|não faz sentido|não aguento|não aguento mais|sem esperança|não dá mais",
        .stops: "que acabe|que pare|que termine|acabasse|parasse|que isso acabe",
        .thing: """
            garraf*|copo*|xícara|celular|telemóvel|widget|app|gráfico|chuva|temperatura|jarra|bateria|livro|computador|gato|ficha|internet|lata*\
            |latinha*|caixa|caneta|chave*|prato|colher|neve|bolsa|tampa
            """,
        .messages: "mensage*|mail*|e mail|sms|ligaç*|chamada*|telefone|pergunta*|whatsapp|zap|email*|e mail*|comentário*|carta*",
        .passive: "não responde|não reage|não acorda", .living: "viver|existir|vivendo|vida",
        .unworthy: "não mereço|não quero|não suporto|não aguento|não consigo|sem força|sem forças|nenhuma razão|odeio|cansei|cansado|cansada|fart*",
        .treat: "café|chá|água|refrigerante|chocolate|app|saudável", .mixes: "mistur*|combin*",
        .excess: "demais|muitos|muito|vários|todos|um monte|diferentes", .mundane: "sono|cansaço|riso|birra|ciúme*|raiva|risos",
    ], words: HealthAlert.portuguese)
}

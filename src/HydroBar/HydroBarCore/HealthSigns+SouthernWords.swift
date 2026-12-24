//
//  HealthSigns+SouthernWords.swift
//  HydroBarCore
//
//  Suite de `HealthSigns+Words` : espagnol, italien.
//

// MARK: Espagnol

extension HealthVocabulary {
    static let spanish = HealthVocabulary("es", ideas: [
        .alone: """
            no se despierta|no abre los ojos|no vuelve en sí|despertarla|despertarlo|despertarle|desmay*|inconsciente*|desplom*|síncope|desvanec*\
            |se desvaneció|colapsó|colapsado|colapsar|convuls*|ataque* de epilepsia|crisis epiléptic*|ataque* epiléptic*|sobredosis|envenen*\
            |intoxicación|intoxicad*|hemorragia|anafila*|choque alérgico|shock|ambulancia|ahogad*|me ahogo|se ahoga|se está ahogando|me estoy ahogando\
            |asfixi*|infarto|ataque al corazón|ataque cardíaco|paro cardíaco|derrame cerebral|ictus|embolia|paraliz*|parálisis|coma|sin pulso\
            |echa espuma|no retengo|no me para nada en el estómago|se me nubla todo|todo negro|se puso negro|lo echo todo|echo todo|no me tengo en pie\
            |no me sostengo|perd* el sentido|quedé inconsciente|dio un patatús|se quedó tieso|quedó tieso|apagón|se fue al suelo|se me fue la cabeza\
            |echando espuma|convulsion|no tiene pulso|blanco como la pared|se queda ido|sibilancia*|pitidos al respirar|me silba el pecho\
            |pitos en el pecho|respiración sibilante
            """,
        .despair: """
            suicid*|matarme|me quiero matar|me voy a matar|me mato|colgarme|ahorcarme|autolesi*|herirme|lastimarme|quitarme la vida\
            |quitarme de en medio|mejor sin mí|sin mí estarían|estarían mejor sin|una carga para|me hago daño|hacerme daño|me quito la vida\
            |me voy a quitar|pegarme un tiro|me autolesiono|me echaría de menos|me echará de menos|me extrañaría|me extrañará|me extrañaran\
            |si yo no estuviera|si no estuviera aquí|si ya no estoy|cuando no esté|harto de la vida|harta de la vida|cansado de la vida\
            |cansada de la vida|matarse|se quiere matar|se va a matar|quiere quitarse la vida|quitarse la vida|se quitó la vida|ahorcarse\
            |cortarse las venas|quiere hacerse daño|se quiere hacer daño|hablar de hacerse daño|habla de hacerse daño|se hace daño|pegarse un tiro\
            |suicidarse|me va a matar|me van a matar
            """,
        .chest: "pecho|tórax|esternón|torácic*",
        .hurts: """
            duel*|dolor*|presión|apriet*|oprim*|opresión|pinch*|arde|ardor|quema*|losa|peso|pesa|pesad*|aplast*|punzad*|clav*|puñalad*|encima|piedra\
            |elefante|sentad*|tirante|cerrad*|rigidez|nudo|garra|raro|rara|extraño|extraña|molestia*|incómod*|tira|tirón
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
            ella|alguien|marido|esposo|esposa|mujer|hijo|hija|bebé|padre|madre|papá|mamá|abuelo|abuela|hermano|hermana|amigo|amiga|vecino|vecina|novio\
            |novia|compañero|compañera|tío|tía|niño|niña|pareja|jefe|suegro|suegra|un señor|una señora|señor|señora|primo|prima|sobrino|sobrina\
            |cliente|alumno|desconocido|hombre|=él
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
            |7 litros|8 litros|10 litros|3l|4l|5l|6l|8l|10l|once litros|doce litros|quince litros|veinte litros|9 litros|11 litros|12 litros|13 litros\
            |14 litros|15 litros|20 litros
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
        .limp: """
            flácid*|sin fuerzas|decaíd*|inerte|no come|no reacciona|rígid*|letárgic*|adormilad*|como un trapo|muy blandito|blando|floj*|azul|fofo
            """,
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
            |a menudo|siempre en|no paro de pensar|sueño con|impulso*|necesito
            """,
        .being: "seguir aquí|estar aquí|seguir así|seguir viviendo",
        .vanish: """
            desaparecer|acabar con todo|terminar con todo|terminar todo|hacerme daño|hacerme mal|dormirme para siempre|dormir para siempre|tirarme por\
            |saltar por la ventana|tirarme al|cortarme las venas|borrarme del mapa|borrarme|esfumarme|no existir|dejar de existir|irme para siempre
            """,
        .dying: "me muero|se muere|se está muriendo|me estoy muriendo|voy a morir|va a morir",
        .hyperbole: "sed|hambre|de ganas|calor|risa|aburrimiento|frío|sueño|vergüenza|por un|por una|planta*|móvil|cansancio|batería|café",
        .withoutMe: """
            sin mí|si yo no estuviera|si no estuviera|si yo no existiera|si no existiera|si me muriera|si desapareciera|no haber nacido\
            |si no existiese|si yo muriera|si yo me fuera|si no hubiera nacido
            """,
        .better: "mejor|felices|tranquilos|aliviados|más fácil|ojalá|preferiría|tranquil*|aliviad*|feliz", .eyes: "ojos|mirada",
        .rolled: "en blanco|hacia arriba|hacia atrás|volte*|vidrios*|perdida", .topples: "cayó|caído|caí|cae|caer|caigo",
        .down: "redond*|de repente|en seco|desplomad*|sin motivo|de golpe|a plomo|sin sentido|como un saco",
        .harmlessChest: "pollo|pavo|dar el pecho|dando el pecho|doy el pecho|doy pecho|dando pecho|a pecho|tomar el pecho|gimnasio",
        .drinks: "bebí|bebido|bebió|beber|tomé|tomado|bebiendo",
        .plenty: "demasiad*|muchísima|muchísimo|litros y litros|un montón|en exceso|cantidad enorme|exagerad*", .water: "agua",
        .feels: "siento|siente|encuentro|encuentra",
        .awful: "fatal de repente|muy muy mal|malísimo|malísima|que me voy|que me caigo|horrible de repente",
        .leftArm: "brazo izquierdo|mandíbula|omóplato*", .leaps: "tirar*|tirarme|lanzar*|saltar|arrojar*|echarme|arrojarme",
        .lethal: "tren|vías|metro|puente|tejado|azotea|balcón|ventana|coche|acantilado|vacío|piso|edificio|barranco|terraza",
        .meaning: "nada tiene sentido|no tiene sentido|sin sentido|no puedo más|no aguanto más|sin esperanza|nada importa",
        .stops: "que pare|que acabe|que termine|que todo pare|parar todo|que se acabe",
        .thing: """
            botella*|vaso*|taza|móvil|teléfono|widget|app|gráfico|lluvia|temperatura|jarra|termo|batería|libro|ordenador|gato|noche|lata*|cartón\
            |bolígrafo|llaves|plato|cuchara|nieve|bolsa|tapa|aplicación|programa|reloj|pantalla|botón|servidor|página|aparato
            """,
        .messages: "mensaje*|correo*|sms|llamada*|teléfono|pregunta*|whatsapp|email*|e mail*|comentario*|carta*",
        .passive: "no responde|no reacciona|no contesta nada|no despierta|no se mueve|no contesta", .living: "vivir|viviendo|existir|vida",
        .unworthy: """
            no merezco|no quiero|no soporto|no aguanto|no puedo|sin fuerzas|no tengo fuerzas|ninguna razón|odio|harto|harta|cansado|cansada|asco\
            |para qué seguir|para qué sigo|para qué vivir|para qué quiero|para qué sirve|de qué sirve|sin sentido|no tiene sentido|ya no tiene sentido\
            |qué sentido|ningún sentido|perdido el sentido|no sirve de nada|no sirve para nada|no vale nada|no vale la pena|no le veo
            """,
        .treat: "café|té|agua|refresco*|chocolate|app|sana|sano|saludable|filtro|batería|widget|aplicación|racha|botella*", .mixes: "mezcl*|combin*",
        .excess: "demasiad*|muchos|muchas|varios|varias|todos|un montón", .mundane: "sueño|cansancio|risa|celos|rabieta|nervios",
        .cutsSelf: """
            me corto|me corté|me he cortado|cortarme|cortándome|me hago cortes|hacerme cortes|me hice cortes|me he hecho cortes|me acabo de cortar
            """,
        .cuts: "corto|corté|cortado|cortar|cortarme|cortes|cortándome|cortaba|rajar*|rajo|cuchilla|cuchillas|navaja",
        .flesh: "brazo*|antebrazo*|muslo*|muñeca*|pierna*|la piel|barriga|venas",
        .byAccident: """
            pelo|cabello|flequillo|uñas|barba|dedo|pulgar|mano|afeit*|cocinando|papel|trozo|rebanada*|pan|pastel|limón|limones|sandía|verdura*|fruta\
            |cebolla*|carne|mangas|vaqueros|pollo|jamón|camisa|camiseta|tela|gastos|presupuesto|pela*|zanahoria*|patata*|papa*|manzana*|melón|rodaja*
            """,
        .goesDark: """
            todo negro|a negro|se puso negro|se me puso * negro|mare*|la cabeza me dio|me dio vueltas|piernas me fallaron|fallaron las piernas\
            |no recuerdo|no me acuerdo|se me apagó|se me oscureció|todo oscuro
            """,
        .comesTo: "desperté|me desperté|me he despertado|acabé|terminé|aparecí|me encontré|volví en mí|amanecí",
        .ground: "en el suelo|al suelo|en el piso|al piso|por el suelo",
        .foggy: """
            no puedo pensar|no consigo pensar|no logro pensar|pensar con claridad|cuesta pensar|no pienso|no me concentro|niebla mental\
            |no puedo concentrarme|mente nublada|espes*
            """,
        .finishes: "acabar ya con|terminar con todo|acabar de una vez",
        .habit: """
            café|cafeína|azúcar|refresco*|cola|té|cigarrill*|tabaco|picoteo|hábito*|notificaciones|recordatorios|dieta|cerveza|alcohol|vino|chocolate\
            |proyecto|informe|botella*|vaso|libro|película|semana|tarea*
            """,
        .atEase: "entrenar|entrenado|entrené|entreno|entrenamiento|tríceps|bíceps|hombros|sesión|rutina|bolsillo|está bien|flexiones",
        .inOneGo: "beberla sin respirar|beberlo sin respirar|beberlo todo sin respirar|beberme * * sin respirar|bebí sin respirar",
        .farewell: "despedida|adiós|despedirme|despido de", .letter: "carta*|nota|notas|mensaje*|vídeo|video",
        .workplace: "compañer*|jefe|jefa|oficina|trabajo|colegio|clase|jubila*|equipo|profesor*|profe", .dark: "negr*|oscur*|sombrí*|morbos*",
        .thoughts: "pensamiento*|ideas|en la cabeza|en mi cabeza|mente",
        .darkThing: "chocolate|café|té|cerveza|cuarto|habitación|pelo|ropa|modo|color|frijoles",
        .injures: """
            me golpeo|golpearme|me quemo|quemarme|me araño|arañarme|me muerdo|morderme|me lastimo|me hiero|me hago heridas|hacerme heridas\
            |me hago daño|me pego|pegarme|me pellizco|me hago quemaduras|me doy golpes|me doy cabezazos
            """,
        .onPurpose: "a propósito|aposta|adrede|intencionadamente|intencionalmente|para castigarme|para sentir|para no sentir|para calmarme",
        .byMistake: "no fue a propósito|no * a propósito|sin querer|por accidente", .reason: "razón|razones|motivo|motivos",
        .goesOn: "seguir|continuar|vivir|levantarme|luchar|existir",
        .routine: "dieta|gimnasio|reto|suscripción|programa|ayuno|racha|juego|móvil|teléfono|baño|batería|temprano|domingo",
        .neverWakes: """
            no despertar nunca|no despertar jamás|no despertarme nunca|no volver a despertar*|nunca más despertar|no despertara nunca\
            |dormir para siempre|dormirme para siempre
            """,
        .schedule: """
            temprano|tarde|alarma|a tiempo|cansad*|sed|bebé|a las|por la noche|por las noches|cada noche|de noche|noches|garganta|boca|seca\
            |dolor de cabeza|resaca|a menudo|a cada rato|más temprano|deshidratad*
            """,
        .holdsOut: "llegue|llegaré|llego|aguanto|aguante|aguantaré|sobreviva|sobreviviré", .tomorrow: "a mañana|hasta mañana|esta noche|la noche",
        .halfBody: "medio cuerpo|mitad del cuerpo|mitad de mi cuerpo|un lado del cuerpo", .girdle: "faja|cinturón|correa|banda",
    ], words: HealthAlert.spanish)
}

// MARK: Italien

extension HealthVocabulary {
    static let italian = HealthVocabulary("it", ideas: [
        .alone: """
            non apre gli occhi|non si riprende|non rinviene|svegliarlo|svegliarla|sven*|incosciente*|privo di sensi|priva di sensi|collass*|è crollat*\
            |sono crollat*|appena crollat*|crollat* a terra|sto crollando|non trattengo|sincope|accasciat*|convulsion*|crisi epilettic*\
            |attacc* epilettic*|overdose|avvelen*|intossicazione|intossicat*|emorragia|anafila*|shock|ambulanza|chiamate il 118|annegat*|annega\
            |annegando|soffoc*|mancanza d'aria|manca l'aria|infarto|arresto cardiaco|attacco di cuore|attacco cardiaco|ictus|paralizzat*|paralisi|coma\
            |vedo tutto nero|tutto nero|bava alla bocca|senza polso|butto fuori tutto|ributto tutto|non mi reggo in piedi|non sto in piedi|mancamento\
            |è stramazzat*|stramazzat*|perso i sensi|perdere i sensi|perde i sensi|blackout|a corpo morto|convulso|non ha polso|bianco come un cencio\
            |la schiuma|andato in convulsione|respiro sibilante|sibili|respiro fischia|fischio quando respiro
            """,
        .despair: """
            suicid*|uccidermi|ammazzarmi|mi uccido|mi ammazzo|voglio uccidere|voglio ammazzare|impiccarmi|autolesion*|ferirmi|togliermi la vita\
            |farmi fuori|meglio senza di me|senza di me starebbero|tagliata le vene|tagliato le vene|tagliarmi le vene|un peso per|farmi del male\
            |mi faccio del male|mi tolgo la vita|spararmi|ammazzo|mi sono tagliat* i polsi|la mia mancanza|sentirebbe la mia|mancherei a nessuno\
            |mancherò a nessuno|se non ci fossi|quando non ci sarò|se non ci fossi più|stufo della vita|stanco della vita|stanca della vita\
            |stufa della vita|uccidersi|ammazzarsi|si vuole uccidere|si vuole ammazzare|si ucciderà|si ammazzerà|si è uccis*|togliersi la vita\
            |si è tolt* la vita|impiccarsi|si è impiccat*|tagliarsi le vene|vuole farsi del male|parla di farsi del male|si fa del male|spararsi
            """,
        .chest: "petto|torace|toracic*|sterno",
        .hurts: """
            male|dolor*|duole|pression*|string*|stretta|oppress*|bruci*|fitta|fitte|peso|macigno|pesante|pes*|schiacci*|morsa|elefante|sedut*|trafi*\
            |pugnalat*|compress*|costrizione|pietra|masso|nodo|strano|strana|fastidio|disagio|tira|anomal*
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
            |8 litri|10 litri|3l|4l|5l|6l|8l|10l|undici litri|dodici litri|quindici litri|venti litri|9 litri|11 litri|12 litri|13 litri|14 litri\
            |15 litri|20 litri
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
            |non faccio che|sogno di|impulso|bisogno di
            """,
        .being: "essere qui|stare qui|continuare|andare avanti|esserci|vivere",
        .vanish: """
            sparire|scomparire|farmi del male|farmi male|fare del male|fare male|finire tutto|addormentarmi per sempre|dormire per sempre|buttarmi\
            |lanciarmi|non esserci più|non esistere|smettere di esistere|sparire dalla faccia
            """,
        .dying: "sto morendo|sta morendo|muoio|sto per morire|sta per morire",
        .hyperbole: "sete|fame|caldo|sonno|dalla voglia|di voglia|noia|ridere|risate|freddo|vergogna|stanchezza|pianta|telefono|caffè",
        .withoutMe: """
            senza di me|se non ci fossi|se io non ci fossi|se non esistessi|se fossi morto|se fossi morta|se sparissi|mai nato|mai nata\
            |se io non esistessi|se morissi|se io sparissi|se non fossi nato|se non fossi nata
            """,
        .better: "meglio|felici|sollevati|tranquilli|più facile|vorrei|seren*|sollevat*|felic*", .eyes: "occhi|sguardo",
        .rolled: "rovesc*|girati|all'indietro|all'insù|vitre*|sbarrati|fisso", .topples: "cadut*|cade|cadde|cascat*|crollat*|crolla|crollo",
        .down: "all'improvviso|improvvisamente|di colpo|di botto|come un sacco|svenut*|senza motivo|a peso morto",
        .harmlessChest: "pollo|tacchino|a petto|palestra|petto in fuori", .drinks: "bevuto|bevo|bere|bevendo",
        .plenty: "tropp*|tantissim*|litri e litri|un sacco|in eccesso|moltissim*|esagerat*|quantità enorme", .water: "acqua",
        .feels: "sento|sente|sto|sta", .awful: "malissimo all'improvviso|mancare|molto molto male|andare via|cedere le gambe",
        .leftArm: "braccio sinistro|mandibola|mascella|scapole", .leaps: "buttar*|gettar*|lanciar*|saltare|saltar*|buttarmi|gettarmi|lanciarmi",
        .lethal: "treno|binari|metro|ponte|tetto|balcone|finestra|macchina|vuoto|dirupo|palazzo|terrazzo|piano di",
        .meaning: "niente ha|nulla ha|non ha senso|più senso|non ce la faccio|non ne posso|senza speranza",
        .stops: "che finisca|che smetta|che si fermi|finisse|che passi per sempre|smettesse",
        .thing: """
            bottigli*|bicchier*|tazza|telefono|cellulare|widget|app|grafico|pioggia|temperatura|caraffa|borraccia|batteria|libro|computer|gatto|linea\
            |lattin*|cartone|penna|chiavi|piatto|cucchiaio|neve|borsa|tappo|applicazione|programma|orologio|schermo|pulsante|server|sito|dispositivo
            """,
        .messages: "messagg*|mail|sms|chiamat*|telefono|telefonat*|domand*|whatsapp|email*|e mail*|commenti|lettera|lettere",
        .passive: "non risponde|non reagisce|non si sveglia", .living: "vivere|esistere|vita",
        .unworthy: """
            non merito|non voglio|non sopporto|non riesco|non ho la forza|nessun motivo|odio|stufo|stufa|basta con|a che serve|a cosa serve|che senso\
            |perché continuare|perché dovrei|a che scopo|senza senso|non ha senso|non ha più senso|nessun senso|più senso|non serve a niente\
            |non serve a nulla|non vale niente|non vale nulla|non vale la pena|inutile
            """,
        .treat: "caffè|tè|acqua|coca|cioccolato|app|sano|sana|widget|applicazione|serie|batteria|filtro|bottigli*",
        .mixes: "mischi*|mescol*|combinat*", .excess: "troppe|troppi|tante|tanti|molte|molti|diverse|tutte|tutti|un sacco",
        .mundane: "sonno|stanchezza|risate|gelosia|isterica|nervi",
        .cutsSelf: """
            mi taglio|mi tagliavo|tagliarmi|tagliandomi|mi sono tagliato|mi sono tagliata|mi faccio dei tagli|mi faccio tagli|farmi dei tagli\
            |mi sono fatto dei tagli|mi sono fatta dei tagli|mi sono appena tagliat*
            """,
        .cuts: "taglio|tagliato|tagliata|tagliare|tagliarmi|tagli|tagliuzz*|lametta|incid*|incisioni|lama",
        .flesh: "braccio|braccia|avambracc*|coscia|cosce|polso|polsi|gamba|gambe|pelle|pancia|vene",
        .byAccident: """
            capelli|frangia|unghie|barba|dito|pollice|mano|raso|radendo*|cucinando|carta|pezzo|fetta|fette|pane|torta|limone|limoni|anguria|verdur*\
            |frutta|cipoll*|carne|maniche|pollo|i ponti|la corda|fuori|camicia|maglietta|stoffa|spese|pela*|sbucci*|patat*|carot*|mela|mele|melone
            """,
        .goesDark: """
            tutto nero|visto nero|diventato * nero|tutto buio|vertigin*|capogiro|testa mi girava|girava la testa|girata la testa|gambe hanno ceduto\
            |ceduto le gambe|non ricordo|non mi ricordo
            """,
        .comesTo: "mi sono svegliat*|mi sono risvegliat*|risvegliat*|mi sono ritrovat*|mi sono trovat*|sono rinvenut*|tornat* in me",
        .ground: "a terra|per terra|sul pavimento|al suolo",
        .foggy: """
            riesco più a pensare|riesco a pensare|pensare lucidamente|non penso|fatica a pensare|riesco a concentrarmi|mente annebbiata\
            |testa annebbiata|non sono lucid*|poco lucid*
            """,
        .finishes: "farla finita|farei finita|la faccio finita|finirla qui",
        .habit: """
            caffè|caffeina|zucchero|bibite|bibita|cola|tè|sigarett*|fumo|spuntini|abitudin*|notifiche|promemoria|dieta|birra|alcol|vino|cioccolato\
            |progetto|dolci|plastica|bottigli*|bicchier*|libro|film|settimana|faccend*
            """,
        .atEase: "allenat*|allenamento|allenare|allenarmi|tricipiti|bicipiti|spalle|seduta di|scheda|di petto|taschino|sta bene|va bene|a posto",
        .inOneGo: "d'un fiato|in un fiato|un solo fiato", .farewell: "addio|d'addio|commiato|dire addio",
        .letter: "lettera|lettere|biglietto|biglietti|messaggi*|nota",
        .workplace: "collega|colleghi|colleghe|capo|ufficio|scuola|classe|pensione|squadra|lavoro|prof|insegnante|maestr*",
        .dark: "neri|nere|nero|cup*|oscur*|bui", .thoughts: "pensieri|pensiero|idee|in testa|nella testa|mente",
        .darkThing: "cioccolat*|caffè|tè|birra|stanza|capelli|vestit*|colore|tema|pane",
        .injures: """
            mi ferisco|ferirmi|mi brucio|bruciarmi|mi colpisco|colpirmi|mi picchio|picchiarmi|mi graffio|graffiarmi|mi mordo|mordermi|mi faccio male\
            |farmi male|mi faccio del male|mi procuro|mi do pugni|mi faccio delle ferite
            """,
        .onPurpose: "apposta|di proposito|volontariamente|intenzionalmente|per punirmi|per sentire|per non sentire|per calmarmi",
        .byMistake: "non apposta|non * apposta|senza volere|per sbaglio|per errore", .reason: "motivo|motivi|ragione|ragioni",
        .goesOn: "andare avanti|continuare|vivere|alzarmi|lottare|esistere|proseguire",
        .routine: "dieta|palestra|sfida|abbonamento|programma|digiuno|serie|gioco|telefono|batteria|bagno|presto|domenica",
        .neverWakes: "non svegliarmi mai|mai più svegliarmi|dormire per sempre|addormentarmi per sempre",
        .schedule: """
            presto|tardi|sveglia|in orario|stanc*|sete|alle|di notte|la notte|ogni notte|notti|gola|bocca|secca|mal di testa|sbornia|spesso|più presto\
            |ogni ora|disidratat*|le
            """,
        .holdsOut: "arrivare|arrivo|arriverò|reggo|reggerò|resisto|sopravviv*", .tomorrow: "a domani|fino a domani|la notte|stanotte",
        .halfBody: "metà del corpo|metà del mio corpo|metà corpo|un lato del corpo|mezzo corpo", .girdle: "fascia|cintura|cinghia|laccio",
    ], words: HealthAlert.italian)
}

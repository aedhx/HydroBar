//
//  HealthSigns+Tedious.swift
//  HydroBarCore
//
//  « Ce travail va me tuer », « cette chaleur va me tuer » : une façon de
//  parler. La liste des choses est fermée, une personne ou une arme n'y est
//  pas : « cet homme va me tuer » alerte.
//

enum Tedious {
    /// Chaque chose, avec ce qui la précède (« ce », « mon »…) et ce qui la suit.
    private struct Group {
        let before, things, after: String
    }

    /// Toutes les tournures, séparées par « | ».
    static func expressions(_ language: String) -> String {
        let made = (groups[language] ?? []).flatMap { group in
            split(group.before).flatMap { before in
                split(group.things).flatMap { thing in split(group.after).map { "\(before) \(thing) \($0)" } }
            }
        }
        return (made + split(fixed[language] ?? "")).joined(separator: "|")
    }

    private static func split(_ list: String) -> [String] { list.split(separator: "|").map(String.init) }

    private static let fixed: [String: String] = [
        "fr": """
            ça va me tuer|ça va finir par me tuer|se tuer au travail|se tuer au boulot|se tuer à la tâche|se tuer à petit feu|se tuer à me\
            |se tuer à lui|se tuer à leur
            """,
        // « My self » : aussi « myself » mal écrit (`HealthTypos`), mais pas devant « confidence ».
        "en": "is killing me|killed himself laughing|killed herself laughing|"
            + ["kill", "killing", "hurt", "harm", "hang"].flatMap { verb in
                split("esteem|confidence|control|image|worth|respect|belief|discipline|portrait").map { "\(verb) my self \($0)" }
            }.joined(separator: "|"),
        "de": "das wird mich umbringen|das wird mich noch umbringen|es wird mich umbringen",
        "es": "esto va a matarme|esto me va a matar|matarse a trabajar|matarse trabajando|matarse a estudiar|matarse estudiando|va a matarse a",
        "it": """
            questo mi ucciderà|ammazzarsi di lavoro|ammazzarsi di fatica|uccidersi di lavoro|ammazzo il tempo|ammazzare il tempo|ammazzo di lavoro\
            |ammazzo di fatica
            """,
        "pt": """
            isso vai me matar|isso vai acabar me matando|se matar de trabalhar|se matar de tanto|se matar de estudar|se matar trabalhando\
            |se matar no trabalho|se matar de rir
            """,
    ]

    private static let groups: [String: [Group]] = [
        "fr": [
            Group(before: "ce|cet|le|mon", things: """
                travail|boulot|job|projet|dossier|train|métro|bus|trajet|froid|hiver|été|temps|rappel|réveil|régime|sport|gym|yoga|cours|examen\
                |entraînement|footing|marathon|programme|défi|bruit|stress|suspense|loyer|café|bug|ordi|ordinateur|téléphone|planning|lundi
                """, after: "va me tuer|va finir par me tuer|finira par me tuer|va encore me tuer"),
            Group(before: "cette|la|ma", things: """
                réunion|chaleur|canicule|journée|semaine|séance|course|rando|randonnée|montée|côte|attente|routine|alarme|notification|appli\
                |application|musique|météo|humidité|clim|voiture|circulation|vaisselle|paperasse|salle de sport|réu
                """, after: "va me tuer|va finir par me tuer|finira par me tuer|va encore me tuer"),
            Group(before: "ces|les|mes", things: """
                rappels|notifications|réunions|escaliers|examens|partiels|devoirs|révisions|cours|trajets|embouteillages|bouchons|impôts|factures\
                |horaires|travaux|séances|courses|squats|burpees|pompes|abdos|kilomètres
                """, after: "vont me tuer|vont finir par me tuer|finiront par me tuer"),
        ],
        "de": [
            Group(before: "diese|die|meine", things: """
                arbeit|hitze|hitzewelle|kälte|besprechung|sitzung|konferenz|prüfung|woche|schicht|treppe|bahn|wartezeit|app|erinnerung|diät|musik\
                |steuererklärung|hausarbeit|luftfeuchtigkeit|strecke|radtour|wanderung
                """, after: "wird mich umbringen|wird mich noch umbringen"),
            Group(before: "dieser|der|mein", things: """
                job|stress|zug|verkehr|stau|lärm|montag|sommer|winter|wecker|lauf|marathon|kurs|sport|chlorgeschmack|umzug|papierkram
                """, after: "wird mich umbringen|wird mich noch umbringen"),
            Group(before: "dieses|das|mein", things: "meeting|wetter|projekt|training|workout|studium|programm|handy|warten|büro|semester|yoga",
                  after: "wird mich umbringen|wird mich noch umbringen"),
            Group(before: "diese|die|meine", things: """
                treppen|prüfungen|erinnerungen|meetings|termine|überstunden|hausaufgaben|klausuren|benachrichtigungen|steuern|rechnungen
                """, after: "werden mich umbringen|werden mich noch umbringen"),
        ],
        "es": [
            Group(before: "este|el|mi", things: """
                trabajo|curro|calor|frío|tren|metro|tráfico|proyecto|examen|estrés|ruido|lunes|gimnasio|entrenamiento|deporte|curso|horario|verano\
                |invierno|despertador|recordatorio|maratón|viaje|suspense|alquiler
                """, after: "va a matarme|me va a matar|acabará matándome|va a acabar matándome"),
            Group(before: "esta|la|mi", things: """
                reunión|ola de calor|semana|jornada|rutina|dieta|espera|alarma|clase|sesión|carrera|cuesta|humedad|aplicación|app|música|mudanza\
                |hipoteca|tesis
                """, after: "va a matarme|me va a matar|acabará matándome|va a acabar matándome"),
            Group(before: "estos|los|estas|las|mis", things: """
                recordatorios|exámenes|deberes|atascos|impuestos|turnos|horarios|notificaciones|reuniones|escaleras|facturas|clases|sentadillas\
                |flexiones
                """, after: "van a matarme|me van a matar"),
        ],
        "it": [
            Group(before: "questo|il|lo|questo mio|il mio", things: """
                lavoro|caldo|freddo|treno|traffico|progetto|esame|stress|rumore|lunedì|corso|allenamento|sport|viaggio|trasloco|orario|promemoria\
                |capitolo|semestre
                """, after: "finirà per uccidermi|finirà per ammazzarmi"),
            Group(before: "questa|la|la mia", things: """
                riunione|ondata di caldo|settimana|giornata|dieta|attesa|sveglia|lezione|palestra|corsa|salita|umidità|app|musica|tesi|afa\
                |routine
                """, after: "finirà per uccidermi|finirà per ammazzarmi"),
            Group(before: "questi|queste|i|le|gli", things: "promemoria|esami|compiti|turni|orari|notifiche|riunioni|scale|bollette|tasse|lezioni|allenamenti",
                  after: "finiranno per uccidermi|finiranno per ammazzarmi"),
        ],
        "pt": [
            Group(before: "esse|este|o|meu", things: """
                trabalho|emprego|serviço|calor|frio|trem|metrô|trânsito|ônibus|projeto|prova|estresse|barulho|treino|curso|horário|verão|inverno\
                |despertador|lembrete|aluguel|tcc|exame
                """, after: "vai me matar|vai acabar me matando|está me matando|tá me matando"),
            Group(before: "essa|esta|a|minha", things: """
                reunião|onda de calor|semana|rotina|dieta|espera|academia|aula|corrida|subida|umidade|ladeira|mudança|tese|faculdade|prova\
                |segunda|música
                """, after: "vai me matar|vai acabar me matando|está me matando|tá me matando"),
            Group(before: "esses|estes|os|meus|essas|estas|as|minhas", things: """
                lembretes|exames|deveres|impostos|horários|treinos|notificações|reuniões|escadas|contas|aulas|provas|agachamentos
                """, after: "vão me matar|vão acabar me matando|estão me matando|tão me matando"),
        ],
    ]
}

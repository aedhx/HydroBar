//
//  HealthSigns+OtherWords.swift
//  HydroBarCore
//
//  Suite de `HealthSigns+Words` : allemand, néerlandais.
//

// MARK: Allemand

extension HealthVocabulary {
    static let german = HealthVocabulary("de", ideas: [
        .alone: """
            bewusstlos*|ohnmacht*|ohnmächtig*|umgekippt|kippt um|kippe um|umkippen|kollabier*|zusammengebrochen|zusammengesackt|zusammengeklappt\
            |weggetreten|nicht ansprechbar|krampfanfall*|krampfanfälle|krampft|krampfen am ganzen|gekrampft|epileptisch* anfall|überdosis|überdosiert\
            |vergift*|allergisch* schock|anaphyla*|ertrunken|ertrinkt|ertrinken|herzinfarkt|herzstillstand|schlaganfall|atemnot|atemstillstand\
            |atemprobleme*|atembeschwerd*|kurzatmig*|erstick*|gelähmt|lähmung*|notarzt|krankenwagen|rettungswagen|koma|brustenge|brustschmerz*\
            |herzschmerz*|schwarz vor augen|schwarz vor den augen|schaum vor dem mund|behalte nichts|nichts bei mir|nichts drin|kommt alles wieder\
            |kommt alles hoch|nicht mehr stehen|weggekippt|weggesackt|aus den latschen|blackout|bewusstsein verlor*|ohnmacht|krampfte\
            |krämpfe am ganzen|kein puls|keinen puls|das bewusstsein|schaum vorm mund|zusammengesunken|kreidebleich und|pfeifende atmung\
            |pfeifender atem|atem pfeift|atmung pfeift
            """,
        .despair: """
            umbringen|umzubringen|selbstmord*|suizid*|selbstverletz*|selbst verletz*|mich verletzen|mich töten|mich aufhängen|mich erhängen|pulsadern\
            |ohne mich besser|ohne mich wären|besser ohne mich|besser dran ohne|lebensmüde|last für alle|zur last|wehtun mir selbst|mir das leben\
            |mich erschießen|mich umbringe|bringe mich um|bringt sich um|mich vermissen|vermisst mich|wenn ich weg wäre|wenn ich nicht mehr da\
            |wenn ich nicht mehr wäre|des lebens müde|des lebens überdrüssig|leben satt|mir etwas antun|mir was antun|sich umbringen|sich umgebracht\
            |sich das leben|sich erhängen|will sich aufhängen|sich töten|sich erschießen|sich etwas antun|sich was antun|sich etwas anzutun\
            |sich was anzutun|sich etwas angetan|verletzt sich selbst|will sich verletzen|die pulsadern|vor den zug werfen|vor den zug springen\
            |bringt sich * um|bringe mich * um
            """,
        .chest: "brust|brustkorb|brustbein|brustbereich",
        .hurts: """
            schmerz*|weh|druck|drückt|drücken|eng*|sticht|stechen*|brennt|brennen|zuschnür*|schnürt|gewicht|last|schwer|zieht|ziehen|krampf*|beklemm*\
            |sitzt|stein|presst|zerquetsch*|zusammen|enge*|gefühl|schraubstock|komisch*|seltsam*|unwohl|merkwürdig*|taub|unangenehm*
            """,
        .breath: "luft|atem|atmen|atmet|atme|atmung|geatmet",
        .struggle: """
            keine|kaum|nicht|schwer|schwerer|schlecht*|problem*|knapp|bekomme|bekommt|kriege|krieg|kriegt|komisch|seltsam|schwierigkeiten|mühe|flach\
            |schnell|röchel*|ringt nach|ringe nach|schnappt nach|weg|bleibt|pfeif*|setzt aus|aufgehört|merkwürdig|nach luft|kaum noch|hechel*|japst\
            |keucht|keuche|würgt|weggeblieben|stockt|rasselt|eng|abgeschnürt
            """,
        .winded: "außer atem|aus der puste", .effort: "laufen|joggen|gerannt|sport|training|treppe|treppen|lauf|rennen|spiel|gelaufen",
        .heart: "herz|puls",
        .fails: """
            stehen geblieben|bleibt stehen|setzt aus|aussetzer|rast wie|rast so|schmerz*|sticht|tut weh|stolpert|schlägt viel zu|schlägt zu schnell\
            |schlägt so schnell|unregelmäßig|hört auf|spinnt|schlägt nicht|bleibt immer wieder stehen|bleibt|stehen|hört immer wieder auf\
            |setzt immer wieder aus
            """,
        .senses: "bewusstsein|besinnung", .lost: "verloren|verliert|verliere|verlieren|ohne|nicht bei|wieder|kurz",
        .someone: """
            er|sie|jemand|mann|frau|sohn|tochter|baby|kind|vater|mutter|papa|mama|bruder|schwester|freund|freundin|oma|opa|nachbar|nachbarin|kollege\
            |kollegin|partner|partnerin|onkel|tante|kleiner|kleine|großvater|großmutter|chef|mitbewohner|mitbewohnerin|cousin|cousine|neffe|nichte\
            |dame|herr|schwiegermutter|schwiegervater|kunde|schüler
            """,
        .not: "nicht|kaum|nie|kein|keine|keinen|nichts|ohne|unmöglich",
        .reacts: """
            reagier*|antwortet|antworten|aufwach*|wach|wacht|aufzuwecken|aufwecken|wecken|bewegt sich|rührt sich|ansprech*|zu sich|macht die augen\
            |öffnet die augen|regt sich|antwort|gibt keine
            """,
        .fallen: "am boden|auf dem boden|gestürzt|gefallen|hingefallen|liegt|umgefallen|runtergefallen",
        .moves: """
            beweg*|rührt|rühren|aufstehen|steht auf|reagiert|antwortet|spür*|heben|spürt|fühle|fühlen|fühlt|kontrollieren|regt|bewegen|lässt sich
            """,
        .speech: "sprechen|spricht|sprache|rede|redet|reden|worte|wörter|sätze|aussprache|artikul*",
        .garbled: """
            komisch*|undeutlich*|verwaschen*|lallt|lallen|wirr*|seltsam|schwer|nicht mehr|kann nicht|kaum|keine|finde keine|unverständlich*\
            |durcheinander|probleme|schwierigkeiten|unsinn|verlier*|merkwürdig|schwierig|unzusammenhängend
            """,
        .face: "gesicht|mund|mundwinkel|wange|lächeln|augenlid|gesichtshälfte",
        .crooked: "hängt|hängen|hängend*|schief|taub|verzogen|gelähmt|einer seite|eine seite|einseitig|hälfte|herunter|schlaff",
        .limb: "arm|arme|bein|beine|hand|hände|finger|fuß|füße|kiefer|linke seite|rechte seite|körperhälfte|linker arm|linken arm|körper",
        .numb: """
            taub|taubheit*|kribbel*|eingeschlafen|schläft ein|gelähmt|kraftlos|gefühllos|kein gefühl|schwer wie|gehorcht nicht|gehorch*\
            |macht nicht mehr mit|bewegen nicht|keine kraft|kraft verloren|ohne gefühl|wie gelähmt|kein gefühl mehr|nichts mehr spüre|nicht spüren
            """,
        .skin: "lippen|gesicht|finger|fingernägel|haut|mund|lippe|zehen", .blue: "blau|bläulich|lila|violett|grau|aschfahl",
        .sight: "sehe|sehen|sieht|sicht|sehkraft|augen",
        .blurred: "doppelt|verschwommen|nichts mehr|nicht mehr|unscharf|schwarz|verloren|weg|flecken|plötzlich schlecht",
        .throat: "hals|zunge|rachen|gesicht|kehle|lippen|schlund",
        .swells: """
            schwill*|schwell*|angeschwollen|geschwollen|dick|zugeschwollen|zuschwillt|geht zu|schnürt|zu eng|macht zu|schlucken|zuschnür*|schnürt sich\
            |zugeschnürt|kloß
            """,
        .confused: """
            verwirrt*|desorientiert*|delir*|wirres zeug|redet wirr|wirr im kopf|völlig durcheinander|ganz durcheinander|total durcheinander\
            |geistig weg|halluzin*|fantasiert|orientierungslos|nicht mehr bei sich|benommen|unsinn|dummes zeug|wirre sachen|nicht bei sinnen\
            |komisches zeug|seltsames zeug|wirr|durch den wind völlig|kennt mich nicht|kennt uns nicht|nicht mehr klar denken|nicht klar denken\
            |orientierung verloren|weiß nicht mehr wer|benebelt|gedanken durcheinander|verwirrung
            """,
        .screen: "diagramm|grafik|app|einstellung*|menü|zahlen|bildschirm|knopf|anzeige|statistik|kurve|ziel|einheiten|unterschied",
        .place: """
            wo ich bin|wo er ist|wo sie ist|wo wir sind|welcher tag|welchen tag|wer ich bin|wer er ist|wer sie ist|wer wir sind|wie ich heiße\
            |wie er heißt|wie sie heißt|was los ist|eigenen namen|ihren namen|seinen namen|meinen namen|welches jahr|eigene|nicht wer|was passiert ist\
            |wie ich hierher
            """,
        .unsure: """
            weiß nicht|weiß gar nicht|weiß nicht mehr|weiß grad nicht|weiß gerade nicht|keine ahnung|vergessen|erinner* nicht|erkennt nicht|weiß\
            |erkenne nicht|unsicher
            """,
        .shakes: "zitter*|zuckt|zucken|zuckung*|schüttelt|spasm*|steif|bebt",
        .everywhere: "ganzen körper|überall|am ganzen|unkontrolliert*|nicht aufhören|hört nicht auf|heftig|stark und|weiß nicht|am boden|verdreht",
        .seizure: "anfall|epilep*", .has: "habe|hab|hat|hatte|glaube|vielleicht|bekommt|bekomme|gerade|bekommen|womöglich",
        .vomits: """
            übergeb*|übergibt|erbrech*|erbroch*|erbricht|kotz*|gekotzt|spucke alles|spuckt alles|brechen muss|muss brechen|brechen|gebrochen\
            |wieder hoch|kommt hoch|wieder raus|kommt alles hoch|nichts drin|nichts bei mir
            """,
        .repeats: """
            ständig|dauernd|immer|mehrmals|mehrfach|nicht auf|aufhören|liter|wasser|getrunken|blut|ganze nacht|ganzen tag|stunden|seit|dreimal|viermal\
            |fünfmal|zweimal|sechsmal|mal|nach|viel|stoppen|alles|pausenlos|ununterbrochen|laufend|andauernd|jedes|permanent|stündlich|wieder|achtmal\
            |siebenmal|zehnmal|neunmal|ständig wieder|zigmal|alle paar minuten|alle zehn minuten|mal in|mal heute|3|4|5|6|7|8|10|alles was|ohne pause\
            |am laufenden band
            """,
        .induced: "absichtlich|finger in|bringe mich zum",
        .urinates: """
            gepinkelt|pinkeln|urinieren|uriniert|wasserlassen|wasser lassen|wasser gelassen|pipi|pieseln|gepieselt|urin|klo|toilette|gepisst|pissen
            """,
        .none: "nicht|kein|keinen|keine|kaum|nichts|nie|ohne|unmöglich|tropfen|nichts mehr",
        .since: "seit|stunden|tag|tagen|gestern|heute|kein urin|keinen urin|kein pipi|mehr|kann|vorgestern|morgen|geht|ganzen tag|24 stunden",
        .blood: "blut|blute|blutung|blutet",
        .gushes: """
            spuck*|gespuckt|husten|huste|hustet|gehustet|viel|erbroch*|erbrech*|kotz*|überall|stark|hört nicht auf|nicht zu stoppen|stoppen\
            |nicht stillen|strömt|verliere|verliert|übergeb*|ununterbrochen|massiv*
            """,
        .drankLots: """
            drei liter|vier liter|fünf liter|sechs liter|sieben liter|acht liter|neun liter|zehn liter|3 liter|4 liter|5 liter|6 liter|7 liter|8 liter\
            |9 liter|10 liter|3l|4l|5l|6l|8l|10l|3 l|4 l|5 l|6 l|8 l|drei litern|vier litern|fünf litern|sechs litern|sieben litern|acht litern\
            |neun litern|zehn litern|elf litern|zwölf litern|3 litern|4 litern|5 litern|6 litern|7 litern|8 litern|9 litern|10 litern|11 litern\
            |12 litern|13 litern|14 litern|15 litern|elf liter|zwölf liter|fünfzehn liter|12 liter
            """,
        .unwell: """
            kopfschmerz*|kopfweh|komisch|mir ist übel|mir ist schlecht|mir ist total schlecht|mir ist so übel|mir ist so schlecht|mir geht es schlecht\
            |geht mir schlecht|übelkeit|verwirrt|schwindlig|schwindelig|benommen|krämpfe|aufgedunsen|geschwollen|elend|seltsam|zittrig|schläfrig\
            |kopf dröhnt|kopf platzt|übergeb*|erbrech*|kopf
            """,
        .heatstroke: "hitzschlag|sonnenstich|hitzekollaps",
        .pills: """
            tablette*|pille*|medikament*|schlaftablette*|kapsel*|schmerzmittel|schmerztablette*|antidepressiva|beruhigungsmittel|paracetamol|ibuprofen\
            |xanax|aspirin|schlafmittel|arznei*|schlafmittel*|beruhigungsmittel*|schmerzmittel*|antidepressiv*
            """,
        .heap: """
            packung|schachtel|flasche|glas|becher|dose|handvoll|hand voll|packungen|haufen|menge|blister|flaschen|röhrchen|zu viele|zu viel|unmengen\
            |blister*|streifen
            """,
        .many: """
            alle|alle meine|ganze packung|ganze schachtel|ganze|ganzen|zu viele|zu viel|zehn|fünfzehn|zwanzig|dreißig|vierzig|fünfzig|10|12|15|20|25\
            |30|40|50|handvoll|auf einmal|sämtliche|doppelte dosis|dutzend*|dutzend|zwei packungen|halbe packung|rest|acht|neun|elf|8|9|14|16|18|24\
            |doppelt|dreifach|jede menge
            """,
        .swallows: """
            genommen|geschluckt|eingenommen|schluckt*|nehmen|verschluckt|runtergeschluckt|gegessen|getrunken|eingeworfen|schlucken|nahm|intus|trank\
            |leer gemacht
            """,
        .gobbles: "geschluckt|verschluckt|schluckt|runtergeschluckt|gegessen|verschlungen|getrunken|schlucken",
        .child: """
            baby|säugling*|kind|kinder|sohn|tochter|kleinkind|neugeboren*|enkel|enkelin|neffe|nichte|kleiner|kleine|junge|mädchen|sohnemann|hund
            """,
        .limp: "schlapp|schlaff|leblos|teilnahmslos|apathisch|trinkt nicht|steif|blau|nicht wach|lethargisch|reglos|regungslos|ganz schlaff",
        .poison: """
            bleichmittel|putzmittel|reiniger|reinigungsmittel|frostschutz*|waschmittel|spülmittel|chlor|rattengift|benzin|gift|entkalker\
            |abflussreiniger|terpentin|spiritus|weichspüler|desinfektionsmittel|verdünner|lauge|*reiniger|wasserstoffperoxid|parfum|kleber|chemikalie*\
            |pflanzenschutz*|insektengift|salzsäure|nagellackentferner
            """,
        .life: "leben|dasein|da sein|existieren|weiterleben|weiterzuleben|am leben",
        .ends: """
            nehmen|genommen|beenden|beende|ende|nicht mehr|kein|keinen|satt|müde|sinn|sinnlos|nicht wert|wegwerfen|keine lust|hasse|mag nicht|aufgeben\
            |ein ende|loswerden|schluss
            """,
        .death: "sterben|tot|tot wäre|tod|zu sterben|den tod|dem tod|ans sterben|tot umfallen",
        .wish: """
            will|möchte|wäre|wünsch*|am liebsten|denke|denken|wollte|gedanken|gerne|lieber|daran|sehne|besser|oft|ständig an|verdient|drang\
            |träume davon
            """,
        .being: "hier sein|weitermachen|da sein|leben",
        .vanish: """
            verschwinden|nicht mehr da sein|alles beenden|für immer weg|mir was antun|mir etwas antun|was antun|etwas antun|etwas anzutun|was anzutun\
            |mir weh tun|mir wehtun|mir weh zu tun|für immer schlafen|einfach weg sein|ritzen|vor den zug|aus dem fenster springen|vom dach springen\
            |schluss zu machen|schluss mache|schluss mit allem|von der erde verschwinden|weg sein
            """,
        .dying: "ich sterbe|er stirbt|sie stirbt|muss sterben|gleich sterben|liegt im sterben|am sterben",
        .hyperbole: "durst|hunger|hitze|lachen|langeweile|kaffee|kälte|vor scham|pflanze*|handy|heiß",
        .withoutMe: """
            ohne mich|wenn ich nicht mehr da|wenn ich weg wäre|wenn ich tot wäre|wenn es mich nicht|wenn ich nicht mehr|nicht da wäre|nie geboren\
            |wenn ich nicht existier*|wenn ich sterbe|wenn ich tot bin
            """,
        .better: "besser|glücklicher|leichter|erleichtert|froh|wünschte|wäre|glücklich|ruhe|besser dran|entlastet", .eyes: "augen|blick",
        .rolled: "verdreh*|nach hinten|nach oben|glasig|starr*|weggedreht",
        .topples: "kippte|kippt|kippe|kippen|brach|bricht|breche|sackte|sackt|klappte|klappt|klappe|sank|sinkt|fällt|fiel",
        .down: "einfach um|plötzlich|zusammen|bewusstlos|ohne grund|aus dem nichts|wie ein sack|ihm um|ihr um|mir um|er um|sie um",
        .harmlessChest: """
            hähnchenbrust|hühnerbrust|putenbrust|hähnchen|huhn|pute|brust geben|die brust gebe|brusttraining|brustschwimmen|stille|stillen
            """,
        .drinks: "getrunken|trank|trinke|trinken",
        .plenty: "zu viel|viel zu viel|wahnsinnig viel|extrem viel|unmengen|literweise|so viel|irre viel|übermäßig|enorm viel|sehr sehr viel",
        .water: "wasser", .feels: "fühle|fühl|fühlt|geht|zustand",
        .awful: "sterbenselend|wahnsinnig schlecht|wegtrete|total elend|richtig richtig schlecht|gleich umfalle|stimmt etwas gar nicht",
        .leftArm: "linker arm|linken arm|kiefer|schulterblätter*", .leaps: "werfen|springen|spring|stürzen|schmeißen|legen",
        .lethal: "zug|gleise|brücke|dach|balkon|fenster|auto|bahn|klippe|hochhaus|stockwerk|brücken|u bahn|s bahn",
        .meaning: """
            keinen sinn|kein sinn|sinnlos|hoffnungslos|kann nicht mehr|halte es nicht|halte das nicht|egal|keinen sinn mehr|mehr einen sinn|nichts hat
            """,
        .stops: "aufhört|aufhören|vorbei ist|vorbei wäre|endet|endlich ruhe|es aufhört",
        .thing: """
            flasche*|glas|gläser|tasse|handy|widget|app|kurve|regen|temperatur|kanne|becher|akku|buch|laptop|katze|strom|dose|dosen|becher*|stift\
            |schlüssel|teller|löffel|schnee|karton|kurs|anwendung|programm|uhr|bildschirm|knopf|server|gerät|seite
            """,
        .messages: "nachricht*|mail*|sms|anruf*|telefon|frage*|whatsapp|e mail*|kommentar*|brief*",
        .passive: "reagiert nicht|antwortet nicht mehr|reagiert auf nichts", .living: "leben|weiterleben|am leben|existieren|weiterzuleben",
        .unworthy: """
            verdiene * nicht|verdiene|nicht wert|will nicht|will nicht mehr|mag nicht mehr|möchte nicht|kann nicht|keine kraft|keine lust|keinen grund\
            |unerträglich|hasse|genug vom|satt|wozu|wofür noch|keinen sinn|kein sinn|sinnlos|was bringt|warum noch|warum sollte ich|wertlos\
            |nichts wert|für nichts gut|zwecklos|nutzlos
            """,
        .treat: "kaffee|tee|wasser|cola|schokolade|app|akku|widget|serie|batterie|flasche*",
        .mixes: "gemischt|vermischt|kombiniert|durcheinander genommen|durcheinander",
        .excess: "zu viele|zu viel|viele|mehrere|alle|verschiedene|jede menge", .mundane: "müde|müdigkeit|schlaf|lachanfall|wutanfall|eifersucht",
        .cutsSelf: """
            ritze|ritzt sich|ritzen|geritzt|schneide mich|mich schneide|mich geschnitten|mich schneiden|schneidet sich|mir geschnitten\
            |mich aufgeschnitten|mich * geschnitten|mich eben geschnitten|mich gerade absichtlich geschnitten|mich absichtlich geschnitten
            """,
        .cuts: "schneide*|geschnitten|aufgeschnitten|schnitte|einschnitt*|aufschneid*|geritzt|ritze|ritzen|rasierklinge*|klinge*|aufgeritzt",
        .flesh: "arm|arme|armen|unterarm*|oberschenkel*|handgelenk*|bein|beine|beinen|haut|bauch|pulsadern|selbst|schenkel*",
        .byAccident: """
            haare|haar|pony|nägel|bart|finger|daumen|hand|rasieren|kochen|papier|stück|scheibe*|brot|kuchen|zitrone*|gemüse|obst|zwiebel*|fleisch\
            |ärmel|die sache ist|hähnchen|gurke*|hemd|stoff|*schälen|schälen|geschält|kartoffel*|karotte*|apfel|orange|melone
            """,
        .goesDark: """
            wurde schwarz|wurde * schwarz|wurde * * schwarz|alles schwarz|schwarz geworden|filmriss|schwindel*|schwindlig|beine * nach|beine * weg\
            |beine sackten|erinnere mich nicht|weiß nicht mehr
            """,
        .comesTo: "aufgewacht|wachte|lag ich|zu mir|zu mir gekommen|fand mich|wieder wach|liege ich plötzlich",
        .ground: "auf dem boden|am boden|auf den boden|zu boden|badezimmerboden|auf den fliesen",
        .foggy: "nicht mehr denken|nicht denken|klar denken|nicht mehr klar|nicht konzentrieren|keinen klaren|benebelt|neben mir|nebel im kopf",
        .finishes: "schluss machen|ein ende machen|ein ende setzen|schluss mache",
        .habit: """
            kaffee|koffein|zucker|cola|limo|tee|zigarette*|rauchen|naschen|gewohnheit*|benachrichtigungen|erinnerungen|diät|bier|alkohol|wein\
            |schokolade|süßigkeiten|projekt|für heute|feierabend|freund|freundin|ihm|ihr|plastik|softdrinks|flasche*|glas|buch|woche|film|aufräumen
            """,
        .atEase: """
            trainiert*|training|trainieren|trizeps|bizeps|schultern|workout|einheit|tasche|ist in ordnung|völlig in ordnung|geht es gut|liegestütze
            """,
        .inOneGo: "in einem atemzug trink*|in einem atemzug aus*|in einem atemzug leer*|in einem atemzug getrunken",
        .farewell: "abschied|abschieds*|lebewohl|verabschied*", .letter: "brief*|abschiedsbrief*|abschiedsnotiz|zettel|notiz|abschiedsnachricht*",
        .workplace: "kolleg*|chef*|büro|schule|klasse|rente|ruhestand|team|firma|arbeit|lehrer*", .dark: "dunkl*|dunkel*|schwarz*|düster*|finster*",
        .thoughts: "gedanken|gedanke|im kopf|denke", .darkThing: "schokolade|kaffee|tee|bier|brot|zimmer|haare|raum|farbe|draußen|modus",
        .injures: """
            mir weh|mir * weh|mir wehtu*|mir * wehtu*|mir selbst weh*|verbrenne mich|mich verbrenn*|mich * verbrenn*|schlage mich|mich schlag*\
            |mich * schlag*|kratz* mich|mich * kratz*|beiß* mich|mich beiß*|verletze mich|mich * verletz*|mir wunden|brandwunden|schmerzen zufüg*\
            |mir schmerzen
            """,
        .onPurpose: "absichtlich|mit absicht|extra|um mich zu bestrafen|um etwas zu spüren|um zu spüren|vorsätzlich",
        .byMistake: "nicht absichtlich|nicht mit absicht|aus versehen|versehentlich|ohne absicht", .reason: "grund|gründe",
        .goesOn: "weiter|weiterzumachen|weitermachen|weiterzuleben|weiterleben|aufzustehen|aufstehen|zu leben|leben|weiterzukämpfen",
        .routine: "diät|sport|studio|herausforderung|abo|programm|fasten|serie|spiel|handy|akku|toilette|klo|früh|sonntag|wochenende",
        .neverWakes: "nie wieder aufwach*|nie mehr aufwach*|nie wieder wach*|für immer schlafen|für immer einschlafen",
        .schedule: """
            früh|spät|wecker|pünktlich|müde|vor|nachts|jede nacht|in der nacht|uhr|früher|später|trocken*|hals|mund|kopfschmerzen|kater|ständig|oft\
            |durst|mitten in|durstig
            """,
        .holdsOut: "halte|halt|durchhalte|durchhalten|schaffe|überlebe|überstehe|erlebe",
        .tomorrow: "bis morgen|die nacht|den morgen|diese nacht|heute nacht",
        .halfBody: "körperhälfte|halbe* körper|eine seite meines körpers|hälfte meines körpers", .girdle: "gürtel|band|ring",
    ], words: HealthAlert.german)
}

// MARK: Néerlandais

extension HealthVocabulary {
    static let dutch = HealthVocabulary("nl", ideas: [
        .alone: """
            flauwgevallen|flauw gevallen|flauwvallen|val flauw|valt flauw|viel flauw|flauwte|bewusteloos|buiten bewustzijn|van mijn stokje\
            |van zijn stokje|van haar stokje|van m'n stokje|buiten westen|knock out gegaan|ingestort|in elkaar gezakt|in elkaar gestort|ineengezakt\
            |in elkaar geklapt|zakte in elkaar|zakt in elkaar|stortte in|stuip*|stuiptrek*|convulsie*|epileptische aanval|epilepsie aanval\
            |epilepsieaanval|toeval|overdosis|vergiftig*|allergische shock|anafyla*|verdronken|verdrinkt|verdrink|hartaanval|hartinfarct|hartstilstand\
            |beroerte|herseninfarct|hersenbloeding|tia|ademnood|ademhalingsproblem*|benauwd*|kortademig*|stik|stikken|stikt|stikkend|hap naar adem\
            |hapt naar adem|naar adem|borstpijn|verlamd|verlamming|ambulance|bel 112|coma|zwart voor de ogen|zwart voor mijn ogen|schuim op de mond\
            |hou niets binnen|niets binnen*|niet aanspreekbaar|geen hartslag|geen polsslag|wordt niet wakker|niet wakker te krijgen|komt alles er\
            |alles er weer uit|kan niet meer staan|niet op mijn benen staan|niet wakker krijgen|krijgen haar niet wakker|krijgen hem niet wakker\
            |ging net out|ging out|out gegaan|out gaan|ging onderuit en|weggevallen|weggedraaid|weggeraakt|black out|blackout|bijgekomen\
            |kwam niet meer bij|van de wereld|geen pols|lijkbleek en|schokt over|stuipen|ging van zijn stokje|ging van haar stokje|tegen de vlakte\
            |knock out|piepende ademhaling|adem piept|piep als ik adem|ademhaling piept
            """,
        .despair: """
            zelfmoord*|zelfdoding|suicid*|mezelf doden|mezelf ophangen|mezelf van kant|mezelf iets aan*|mezelf wat aan*|mezelf pijn|mezelf verwond*\
            |zelfbeschadig*|automutil*|polsen doorsnijden|polsen doorgesneden|beter af zonder mij|zonder mij beter|levensmoe|zie het niet meer zitten\
            |zie het leven niet meer zitten|een last voor|tot last|me van kant|me voor de kop|voor mijn kop schieten|me missen|mij missen|mist me toch\
            |als ik er niet meer was|als ik er niet meer ben|als ik er niet was|als ik weg was|leven moe|leven beu|leven zat|van het leven af\
            |mezelf wat aandoen|zichzelf doden|zichzelf te doden|zichzelf ombrengen|zichzelf vermoorden|mezelf vermoorden|zichzelf van kant\
            |zich van kant|zichzelf iets aan*|zichzelf wat aan*|zichzelf * iets aan*|zichzelf ophangen|zich ophangen|zich op te hangen|zich verhangen\
            |zich verhing|zichzelf pijn|zichzelf verwond*|zichzelf beschadig*|zich van het leven|aan zijn leven|aan haar leven|zichzelf * doden\
            |zichzelf * ombrengen|zichzelf * vermoorden
            """,
        .chest: "borst|borstkas|borstbeen",
        .hurts: """
            pijn*|druk|drukt|drukkend*|steek|steken|stekende|steekt|strak|beklem*|brandt|branden*|brandend*|zeer|gewicht|zwaar|knel*|knijp*\
            |samengeknepen|snoer*|zit|olifant|steen|krap|benauwd|trekt|last|scherpe|uitstral*|klem|klemt|bankschroef|raar|vreemd|gek|ongemakkelijk\
            |naar gevoel
            """,
        .breath: "adem|ademen|ademhalen|ademhaling|ademt|lucht|geademd",
        .struggle: """
            geen|niet|moeite|moeilijk*|nauwelijks|amper|slecht|zwaar|raar|vreemd|gek|snel|oppervlakkig|stopt|gestopt|kwijt|te kort|tekort|piep*|happen\
            |hap|problemen|lastig|stokt|weinig|raspend|rochel*|hijg*|hijgt|snakt|snak|beknel*|naar lucht|te weinig|bijna geen|korte
            """,
        .winded: "buiten adem", .effort: "hardlopen|gerend|rennen|sporten|training|trap|wedstrijd|sport|gesport|fietsen|lopen",
        .heart: "hart|hartslag|pols",
        .fails: """
            stopt|gestopt|staat stil|slaat over|slaat op hol|op hol|bonkt als|veel te snel|zo snel|te snel|onregelmatig|pijn|doet raar|slaat niet\
            |klopt niet meer|gaat tekeer|steekt|stil|staat|stokt|hapert
            """,
        .senses: "bewustzijn|kennis", .lost: "verlor*|verlies*|zonder|buiten|kwijt|bijkomen|kwam|even",
        .someone: """
            hij|zij|ze|iemand|man|vrouw|zoon|zoontje|dochter|dochtertje|baby|kind|vader|moeder|papa|mama|broer|zus|vriend|vriendin|opa|oma|buurman\
            |buurvrouw|collega|partner|oom|tante|baas|haar|hem|we|niemand|neef|nicht|meneer|mevrouw|schoonmoeder|schoonvader|klant|leerling|huisgenoot\
            |oude man
            """,
        .not: "niet|geen|nauwelijks|amper|nooit|niets|niks|zonder|onmogelijk",
        .reacts: """
            reageer*|reageren|antwoord*|wakker|beweegt|bijkomt|bij te krijgen|doet zijn ogen|doet haar ogen|opent zijn ogen|opent haar ogen|antwoord\
            |geeft geen
            """,
        .fallen: "op de grond|op de vloer|gevallen|viel|ligt|omgevallen|neergevallen|onderuit|gang",
        .moves: "beweeg*|bewegen|beweegt|bewoog|opstaan|staat op|reageert|antwoordt|voel|voelt|optillen|tillen|buigen|praat|verroer*",
        .speech: "praat|praten|spreek|spreekt|spreken|spraak|woorden|zinnen|tong|uitspraak",
        .garbled: """
            raar|vreemd|gek|onduidelijk|onsamenhangend|wartaal|brabbel*|lallen|lalt|lallend|niet meer|kan niet|moeite|moeilijk|slecht|niet uit|warrig\
            |onverstaanbaar|onzin|dubbel*|slepend|verward|niet goed|kwijt|vind geen
            """,
        .face: "gezicht|mond|mondhoek|wang|glimlach|ooglid|halve gezicht|gezichtshelft",
        .crooked: "scheef|scheve|hangt|hangend*|verlamd|gevoelloos|één kant|een kant|helft|verdoofd|slap|verzakt|zakt",
        .limb: """
            arm|armen|been|benen|hand|handen|vingers|voet|voeten|kaak|linkerarm|rechterarm|linkerbeen|rechterbeen|linkerhand|rechterhand|linkerkant\
            |rechterkant|lichaam
            """,
        .numb: """
            verdoofd|gevoelloos*|tintel*|slaapt|slapend*|doof|verlamd|geen gevoel|krachteloos|slap|doet het niet|doen het niet|geen kracht|gehoorzaam*\
            |luistert niet|reageert niet|kracht verloren|zonder kracht|niet meer voelen|voelt dood|als verlamd|niks in
            """,
        .skin: "lippen|gezicht|vingers|nagels|huid|mond|lip|tenen", .blue: "blauw*|paars*|grijs|grauw|lijkbleek", .sight: "zie|zien|ziet|zicht|ogen",
        .blurred: "dubbel|wazig|niets meer|niks meer|niet meer zien|zwart|kwijt|vlekken|weg|plotseling slecht|troebel",
        .throat: "keel|tong|gezicht|lippen|hals|oogleden",
        .swells: "zwel*|zwelt|gezwollen|opgezwollen|opgezet|dik|dicht|dikke|dichtgeknepen|slikken|knijpt|dichtgaat|brok",
        .confused: """
            verward*|in de war|gedesoriënteerd|delir*|wartaal|ijlt|ijlen|hallucin*|herkent mij niet|herkent me niet|herkent niemand|de kluts kwijt\
            |raaskal*|praat onzin|suf en|rare dingen|nergens op|onzin|warrige dingen|weet niet wat ze zegt|weet niet wat hij zegt|niet zichzelf\
            |warrig*|verwarring|niet helder|kan niet helder denken|weet niet meer wie|weet niet meer waar|kent me niet|herkent ons niet|versuft\
            |suf en verward|niet meer bij zinnen
            """,
        .screen: "grafiek|app|instelling*|menu|cijfers|scherm|knop|statistiek*|curve|doel|eenheden|verschil",
        .place: """
            waar ik ben|waar hij is|waar ze is|waar we zijn|welke dag|wie ik ben|wie hij is|wie zij is|hoe ik heet|hoe hij heet|mijn eigen naam\
            |zijn eigen naam|wat er gebeurt|eigen naam|haar naam|zijn naam|mijn naam|welk jaar|wat er gebeurd|hoe ik hier
            """,
        .unsure: "weet niet|weet|geen idee|vergeten|herinner|herken*|snap niet",
        .shakes: "tril|trilt|trillen|trillend|beeft|beef|beven|schokt|schokken|schudt|spasme*|verstijf*|verkramp*",
        .everywhere: """
            hele lijf|hele lichaam|over mijn hele|overal|oncontroleerbaar|ongecontroleerd|niet stoppen|stopt niet|hevig|weet niet|op de grond\
            |weggedraaide ogen|blijf
            """,
        .seizure: "aanval|epilep*", .has: "heb|heeft|had|denk|misschien|krijgt|krijg|kreeg|gekregen|volgens mij",
        .vomits: """
            overgeven|overgegeven|geef over|geeft over|braken|gebraakt|braak|braakt|kots|kotst|kotsen|gekotst|spugen|gespuugd|spuug alles|weer uit\
            |er weer uit|weer eruit|weer omhoog|komt omhoog|gaf over|geef al|over te geven
            """,
        .repeats: """
            blijf*|steeds|constant|keer|liter|water|gedronken|bloed|hele nacht|hele dag|hele tijd|uren|stoppen|stopt|sinds|alles|continu|voortdurend\
            |aan één stuk|telkens|weer|drie|vier|vijf|zes|elk|ophouden|non stop|acht|zeven|negen|tien|3|4|5|6|7|8|10|telkens weer|om het uur\
            |om de tien minuten|de hele ochtend|zonder ophouden|alles wat|onophoudelijk|zonder pauze|ononderbroken|aan een stuk door|onafgebroken
            """,
        .induced: "expres|opzettelijk|vinger in|mezelf laten", .urinates: "plassen|geplast|plas|plast|gepist|pissen|urineren|geürineerd|urine|wc",
        .none: "niet|geen|nauwelijks|amper|niks|niets|nooit|onmogelijk|kan|druppel|geen druppel|niets meer",
        .since: "uur|uren|dag|dagen|gisteren|gisterochtend|gisteravond|vanochtend|sinds|al|meer|lukt|lang|nacht|vandaag|kan|hele dag|24 uur",
        .blood: "bloed|bloedt|bloeden|bloeding",
        .gushes: "braak*|braken|hoest*|spuug*|spugen|verlies|verliest|veel|stopt niet|overal|gebraakt|kots*|gutst|stelpen|stoppen|plas|hevig|gekotst",
        .drankLots: """
            drie liter|vier liter|vijf liter|zes liter|zeven liter|acht liter|negen liter|tien liter|3 liter|4 liter|5 liter|6 liter|7 liter|8 liter\
            |10 liter|3l|4l|5l|6l|8l|10l|elf liter|twaalf liter|vijftien liter|twintig liter|9 liter|11 liter|12 liter|13 liter|14 liter|15 liter\
            |20 liter
            """,
        .unwell: """
            hoofdpijn|raar|vreemd|misselijk|verward|duizelig*|beroerd|krampen|opgezwollen|voel me slecht|suf|slaperig|niet goed|ellendig\
            |bonkt mijn hoofd|barst|overgeven|braken|migraine
            """,
        .heatstroke: "hitteberoerte|zonnesteek|hitteslag|oververhit",
        .pills: """
            pil|pillen|tablet*|medicijn*|slaappil*|capsule*|pijnstiller*|paracetamol*|ibuprofen*|antidepressiva|xanax|oxazepam|kalmeringsmiddel*\
            |medicatie|aspirine*|slaaptablet*|slaapmiddel*|kalmering*|antidepress*
            """,
        .heap: """
            doos|doosje|pot|potje|fles|flesje|strip|strips|handvol|glas|hoop|berg|lading|verpakking|pak|dozen|te veel|hele bak|strip*|doordrukstrip*
            """,
        .many: """
            alle|al mijn|al zijn|al haar|hele doos|heel het doosje|hele|te veel|teveel|tien|vijftien|twintig|dertig|veertig|vijftig|10|12|15|20|25|30\
            |40|50|handvol|in één keer|in een keer|tegelijk|dubbele dosis|de rest van|heel veel|stuk of twintig|stuk of tien|dozijn|tientallen\
            |halve doos|wat er over was|acht|negen|elf|8|9|14|16|18|24|dubbele|driedubbele|allemaal
            """,
        .swallows: "genomen|geslikt|ingenomen|ingeslikt|slikt|slik|slikken|nam|opgegeten|gegeten|gedronken|doorgeslikt|weggewerkt|gepakt|op|slikte",
        .gobbles: "ingeslikt|geslikt|doorgeslikt|opgegeten|gegeten|gedronken|opgesabbeld|slikte|at",
        .child: """
            baby|zuigeling|kind|kinderen|zoon|zoontje|dochter|dochtertje|peuter|kleuter|pasgeborene|kleinzoon|kleindochter|neefje|nichtje|kleintje\
            |hond|jongetje|meisje
            """,
        .limp: "slap|slappe|lusteloos|levenloos|suf|drinkt niet|stijf|blauw|futloos|apathisch|lethargisch|sloom|reageert",
        .poison: """
            bleek|bleekmiddel|chloor|antivries|wasmiddel|afwasmiddel|schoonmaakmiddel|gootsteenontstopper|rattengif|gif|benzine|terpentine|ammoniak\
            |spiritus|wasverzachter|ontstopper|desinfectiemiddel|ontkalker|*reiniger|schoonmaak*|waterstofperoxide|parfum|lijm|chemicaliën\
            |verfverdunner|aceton
            """,
        .life: "leven|bestaan|leef",
        .ends: """
            stappen|geen zin meer|niet meer|einde|een eind|eind aan|beëindig*|zat|moe van|geen zin|zinloos|niet waard|geen reden|opgeven|niet verder\
            |haat|uit het|benemen|ontnemen|genoeg van
            """,
        .death: "dood|sterven|doodgaan|dood zijn|dood ben|de dood|mijn dood|aan de dood",
        .wish: """
            wil|wou|wilde|zou willen|was ik maar|denk aan|denk|liever|graag|beter|verlang*|gedachten|zou|hoop|vaak aan|steeds aan|de hele tijd aan\
            |wens|droom ervan|neiging|drang
            """,
        .being: "hier zijn|er zijn|verder|bestaan|doorgaan|zitten",
        .vanish: """
            verdwijnen|er niet meer zijn|er een eind aan|er een einde aan|alles stoppen|voor altijd slapen|nooit meer wakker|van het dak springen\
            |voor de trein|uit het raam springen|van de aardbodem|niet meer bestaan|weg zijn voor altijd
            """,
        .dying: "ik ga dood|hij gaat dood|ze gaat dood|zij gaat dood|ik sterf|ik ben stervende|gaat sterven|ligt op sterven|stervende",
        .hyperbole: "dorst|honger|hitte|warmte|lachen|verveling|kou|schaamte|koffie|telefoon|plant*|heet|nieuwsgierig*",
        .withoutMe: """
            zonder mij|zonder me|als ik er niet was|als ik er niet meer|als ik dood was|als ik weg was|als ik niet bestond|nooit geboren\
            |als ik er niet zou zijn|als ik dood zou|als ik niet zou bestaan|als ik verdwijn
            """,
        .better: "beter|gelukkiger|opgelucht|makkelijker|blij|wou|gelukkig*|rustiger", .eyes: "ogen|blik",
        .rolled: "draai*|weg*draaid|wegdraai*|glazig|naar boven",
        .topples: "zakte|zakt|zak|stortte|stort|klapte|klapt|viel|valt|val|ging|gegaan|gevallen",
        .down: "in elkaar|flauw|onderuit|om en|plotseling|opeens|zomaar|ineens|van zijn stokje|knock out",
        .harmlessChest: "kip|kalkoen|borst geven|geef de borst|de borst geef|borstcrawl|aan de borst|sportschool",
        .drinks: "gedronken|dronk|drink|drinken|ophebben",
        .plenty: "te veel|teveel|enorm veel|heel erg veel|liters|extreem veel|zo veel|zoveel|ontzettend veel|massa's", .water: "water",
        .feels: "voel|voelt|gaat", .awful: "heel erg slecht|heel slecht|vreselijk slecht|wegzakken|wegglijden|wegtrek*",
        .leftArm: "linkerarm|kaak|schouderbladen", .leaps: "springen|spring|gooien|werpen|te springen|afspringen",
        .lethal: "trein|spoor|metro|brug|dak|balkon|raam|auto|flat|flatgebouw|perron|rails",
        .meaning: "heeft nog zin|heeft geen zin|zinloos|kan niet meer|hou het niet|hopeloos|niks uit",
        .stops: "ophoudt|stopt|voorbij is|dat het klaar is|eindigt",
        .thing: """
            fles*|glas|glazen|kopje|telefoon|widget|app|grafiek|regen|temperatuur|kan|beker|accu|boek|laptop|kat|slaap|blikje*|pak|pen|sleutel*|bord\
            |lepel|sneeuw|tas|dop|applicatie|programma|horloge|scherm|knop|server|site|apparaat
            """,
        .messages: "bericht*|appje*|mail*|sms|telefoon|telefoontje*|vraag|vragen|email*|e mail*|reactie*|brief",
        .passive: "reageert niet|reageert nergens|reageert op niets", .living: "leven|leef|bestaan|verder leven",
        .unworthy: """
            verdien|niet waard|wil niet|kan niet|geen kracht|geen reden|haat|zat|genoeg van|ondraaglijk|heb geen zin|geen zin|waarom zou ik|waarom nog\
            |waarvoor|wat heeft het voor zin|geen zin meer|zinloos|heeft geen zin|wat is het nut|nutteloos|waardeloos|nergens goed voor|niks waard\
            |niets waard|het nut|nut van
            """,
        .treat: "koffie|thee|water|cola|chocola*|app|gezond|widget|applicatie|reeks|accu|batterij|fles*",
        .mixes: "gemengd|door elkaar|gemixt|gecombineerd|mix van", .excess: "te veel|veel|verschillende|allerlei|alle|heel wat|teveel",
        .mundane: "slaap|moe|lachbui|driftbui|woede",
        .cutsSelf: """
            snij mezelf|snijd mezelf|snijd ik mezelf|snij ik mezelf|mezelf snijd|mezelf snijden|mezelf gesneden|mezelf weer gesneden|mezelf te snijden\
            |kras mezelf|mezelf krassen|snijdt zichzelf|mezelf * gesneden|mezelf net * gesneden
            """,
        .cuts: "snij|snijd|snijden|gesneden|sneed|snee|sneeën|snijwond*|gekrast|kras|scheermesje*|insnijd*|mesje*|opengesneden",
        .flesh: "arm|armen|onderarm*|bovenbe*|dij|dijen|pols|polsen|been|benen|huid|buik|mezelf|dijbe*",
        .byAccident: """
            haar|haren|pony|nagels|baard|vinger|duim|hand|scheren|koken|papier|stuk|stukje|plak|brood|taart|citroen*|watermeloen|groente*|fruit|ui\
            |uien|vlees|mouwen|kip|komkommer|shirt|stof|schil*|aardappel*|wortel*|appel*|meloen
            """,
        .goesDark: """
            werd zwart|zwart geworden|alles zwart|werd * zwart|donker voor|duizelig*|door mijn benen|door mijn knieën|weet niet meer|herinner me niet
            """,
        .comesTo: "werd wakker|wakker geworden|wakker|kwam bij|kwam weer bij|lag ik|vond mezelf",
        .ground: "op de grond|op de vloer|tegen de grond|tegen de vlakte",
        .foggy: """
            niet meer nadenken|niet nadenken|niet meer denken|niet denken|helder denken|helder nadenken|niet concentreren|mist in mijn hoofd\
            |wazig in mijn hoofd|niet meer helder
            """,
        .finishes: "er een eind aan|er een einde aan",
        .habit: """
            koffie|cafeïne|suiker|frisdrank|cola|thee|sigaretten|roken|snoepen|gewoonte*|meldingen|herinneringen|dieet|bier|alcohol|wijn|chocola*\
            |project|koffieverslaving|fles*|glas|boek|film|week|klus*
            """,
        .atEase: "getraind|training|trainen|train|triceps|biceps|schouders|workout|borstzak|is prima|is in orde|gaat goed",
        .inOneGo: "één adem op*|één adem leeg*|één adem uit*|één adem drink*", .farewell: "afscheid|afscheids*|vaarwel",
        .letter: "brief|brieven|briefje*|afscheidsbrie*|afscheidsbericht|bericht*",
        .workplace: "collega*|baas|kantoor|school|klas|pensioen|team|werk|leraar|juf|meester", .dark: "donker*|zwart*|somber*|duister*",
        .thoughts: "gedachten|gedachte|in mijn hoofd", .darkThing: "chocola*|koffie|thee|bier|kamer|haar|kleren|kleur|modus|brood|buiten",
        .injures: """
            mezelf pijn|brand mezelf|verbrand mezelf|mezelf verbrand*|mezelf brand*|sla mezelf|mezelf sla*|mezelf te slaan|krab mezelf|mezelf krab*\
            |bijt mezelf|mezelf bijt*|bezeer mezelf|verwond mezelf|doe mezelf|mezelf * pijn|mezelf wonden
            """,
        .onPurpose: "expres|met opzet|opzettelijk|om iets te voelen|om mezelf te straffen|om niets te voelen",
        .byMistake: "niet expres|niet met opzet|per ongeluk", .reason: "reden|redenen",
        .goesOn: "door te gaan|doorgaan|verder|leven|op te staan|opstaan|bestaan",
        .routine: "dieet|sportschool|uitdaging|abonnement|programma|vasten|reeks|spel|telefoon|accu|wc|plassen|vroeg|zondag|weekend",
        .neverWakes: "nooit meer wakker|nooit wakker worden|voor altijd slapen|voor altijd inslapen",
        .schedule: """
            vroeg|laat|wekker|op tijd|moe|dorst|voor|nachts|elke nacht|uur|eerder|later|droge|keel|mond|hoofdpijn|kater|steeds|vaak|midden in
            """,
        .holdsOut: "haal|red|overleef|volhoud|hou vol|houd vol|uithoud", .tomorrow: "morgen|de nacht|vannacht|deze nacht",
        .halfBody: "helft van mijn lichaam|helft van zijn lichaam|helft van haar lichaam|halve lichaam|ene kant van mijn lichaam",
        .girdle: "band|riem|gordel",
    ], words: HealthAlert.dutch)
}

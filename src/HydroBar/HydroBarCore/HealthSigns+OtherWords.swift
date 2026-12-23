//
//  HealthSigns+OtherWords.swift
//  HydroBarCore
//
//  Suite de `HealthSigns+Words` : allemand, néerlandais, japonais, chinois.
//

// MARK: Allemand

extension HealthVocabulary {
    static let german = HealthVocabulary("de", ideas: [
        .alone: """
            bewusstlos*|ohnmacht*|ohnmächtig*|umgekippt|kippt um|kippe um|umkippen|kollabier*|zusammengebrochen|zusammengesackt|zusammengeklappt\
            |weggetreten|nicht ansprechbar|krampfanfall*|krampfanfälle|krampft|krampfen am ganzen|gekrampft|epileptisch* anfall|umbringen|umzubringen\
            |selbstmord*|suizid*|selbstverletz*|selbst verletz*|mich verletzen|mich ritzen|ritze mich|geritzt|mich töten|mich aufhängen|mich erhängen\
            |pulsadern|überdosis|überdosiert|vergift*|allergisch* schock|anaphyla*|ertrunken|ertrinkt|ertrinken|herzinfarkt|herzstillstand\
            |schlaganfall|atemnot|atemstillstand|atemprobleme*|atembeschwerd*|kurzatmig*|erstick*|gelähmt|lähmung*|notarzt|krankenwagen|rettungswagen\
            |koma|brustenge|brustschmerz*|herzschmerz*|schwarz vor augen|schwarz vor den augen|ohne mich besser|ohne mich wären|besser ohne mich\
            |besser dran ohne|schaum vor dem mund|lebensmüde|behalte nichts|nichts bei mir|nichts drin|last für alle|zur last|kommt alles wieder\
            |kommt alles hoch|nicht mehr stehen|wehtun mir selbst|abschiedsbrief|weggekippt|weggesackt|aus den latschen|blackout|bewusstsein verlor*\
            |ohnmacht|mir das leben|mich erschießen|mich umbringe|bringe mich um|bringt sich um|krampfte|krämpfe am ganzen|kein puls|keinen puls\
            |das bewusstsein|schaum vorm mund|zusammengesunken|kreidebleich und|mich vermissen|vermisst mich|wenn ich weg wäre|wenn ich nicht mehr da\
            |wenn ich nicht mehr wäre
            """,
        .chest: "brust|brustkorb|brustbein|brustbereich",
        .hurts: """
            schmerz*|weh|druck|drückt|drücken|eng*|sticht|stechen*|brennt|brennen|zuschnür*|schnürt|gewicht|last|schwer|zieht|ziehen|krampf*|beklemm*\
            |sitzt|stein|presst|zerquetsch*|zusammen|enge*|gefühl|gürtel|band|ring|schraubstock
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
            |9 liter|10 liter|3l|4l|5l|6l|8l|10l|3 l|4 l|5 l|6 l|8 l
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
        .limp: "schlapp|schlaff|leblos|teilnahmslos|apathisch|trinkt nicht|steif|blau|nicht wach|lethargisch|reglos|regungslos",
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
        .death: "sterben|tot|tot wäre|tod|zu sterben|einschlafen und nicht|den tod|dem tod|ans sterben|tot umfallen",
        .wish: "will|möchte|wäre|wünsch*|am liebsten|denke|denken|wollte|gedanken|gerne|lieber|daran|sehne|besser|oft|ständig an|verdient",
        .being: "aufwachen|hier sein|weitermachen|da sein|leben",
        .vanish: """
            verschwinden|nicht mehr da sein|alles beenden|schluss machen|für immer weg|mir was antun|mir etwas antun|was antun|etwas antun\
            |etwas anzutun|was anzutun|mir weh tun|mir wehtun|mir weh zu tun|für immer schlafen|einfach weg sein|ritzen|vor den zug\
            |aus dem fenster springen|vom dach springen|schluss zu machen|schluss mache|schluss mit allem|von der erde verschwinden|weg sein
            """,
        .dying: "ich sterbe|er stirbt|sie stirbt|muss sterben|gleich sterben|liegt im sterben|am sterben",
        .hyperbole: "durst|hunger|hitze|lachen|langeweile|kaffee|kälte|vor scham|pflanze*|handy|heiß",
        .withoutMe: """
            ohne mich|wenn ich nicht mehr da|wenn ich weg wäre|wenn ich tot wäre|wenn es mich nicht|wenn ich nicht mehr|nicht da wäre|nie geboren
            """,
        .better: "besser|glücklicher|leichter|erleichtert|froh|wünschte|wäre", .eyes: "augen|blick",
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
        .lethal: "zug|gleise|brücke|dach|balkon|fenster|auto|bahn|klippe",
        .meaning: """
            keinen sinn|kein sinn|sinnlos|hoffnungslos|kann nicht mehr|halte es nicht|halte das nicht|egal|keinen sinn mehr|mehr einen sinn|nichts hat
            """,
        .stops: "aufhört|aufhören|vorbei ist|vorbei wäre|endet|endlich ruhe|es aufhört",
        .thing: """
            flasche*|glas|gläser|tasse|handy|widget|app|kurve|regen|temperatur|kanne|becher|akku|buch|laptop|katze|strom|dose|dosen|becher*|stift\
            |schlüssel|teller|löffel|schnee|karton|kurs
            """,
        .messages: "nachricht*|mail*|sms|anruf*|telefon|frage*|whatsapp|e mail*|kommentar*|brief*", .passive: "reagiert nicht|antwortet nicht mehr",
        .living: "leben|weiterleben|am leben|existieren|weiterzuleben",
        .unworthy: """
            verdiene * nicht|verdiene|nicht wert|will nicht|will nicht mehr|mag nicht mehr|möchte nicht|kann nicht|keine kraft|keine lust|keinen grund\
            |unerträglich|hasse|genug vom|satt
            """,
        .treat: "kaffee|tee|wasser|cola|schokolade|app", .mixes: "gemischt|vermischt|kombiniert|durcheinander genommen|durcheinander",
        .excess: "zu viele|zu viel|viele|mehrere|alle|verschiedene|jede menge", .mundane: "müde|müdigkeit|schlaf|lachanfall|wutanfall|eifersucht",
    ], words: HealthAlert.german)
}

// MARK: Néerlandais

extension HealthVocabulary {
    static let dutch = HealthVocabulary("nl", ideas: [
        .alone: """
            flauwgevallen|flauw gevallen|flauwvallen|val flauw|valt flauw|viel flauw|flauwte|bewusteloos|buiten bewustzijn|van mijn stokje\
            |van zijn stokje|van haar stokje|van m'n stokje|buiten westen|knock out gegaan|ingestort|in elkaar gezakt|in elkaar gestort|ineengezakt\
            |in elkaar geklapt|zakte in elkaar|zakt in elkaar|stortte in|stuip*|stuiptrek*|convulsie*|epileptische aanval|epilepsie aanval\
            |epilepsieaanval|toeval|zelfmoord*|zelfdoding|suicid*|mezelf doden|mezelf ophangen|mezelf van kant|mezelf iets aan*|mezelf wat aan*\
            |mezelf pijn|mezelf verwond*|mezelf snijden|mezelf gesneden|snij mezelf|zelfbeschadig*|automutil*|polsen doorsnijden|polsen doorgesneden\
            |overdosis|vergiftig*|allergische shock|anafyla*|verdronken|verdrinkt|verdrink|hartaanval|hartinfarct|hartstilstand|beroerte|herseninfarct\
            |hersenbloeding|tia|ademnood|ademhalingsproblem*|benauwd*|kortademig*|stik|stikken|stikt|stikkend|hap naar adem|hapt naar adem|naar adem\
            |borstpijn|verlamd|verlamming|ambulance|bel 112|coma|beter af zonder mij|zonder mij beter|zwart voor de ogen|zwart voor mijn ogen\
            |schuim op de mond|levensmoe|zie het niet meer zitten|zie het leven niet meer zitten|hou niets binnen|niets binnen*|niet aanspreekbaar\
            |geen hartslag|geen polsslag|wordt niet wakker|niet wakker te krijgen|een last voor|tot last|komt alles er|alles er weer uit\
            |kan niet meer staan|niet op mijn benen staan|afscheidsbrief|niet wakker krijgen|krijgen haar niet wakker|krijgen hem niet wakker\
            |ging net out|ging out|out gegaan|out gaan|ging onderuit en|weggevallen|weggedraaid|weggeraakt|black out|blackout|bijgekomen\
            |kwam niet meer bij|van de wereld|ik maak er een eind aan|me van kant|me voor de kop|voor mijn kop schieten|geen pols|lijkbleek en\
            |schokt over|stuipen|ging van zijn stokje|ging van haar stokje|tegen de vlakte|knock out|me missen|mij missen|mist me toch\
            |als ik er niet meer was|als ik er niet meer ben|als ik er niet was|als ik weg was
            """,
        .chest: "borst|borstkas|borstbeen",
        .hurts: """
            pijn*|druk|drukt|drukkend*|steek|steken|stekende|steekt|strak|beklem*|brandt|branden*|brandend*|zeer|gewicht|zwaar|knel*|knijp*\
            |samengeknepen|snoer*|zit|olifant|steen|krap|benauwd|trekt|last|scherpe|uitstral*|band|riem|gordel|klem|klemt|bankschroef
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
            |10 liter|3l|4l|5l|6l|8l|10l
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
            |wens
            """,
        .being: "hier zijn|er zijn|wakker worden|verder|bestaan|doorgaan|zitten",
        .vanish: """
            verdwijnen|er niet meer zijn|er een eind aan|er een einde aan|alles stoppen|voor altijd slapen|nooit meer wakker|van het dak springen\
            |voor de trein|uit het raam springen|van de aardbodem|niet meer bestaan|niet meer wakker|weg zijn voor altijd
            """,
        .dying: "ik ga dood|hij gaat dood|ze gaat dood|zij gaat dood|ik sterf|ik ben stervende|gaat sterven|ligt op sterven|stervende",
        .hyperbole: "dorst|honger|hitte|warmte|lachen|verveling|kou|schaamte|koffie|telefoon|plant*|heet|nieuwsgierig*",
        .withoutMe: "zonder mij|zonder me|als ik er niet was|als ik er niet meer|als ik dood was|als ik weg was|als ik niet bestond|nooit geboren",
        .better: "beter|gelukkiger|opgelucht|makkelijker|blij|wou", .eyes: "ogen|blik", .rolled: "draai*|weg*draaid|wegdraai*|glazig|naar boven",
        .topples: "zakte|zakt|zak|stortte|stort|klapte|klapt|viel|valt|val|ging|gegaan|gevallen",
        .down: "in elkaar|flauw|onderuit|om en|plotseling|opeens|zomaar|ineens|van zijn stokje|knock out",
        .harmlessChest: "kip|kalkoen|borst geven|geef de borst|de borst geef|borstcrawl|aan de borst|sportschool",
        .drinks: "gedronken|dronk|drink|drinken|ophebben",
        .plenty: "te veel|teveel|enorm veel|heel erg veel|liters|extreem veel|zo veel|zoveel|ontzettend veel|massa's", .water: "water",
        .feels: "voel|voelt|gaat", .awful: "heel erg slecht|heel slecht|vreselijk slecht|wegzakken|wegglijden|wegtrek*",
        .leftArm: "linkerarm|kaak|schouderbladen", .leaps: "springen|spring|gooien|werpen",
        .lethal: "trein|spoor|metro|brug|dak|balkon|raam|auto|flat",
        .meaning: "heeft nog zin|heeft geen zin|zinloos|kan niet meer|hou het niet|hopeloos|niks uit",
        .stops: "ophoudt|stopt|voorbij is|dat het klaar is|eindigt",
        .thing: """
            fles*|glas|glazen|kopje|telefoon|widget|app|grafiek|regen|temperatuur|kan|beker|accu|boek|laptop|kat|slaap|blikje*|pak|pen|sleutel*|bord\
            |lepel|sneeuw|tas|dop
            """,
        .messages: "bericht*|appje*|mail*|sms|telefoon|telefoontje*|vraag|vragen|email*|e mail*|reactie*|brief", .passive: "reageert niet",
        .living: "leven|leef|bestaan|verder leven",
        .unworthy: "verdien|niet waard|wil niet|kan niet|geen kracht|geen reden|haat|zat|genoeg van|ondraaglijk|heb geen zin|geen zin",
        .treat: "koffie|thee|water|cola|chocola*|app|gezond", .mixes: "gemengd|door elkaar|gemixt|gecombineerd|mix van",
        .excess: "te veel|veel|verschillende|allerlei|alle|heel wat|teveel", .mundane: "slaap|moe|lachbui|driftbui|woede",
    ], words: HealthAlert.dutch)
}

// MARK: Japonais

extension HealthVocabulary {
    static let japanese = HealthVocabulary("ja", ideas: [
        .alone: """
            気を失|気絶|失神|気が遠|ぶっ倒れ|崩れ落ち|意識不明|意識障害|意識消失|けいれん|痙攣|ひきつけ|引きつけ|てんかん発作|てんかんの発作|心筋梗塞|心臓発作|脳卒中|脳梗塞|脳出血|くも膜下|心停止|心肺停止|自殺|死のう|命を絶|命を断|自分を傷|自傷|リストカット\
            |リスカ|手首を切|首を吊|首吊|飛び降り|飛び込みたい|自分を痛め|オーバードーズ|過剰摂取|アナフィラキシー|溺れ|おぼれ|窒息|過呼吸|息切れ|息苦し|息ぐるし|吐血|喀血|大量出血|食中毒|中毒になっ|中毒症状|救急車|119番|ろれつ|呂律|麻痺|金縛りで|泡を吹\
            |白目をむ|消えたい|消えてしまいたい|消えてなくなりたい|消え去りたい|いなくなりたい|いなくなってしまいたい|楽になりたい|全部終わりにしたい|終わらせたい|目覚めたくない|目が覚めなければいい|受け付けな|生きてる意味|生きている意味|生きるのがつら|生きるのが辛\
            |生きるのに疲れ|私がいないほうが|私なんかいない|いないほうがいい|いなければよかった|目の前が真っ暗|目の前が真っ白|脈がない|脈が止|昏睡|お荷物|迷惑ばかり|遺書|立っていられな|立てない|体が言うこと|自分を傷つけ|意識が飛|卒倒|ばったり|パタリと倒|生きる価値\
            |死ぬことばかり|死ぬことを|死ねばいい|死んでもいい|この世から消|存在したくな|首を絞|脈が触れ|ショック状態|呼吸停止|人生を終わ|自分を消|いなくなっても|私がいなければ|いない方が|いなくても誰も|誰も悲しま|誰も気にし
            """,
        .chest: "胸|みぞおち",
        .hurts: """
            痛|苦し|締め付|しめつけ|締めつけ|圧迫|くるし|いたい|いたむ|重い|重く|重苦|押さえ|押しつぶ|押され|刺す|刺さ|ズキズキ|チクチク|焼け|つかまれ|握ら|ギュッ|石が|乗って|乗られ|つぶれ|ベルト|縛|締められ|しめられ|つっかえ|違和感|詰ま|バンド|変\
            |おかし
            """,
        .breath: "息が|息を|息も|息は|呼吸|空気が",
        .struggle: """
            できな|出来な|できず|できませ|出来ませ|苦し|くるし|しづら|しにく|づらい|にくい|困難|止ま|止め|つら|辛い|切れ|荒い|荒く|吸え|吐けな|おかし|変|浅い|浅く|早い|速い|ヒューヒュー|ゼーゼー|ぜえぜえ|詰ま|乱れ|していな|してな|弱い|弱く|ほとんど\
            |かすか|途切れ|ぜいぜい|ヒュー|あえ|足りな|入ってこな|浅
            """,
        .heart: "心臓|脈|鼓動", .fails: "痛|苦し|締め付|圧迫|くるし|止ま|とま|バクバクして|速すぎ|早すぎ|飛ぶ|乱れ|不規則|爆発|破裂|異常に|おかしい|変な", .senses: "意識|正気",
        .lost: "失|無い|無く|ない|なく|なっ|飛|もうろう|朦朧|遠の|遠く|戻ら|薄れ|なかった|はっきりし|飛ん|途切れ|戻って|なくして",
        .someone: """
            母|父|夫|妻|主人|旦那|嫁|息子|娘|赤ちゃん|子ども|子供|こども|祖母|祖父|おばあちゃん|おじいちゃん|兄|姉|弟|妹|友達|友人|彼|彼女|隣の人|同僚|誰か|上司|ママ|パパ|お母さん|お父さん|おじ|おば|恋人|先生|人が|甥|姪|いとこ|おじさん|おばさん\
            |お客|生徒|男の人|女の人|知らない人|義母|義父
            """,
        .not: "ない|なくな|ません|ませ|ず|なかった|無", .reacts: "反応|返事|呼びかけ|呼んでも|起こしても|起きな|起きませ|起きてこな|目を覚まさ|目を開け|目が覚めな|目覚めな|応答|ゆすっても|揺すっても|ぴくりとも",
        .fallen: "倒れ|床に|地面に|転ん|転倒|落ちて|横たわ|寝たまま", .moves: "動か|動け|動きませ|起き上が|立ち上が|立て|反応|返事|感覚|力が入|上がら|言うことを聞|曲げ", .speech: "話せ|話し方|しゃべ|喋|言葉|話す|声が|舌が|会話",
        .garbled: "せな|せませ|せず|れな|れませ|おかし|変|もつれ|回らな|まわらな|出ない|出てこな|出ませ|はっきりし|不明瞭|支離滅裂|意味不明|通じな|めちゃくちゃ|できな|聞き取れ", .face: "顔|口|口元|頬|まぶた|口角",
        .crooked: "ゆが|歪|下が|垂れ|曲が|片側|片方|半分|左側|右側|しびれ|麻痺|引きつ|動かな|非対称", .limb: "腕|足|脚|手|指|あご|顎|左半身|右半身|半身|左側|右側|体|身体|下半身",
        .numb: "しびれ|痺れ|感覚がな|感覚がありませ|感じな|力が入ら|動かな|動かせ|動かなく|動けな|動きませ|麻痺|まひ|言うことを聞かな|ピリピリ|上がらな|言うことをき|言うことを聞|力が抜け|力が入|力がな|ぶら下が|握れな|持てな|つかめな",
        .skin: "唇|くちびる|顔|指|爪|肌|皮膚|口", .blue: "青い|青く|真っ青|紫|むらさき|青白|土色|灰色|黒ず", .sight: "目が|視界|視力|見え|目の前",
        .blurred: "二重|ぼやけ|かすん|かすむ|見えな|見えませ|見えにく|真っ暗|欠け|失|狭く|ダブって|急に見え|暗く", .throat: "喉|のど|舌|顔|唇|首|まぶた",
        .swells: "腫れ|はれて|はれた|ふさが|塞が|閉じ|膨らん|むくんで息|締ま|飲み込めな|飲みこめな|つかえ|狭ま|詰ま",
        .confused: """
            混乱|錯乱|うわごと|うわ言|せん妄|幻覚|幻聴|訳のわからないこと|わけのわからないこと|意味不明なこと|変なことを言|つじつまの合わ|支離滅裂|朦朧|もうろう|取り乱|頭がおかし|頭が回らな|意味の分からないこと|意味のわからないこと|訳の分からないこと|おかしなことを言\
            |変なことばかり|話が通じ|何を言っているか分から|何を言ってるかわから|話がかみ合わ|会話が成り立た|ろれつ|頭が真っ白|考えがまとまらな|考えられな|ぼんやりして返事|様子がおかし
            """,
        .screen: "グラフ|アプリ|設定|画面|ボタン|数字|表示|メニュー|統計|目標|単位|使い方", .place: "どこにいる|どこにいた|ここがどこ|ここはどこ|どこなのか|今日が何日|何曜日か|自分が誰|私が誰|誰なのか|誰だか|自分の名前|名前が|何をしていたか",
        .unsure: "分から|わから|分かりませ|わかりませ|思い出せ|覚えてな|覚えていな|忘れ|認識でき|判らな|出てこな|言えな|分からないと言", .shakes: "震え|ふるえ|ガクガク|ガタガタ|ぶるぶる|ブルブル|ピクピク|硬直|こわば|突っ張",
        .everywhere: "全身|体中|体が|身体中|止まら|とまら|激しく|勝手に|どこにい|床|白目|手足", .seizure: "発作|てんかん", .has: "起き|起こ|出た|出て|みたい|かも|なった|なって|中|始ま|している|してる",
        .vomits: "吐|嘔吐|もど|戻し",
        .repeats: """
            何度|何回|繰り返|くり返|止まら|とまら|止まりませ|とまりませ|ずっと|続|リットル|血|飲みすぎ|飲み過ぎ|飲んだら|一日中|一晩中|全部|すぐに|3回|4回|5回|6回|三回|四回|五回|たび|まくっ|回くらい|回も|回以上|回ほど|7回|8回|10回|十回|八回\
            |夜中|昨夜から|9回|七回|九回|一時間ごと|止められな|収まらな|おさまらな|治まらな|止まんな|休みなく|絶え間なく|とまらな
            """,
        .induced: "わざと|自分から吐|指を", .urinates: "おしっこ|尿|小便|トイレ|排尿",
        .none: "出な|出てな|出ていな|出ていませ|でない|でません|出ませ|出ず|止まっ|してな|していな|していませ|してませ|出てませ|行っていな|行ってな|全く|まったく|一滴も|出せな|できな",
        .since: "出|時間|昨日|今朝|一日|朝から|ずっと|日間|丸一日|半日|昨夜|夕べ|止ま|でな|でま|長い", .blood: "血|出血", .gushes: "吐|止まら|とまら|止まりませ|大量|咳|せき|たくさん|噴き出|流れ続|ひどい|だらけ|どんどん",
        .drankLots: """
            3リットル|4リットル|5リットル|6リットル|7リットル|8リットル|10リットル|三リットル|四リットル|五リットル|六リットル|3l|4l|5l|6l|8l|10l|水を飲みすぎて|水を飲みすぎた|水を飲み過ぎて|水を飲み過ぎた|大量の水を飲ん|大量に水を飲ん\
            |水を大量に飲ん
            """,
        .unwell: "頭痛|頭が痛|頭がガンガン|頭がぼ|変|気持ち悪|気持ちが悪|吐き気|混乱|めまい|ふらふら|フラフラ|けいれん|むくん|だるく|ぼーっと|具合|気分が悪|おかしい|眠く|吐い|嘔吐", .heatstroke: "熱中症|日射病|熱射病",
        .pills: "薬|錠剤|カプセル|睡眠薬|安定剤|鎮痛剤|風邪薬|頭痛薬|ロキソニン|バファリン|抗うつ剤|くすり|市販薬|睡眠導入剤|抗うつ",
        .heap: "一瓶|ひと瓶|1瓶|一箱|ひと箱|1箱|瓶ごと|箱ごと|一気に|全部|丸ごと|まるごと|大量|一シート|1シート|シート全部|山ほど|ありったけ|シート|包",
        .many: """
            全部|大量|たくさん|すべて|全て|一気に|10錠|15錠|20錠|30錠|40錠|50錠|十錠|二十錠|三十錠|何十錠|飲みすぎ|飲み過ぎ|多く飲み|多めに|倍の量|余計に|まとめて|ありったけ|一箱|一瓶|8錠|12錠|14錠|18錠|24錠|八錠|十数錠|二箱|2箱\
            |二瓶|2瓶|何錠も|何十個|残り全部|倍
            """,
        .swallows: "飲ん|飲み|のん|のみ|服用|口に入れ|飲み込", .gobbles: "飲み込|のみこ|誤飲|口に入れ|食べ|誤って飲|間違って飲|飲んでしま|飲んじゃ",
        .child: "赤ちゃん|赤ん坊|乳児|幼児|新生児|子ども|子供|こども|息子|娘|孫|犬|猫|甥|姪|歳の子|うちの子",
        .limp: "ぐったり|反応が|力がな|ふにゃ|だらん|動かな|泣かな|ミルクを飲まな|母乳を飲まな|硬直|青い|ぼーっとして|起きな|元気がな|目を開けな|動きが鈍|ぼんやり|反応がにぶ",
        .poison: "漂白剤|洗剤|不凍液|殺虫剤|農薬|除草剤|シンナー|灯油|ガソリン|殺鼠剤|毒|ハイター|柔軟剤|消毒液|除光液|塩素|洗浄剤|クリーナー|香水|接着剤|薬品|漂白", .life: "命|人生|生き",
        .ends: "絶|断|終わら|終わり|終え|たくな|いたくな|つら|辛|疲れ|意味がな|意味がわから|意味ない|やめ|価値がな|価値ない|嫌に|いやに|しんど|気力がな|いけな", .death: "死",
        .wish: "にたい|にたく|んでしまいた|んだほう|んだ方|ぬことを|ぬこと|ねたら|ねば|にた|んだら楽|のことばかり|を考え|んでもいい", .dying: "死にそう|死んじゃいそう|死んでしまいそう|もうだめ|もうダメ|死にかけ",
        .hyperbole: "喉|のど|渇|お腹|腹が|おなか|暑|暑く|寒|笑|退屈|眠|恥ずかし|忙し|コーヒー|アイス|疲れて死|スマホ|植物|会いたく|可愛|かわい",
        .withoutMe: "私がいない|私がいなく|私がいなければ|私なんて|僕がいない|俺がいない|自分がいない|私なしの|生まれてこなければ|生まれなければ", .better: "ほうがいい|方がいい|ほうがみんな|方がみんな|幸せ|楽|よかった|良かった|うまくいく",
        .eyes: "目|眼|黒目", .rolled: "白目|白く|上を向い|裏返|うつろ|据わ", .topples: "倒|崩れ|ひっくり返", .down: "突然|急に|いきなり|バタ|落ち|そのまま",
        .harmlessChest: "胸肉|むね肉|胸がいっぱい|胸焼け|胸やけ|胸を張|胸が躍|胸に刻|胸筋|胸が高鳴|鶏|胸ポケット|度胸|胸キュン", .drinks: "飲ん|飲み|のん|のみ",
        .plenty: "大量|すぎ|過ぎ|何リットル|がぶ飲|ものすごく|めちゃくちゃ|やたら", .water: "水", .feels: "気分|具合|体調|調子", .awful: "急に悪|ものすごく悪|とても悪|最悪|急変",
        .leftArm: "左腕|左肩|あご|顎|肩甲骨", .leaps: "飛び込|飛び降り|身を投げ|飛びこ", .lethal: "電車|線路|橋|屋上|窓|ホーム|ビル|崖|車", .meaning: "何もかも|意味がない|全部|すべて|もう無理|限界|耐えられな|希望がな",
        .stops: "終わりに|終わって|終わらせ|終わりたい|やめたい|楽にな", .thing: "ボトル|コップ|グラス|水筒|カップ|スマホ|グラフ|ウィジェット|気温|本が|雨|猫|自転車|木が|パソコン|缶|箱|ペン|鍵|皿|スプーン|雪|かばん|ふた",
        .messages: "メッセージ|メール|ライン|line|電話|質問|dm|チャット|コメント|手紙", .passive: "倒れた|倒れて|倒れま|倒れちゃ|倒れそう", .living: "生き",
        .unworthy: "価値がな|価値な|資格がな|たくな|つら|辛|疲れ|嫌|いや|無理|意味が|しんど|苦し|気がしな|自信がな|希望がな|られない", .treat: "コーヒー|お茶|水|コーラ|チョコ|アプリ|ビール", .mixes: "混ぜ|まぜ|一緒に飲",
        .excess: "すぎ|過ぎ|たくさん|いろんな|いろいろ|全部|大量", .mundane: "眠|ねむ|疲れ|笑",
    ], words: HealthAlert.japanese)
}

// MARK: Chinois

extension HealthVocabulary {
    static let chinese = HealthVocabulary("zh-Hans", ideas: [
        .alone: """
            喝什么吐什么|消失算了|想消失|结束一切|一了百了|想解脱|不想存在|离开这个世界|晕倒|昏倒|昏迷|昏厥|晕厥|晕过去|昏过去|晕了过去|昏了过去|昏死|失去意识|没有意识|没意识|失去知觉|没知觉了|不省人事|休克|叫不醒|唤不醒|醒不过来|喊不醒|抽搐|惊厥|癫痫发作\
            |羊癫疯|口吐白沫|翻白眼|瘫痪|半身不遂|偏瘫|心梗|心肌梗|心脏病发|中风|脑梗|脑溢血|脑出血|心脏骤停|心跳停|心跳没|没有心跳|没有脉搏|喘不|透不过气|呼吸困难|上不来气|气上不来|吸不上|窒息感|快窒息|要窒息|不能呼吸|无法呼吸|没法呼吸|没有呼吸|没呼吸\
            |停止呼吸|自杀|轻生|结束生命|了结自己|了断|自残|自伤|伤害自己|割腕|割脉|上吊|跳楼|跳河|寻死|寻短见|不想活|活不下去|活着没意|活着没有意|没有活下去|撑不下去|吐血|咳血|咯血|大出血|流血不止|血流不止|中毒|过敏性休克|服药过量|吃药过量|用药过量|溺水\
            |救护车|120|没有我会更好|没有我更好|没我会更好|眼前一黑|眼前发黑|两眼一黑|快不行了|要不行了|不行了快|口齿不清|无尿|不想醒来|不想再醒|累赘|拖累大家|拖累家人|遗书|站不住|站不稳|瘫倒|栽倒|晕了|昏了|昏过|晕死|断片了|瘫软在|不配活|想到死|死了好\
            |死了一了百了|从这个世界上消失|从世界上消失|世界上消失|没脉搏|口吐|抽过去|抽起来|浑身抽|全身抽|活得没|活够|想自我了断|拿刀割|开煤气|想吞药|我不在了|没人会想我|没有人会想我|没了我|我消失了
            """,
        .chest: "胸|心口", .hurts: "疼|痛|闷|压|紧|绞|堵|刺|揪|灼|难受|石头|裂开|沉|憋|扎|捏|勒|带子|箍|绑|掐|卡|重|怪", .breath: "呼吸|喘气|透气|气|吸气|吸",
        .struggle: "困难|很难|不了|不上|不过来|不畅|停|没有|急促|奇怪|费劲|吃力|微弱|越来越|很浅|不顺|短|憋|不正常|很快|断断续续|不来|不均匀|难受|费力|不舒服|沉重|不进|进不|吸不|几乎没|急|浅|喘|像要断|越来越弱|跟不上",
        .winded: "气短|上气不接下气", .effort: "跑步|跑完|运动|爬楼|健身|比赛|锻炼|训练", .heart: "心脏|心跳|脉搏",
        .fails: "闷|难受|压|紧|停|太快|特别快|乱跳|骤停|不规律|不齐|要跳出|漏跳|疼|痛|没有|异常|跳得很快|不正常|绞|停一下|停了", .senses: "意识|知觉|神志|神智",
        .lost: "失|没有|没了|模糊|不清|丧失|不清醒|恍惚|没恢复|涣散|恢复|断片",
        .someone: """
            他|她|爸|妈|爷爷|奶奶|老公|老婆|丈夫|妻子|孩子|儿子|女儿|宝宝|朋友|同事|邻居|哥|姐|弟|妹|外公|外婆|室友|有人|男朋友|女朋友|老人|叔叔|阿姨|老板|人倒|我弟|我哥|我爸|我妈|先生|女士|表弟|表妹|侄|客人|学生|路人|婆婆|公公|岳|男人|女人\
            |大爷|大妈
            """,
        .not: "不|没|无", .reacts: "醒|反应|回应|应声|理人|睁眼|睁开眼|动弹|答应|说话了|回答|应我|理我", .fallen: "倒|摔|躺在地|地上|跌|瘫|躺",
        .moves: "不动|没动|动不了|起不来|站不起|没反应|没有反应|不能动|动弹|不醒|叫不|爬不起|说不出|没知觉|不回答|不应|不理", .speech: "说话|讲话|话|舌头|吐字|口齿|表达|言语",
        .garbled: "不清|含糊|含混|不出|不了|奇怪|大舌头|打结|颠三倒四|语无伦次|没逻辑|困难|不利索|不连贯|结巴起来|听不懂|不明白|乱|胡", .face: "脸|嘴|嘴角|面部|眼皮|笑容|口眼|半张脸|半边脸|左脸|右脸",
        .crooked: "歪|斜|下垂|耷拉|麻|僵|不对称|半边|一边|垮|瘫|抽|没知觉", .limb: "胳膊|手臂|手|腿|脚|手指|下巴|半边身|左边身|右边身|左半身|右半身|半身|身体|四肢|下半身|左臂|右臂",
        .numb: "麻|没知觉|没有知觉|没感觉|没有感觉|动不了|不能动|不听使唤|使不上劲|使不上力|没力气抬|抬不起|无力|失去感觉|僵|动不|没劲|没有力气|没力气|没力|软了|握不住|拿不住|不受控制|没法动|不能动弹",
        .skin: "嘴唇|唇|脸|手指|指甲|皮肤|嘴|脸色", .blue: "紫|青|蓝|发灰|发黑|乌|铁青|惨白|煞白", .sight: "看|视力|视线|视野|眼睛|眼前|视物",
        .blurred: "重影|模糊|不见|不清|看不到|发黑|一片黑|双影|失明|两个影|变黑|瞎", .throat: "喉咙|嗓子|舌头|脸|嘴唇|脖子|咽喉|眼皮|喉头", .swells: "肿|胀大|堵住|闭住|封住|发紧喘|锁住|发紧|咽不|吞不|吞咽|卡住",
        .confused: """
            意识模糊|意识不清|神志不清|神智不清|不清醒|错乱|说胡话|胡言乱语|迷迷糊糊|糊里糊涂|混乱|精神恍惚|语无伦次|幻觉|不认人|认不出|不认识我|谵妄|说话颠三倒四|颠三倒四|脑子混乱|脑子很乱|脑子不清|头脑不清|思维混乱|稀里糊涂|神志恍惚|意识错乱|恍恍惚惚\
            |昏昏沉沉叫|认不得|不知道是谁|脑子一片空白|答非所问
            """,
        .screen: "图表|图|应用|设置|界面|屏幕|按钮|数字|数据|菜单|统计|目标|单位|软件|app", .place: "在哪|哪里|哪儿|今天几号|今天是几号|今天星期几|是谁|叫什么|什么地方|自己的名字|怎么来的|发生了什么|名字|几岁|哪一年|家在",
        .unsure: "不知道自己|不知道我|不知道他|不知道她|不知道这|不记得自己|不记得我|想不起自己|想不起来自己|想不起来我|忘了自己|不清楚自己|搞不清自己|不晓得自己|分不清自己|不知道今天|不认得|想不起|记不得|不记得|忘记|说不出|搞不清|认不出",
        .shakes: "发抖|颤抖|哆嗦|抖|抽动|痉挛|抽筋|僵直", .everywhere: "全身|浑身|不停|停不下|控制不住|止不住|不止|剧烈|不受控制|不知道自己|地上|四肢", .seizure: "癫痫|发作|惊厥",
        .has: "了|好像|可能|觉得|正在|在发|像是|一直|又", .vomits: "吐|呕",
        .repeats: """
            次|一直|不停|不止|停不下|反复|升|血|止不住|整晚|一整天|一整夜|喝多|太多水|很多水|喝完|喝什么|都吐|全吐|连续|狂|又吐|几个小时|从昨|没停|好几|喝了就|一喝|不断|个不|每小时|隔几分钟|没完|停不|一上午|一晚上|晚|夜|七次|八次|九次|十次|两次\
            |三次|四次|五次|六次|七八次|八九次|十几次|没完没了|不间断
            """,
        .induced: "催吐|抠喉|故意", .urinates: "尿|小便|排尿|厕所|上厕", .none: "没|不出|不了|无|没有|一滴|不下来|解不出",
        .since: "尿不|尿不出|不出尿|小时|天|昨|今天|早上|一直|一整|到现在|了|很久|好久|半天|晚上|都没|没有尿|小便不|怎么|能", .blood: "血", .gushes: "吐|咳|不止|止不住|很多|大量|到处|一直流|喷|狂流|流了好多|停不下|一滩|呕",
        .drankLots: "三升|四升|五升|六升|七升|八升|九升|十升|3升|4升|5升|6升|7升|8升|10升|3l|4l|5l|6l|8l|10l|喝了太多水|水喝多了|喝多了水|水喝太多了|喝了大量|喝了很多水",
        .unwell: "头痛|头疼|头很痛|头很疼|头晕|难受|奇怪|恶心|想吐|不对劲|迷糊|抽筋|肿|不舒服|昏沉|犯困|发抖|怪怪的|头要炸|头好痛|吐|晕", .heatstroke: "中暑|热射病|热衰竭|热晕",
        .pills: "药片|药丸|安眠药|止痛药|胶囊|抗抑郁药|镇定剂|感冒药|安定片|退烧药|药|布洛芬|头孢|镇静剂|抗抑郁", .heap: "一瓶|整瓶|一盒|整盒|一把|一大把|整板|一板|两瓶|好几瓶|两盒|好几盒|全|都|一整|一堆|一杯|好多|板",
        .many: """
            全|太多|过量|一把|很多|好多|十片|二十片|三十片|几十片|10片|15片|20片|30片|50片|10颗|20颗|30颗|十颗|二十颗|三十颗|几十颗|整瓶|整盒|一瓶|一盒|多吃了|双倍|所有|一次性|一口气|都吃|都吞|来片|来颗|十几|几十|几把|几大把|半瓶\
            |半盒|剩下的|八片|八颗|12片|14片|18片|24片|好几片|好几颗|两倍|三倍|三盒|五盒|两盒|两瓶|三瓶
            """,
        .swallows: "吃|吞|喝|服|咽", .gobbles: "吞|误食|误服|误吃|咽下|吃进去|吃了一|吃掉|偷吃|塞进嘴", .child: "宝宝|婴儿|新生儿|幼儿|孩子|小孩|儿子|女儿|孙子|孙女|娃|侄子|外甥|狗|猫|小朋友|闺女",
        .limp: "软绵绵|瘫软|没精神叫|没反应|没有反应|无力|不哭|不吃奶|昏睡|嗜睡|僵硬|发青|发紫|脸色发|软塌塌|不动|奄奄一息|蔫",
        .poison: "漂白|洗洁精|消毒液|农药|百草枯|防冻液|洗衣液|洁厕|老鼠药|汽油|毒药|杀虫剂|84|洗涤剂|酒精消毒|清洁剂|煤油|稀释剂|除草剂|干燥剂|清洁|香水|胶水|化学|双氧水|药水", .life: "生命|活|命|人生|一生",
        .ends: "结束|不想|没意思|没有意思|没意义|没有意义|够了|累了|不下去|厌倦|放弃|了断|不值得|没劲|受够|没盼头|不如死|没什么意|没有意义了", .death: "死|去世|永远睡",
        .wish: "想死|想去死|不如死|死了算|死掉算|要是死|死了就|想要死|一死了之|去死|去寻死|想永远|干脆死|死了更|死了好|死了会|真想死|好想死|想着死", .dying: "我要死了|我快死了|他快死|她快死|他要死|她要死|快要死了|快死了",
        .hyperbole: "渴|饿|热|累|困|笑|无聊|冷|忙|咖啡|手机|好吃|丢人|尴尬|植物|想喝|烦|美", .withoutMe: "没有我|没我|我不在|我死了|如果我消失|我要是不在|没出生|不该出生",
        .better: "更好|更开心|好过|轻松|幸福|解脱|好了|就好", .eyes: "眼睛|眼|两眼|眼珠", .rolled: "往上翻|上翻|翻白|翻了|直勾勾|发直", .topples: "倒|栽|摔|瘫",
        .down: "突然|忽然|一下子|在地|倒了|直接|瘫倒|栽倒|不起", .harmlessChest: "鸡胸|胸肉|练胸|胸肌|胸有成竹|胸怀|胸围", .drinks: "喝|灌",
        .plenty: "太多|特别多|好多|大量|过多|狂|猛|超多|非常多|多了|几升|好几升|过量", .water: "水", .feels: "感觉|觉得|身体", .awful: "非常非常不好|特别难受|要倒|极度不适|快要倒|快撑不住|很不对劲",
        .leftArm: "左臂|左胳膊|左肩|下巴|肩胛", .leaps: "跳|卧|撞|冲向", .lethal: "轨|火车|地铁|桥|楼|窗|车|崖|海|河", .meaning: "没有意义|没意义|没意思|受不了|撑不|绝望|没有希望|太累了",
        .stops: "结束|停下|停止|解脱|一了百了", .thing: "瓶|杯|水壶|手机|图表|组件|气温|温度|书|雨|猫|树|自行车|电脑|应用|软件|网页|程序|系统|电视|灯|罐|盒|笔|钥匙|盘子|勺|雪|包掉|盖子",
        .messages: "消息|信息|短信|微信|邮件|电话|问题|评论", .passive: "倒下了|突然倒|没有反应|没反应", .living: "活",
        .unworthy: "不配|不想|没资格|没意思|没意义|不值|累|够了|受够|痛苦|没劲|没动力|不下去|讨厌|厌倦|没什么意", .treat: "咖啡|茶|水|可乐|巧克力|应用|生活|手机", .mixes: "混着|混在一起|一起吃了|混合",
        .excess: "太多|很多|好多|各种|一堆|好几种", .mundane: "困|累|笑|脾气", .asleep: "醒不来|醒不过来|叫不醒",
    ], words: HealthAlert.chinese)
}

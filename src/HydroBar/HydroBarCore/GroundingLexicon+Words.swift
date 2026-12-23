//
//  GroundingLexicon+Words.swift
//  HydroBarCore
//
//  Les listes du contrôle par les fiches dans les 9 langues. Jamais affichées.
//

extension GroundingLexicon {
    static let words: [String: Words] = [
        "en": englishWords, "fr": french, "de": german, "es": spanish, "it": italian, "ja": japanese, "nl": dutch, "pt": portuguese, "zh-Hans": chinese,
    ]

    static let englishWords = Words(
        functions: """
            time only small choice the and but for from with into onto over under than that this these those there their them they its his
            her who whom whose which what when where why how are was were been being has have had does did done doing can could may might
            will would shall yes sure well also too even just very quite rather still yet about around after before during while because
            since until though although however then else each any some other another such same own via per one ones people person water
            drink drinks drinking drank drunk get gets getting make makes making let lets like as if so
            """,
        negation: "not|no|t|never|nothing|none|neither|nor|cannot",
        marks: ["more|extra", "less|fewer", "better", "worse",
                "always|all|every*|completely|totally|fully|entirely|only|perfectly", "most|mostly", "enough", "much|many|lot|lots", "double", "without"],
        neutral: "better not",
        than: "than",
        careful: """
            can|may|might|could|some|sometimes|often|few|trial*|stud*|analysis|according|estimate|usually|most|possible|promise|know|maybe|depends
            """,
        nuance: "part|rare|rarely|especially",
        effects: """
            help*|improv*|boost*|cur*|heal*|prevent*|protect*|reduc*|lower*|increas*|caus*|stop*|block*|burn*|clean*|flush*|remov*|replac*|avoid*\
            |wors*
            """,
        yes: "it can|yes|sure|of course|absolutely", no: "no|nope|not at all|not really",
        person: """
            you|your|yours|yourself|today|tonight|right now|enough for|that is enough|that's enough|almost there|keep it up|well done|good job\
            |great job|on track
            """,
        impersonal: "if you|when you|what you|as you|how much you|you can|can you|you may need|your doctor|your midwife|your usual pace")

    private static let french = Words(
        functions: """
            fois quantité préférence les des une aux ces ses son mes nos leur leurs elle elles ils eux lui cela ceci celle celui ceux qui
            que quoi dont quand comme aussi mais donc car puis est sont était être été sera serait ont avait avoir ait peut peuvent pouvoir
            pourrait doit fait font faire faut entre avec chez dans par pour sur sous vers dès depuis pendant après avant selon ainsi alors
            encore déjà très bien même mêmes surtout plutôt parfois souvent autre autres certain certaine certains certaines quelque
            quelques chaque tel telle leur cette cet non oui personne personnes chose eau eaux boire bois boit boivent buvez buvant bue bus
            boisson boissons jus rend rendre permet car lorsque puisque quel quelle quels quelles tant peu
            """,
        negation: "pas|jamais|rien|aucun|aucune|personne ne|ni|nul|nulle",
        marks: ["plus|davantage", "moins", "mieux|meilleur*", "pire",
                "toujours|tout|tous|toute|toutes|complètement|totalement|entièrement|parfaitement|seulement|seul|seuls", "plupart",
                "assez|suffi*", "beaucoup|trop", "autant", "sans"],
        neutral: "tout comme|tout de même|mieux vaut|vaut mieux|tout à la fois",
        than: "que|qu",
        careful: """
            peut|peuvent|pourrait|possible|certain*|quelques|parfois|souvent|essai|essais|étude|études|analyse|selon|estimation|plupart|promettre\
            |sait|dépend*|prouve*|repère*
            """,
        nuance: "surtout|rare|rares|rarement",
        effects: """
            aid*|amélior*|stimul*|soign*|guéri*|évit*|protèg*|protég*|rédui*|baiss*|augment*|caus*|provoqu*|empêch*|bloqu*|brûl*|nettoi*|remplac*\
            |favoris*|renforc*
            """,
        yes: "c'est possible|oui|bien sûr|tout à fait|absolument", no: "non|pas du tout|pas vraiment|pas tout à fait",
        person: """
            vous|votre|vos|tu|toi|ton|ta|tes|aujourd'hui|ce soir|en ce moment|maintenant|c'est assez|c'est suffisant|ça suffit|encore un\
            |c'est gagné|bravo|félicitations|continuez|il manque|il reste|presque|bien joué|beau travail
            """,
        impersonal: """
            si vous vous|quand vous vous|si vous|quand vous|lorsque vous|dès que vous|que vous notez|vous pouvez|pouvez vous|votre médecin\
            |votre sage femme|peut vous conseiller|votre rythme|vos besoins peuvent augmenter|votre rythme habituel|pesez vous|vous le choisissez
            """)

    private static let german = Words(
        functions: """
            menge bestimmte der die das den dem des ein eine einen einem einer eines und oder aber denn weil wenn als wie auch noch nur
            schon sehr gut mal man sich sie ihr ihre ihren ihm ihn ist sind war waren sein wird werden hat haben hatte kann können könnte
            darf muss soll sollte mag macht machen gibt geben mit von vom zum zur bei beim für auf aus nach vor über unter durch gegen ohne
            bis seit während also dann doch eher etwa sogar etwas andere anderen anderer jeder jede jeden dieser diese dieses ja mensch
            menschen person wasser trinken trinkt trinkst trink trinke getränk getränke getränken getrunken manche manchen mancher beide
            ruhig
            """,
        negation: "nicht|nein|kein*|nie|niemals|nichts|niemand|weder",
        marks: ["mehr", "weniger", "besser", "schlechter", "immer|alle|alles|völlig|ganz|vollständig|allein|sogar",
                "meisten|meist", "genug|ausreich*|reicht", "viel|viele", "doppelt*", "ohne"],
        neutral: "vor allem|besser nicht",
        than: "als",
        careful: "kann|können|könnte|manche*|manchmal|oft|einige*|studie*|auswertung|laut|schätzung|meisten|womöglich|weiß|möglich",
        nuance: "nur|selten|besonders",
        effects: "hilf*|helf*|verbesser*|stärk*|heil*|verhinder*|schütz*|senk*|erhöh*|verursach*|stopp*|blockier*|verbrenn*|reinig*|ersetz*|förder*",
        yes: "bei manchen Erwachsenen ja|für die meisten gesunden Menschen ja|ja|klar|natürlich|genau", no: "nein|gar nicht|überhaupt nicht",
        person: "du|dich|dir|dein|deine|deinen|deinem|deiner|heute|gerade jetzt|gut versorgt|fast geschafft|weiter so|gut gemacht|genug getrunken",
        impersonal: """
            du brauchst womöglich|brauchst du womöglich|kann dich beraten|wenn du|falls du|was du|ob du|du kannst|kannst du|dein Arzt|deine Ärztin\
            |deinen Arzt|deine Hebamme|deinem gewohnten Rhythmus|deinem Rhythmus
            """)

    private static let spanish = Words(
        functions: """
            los las del una uno unos unas que preferencia quien cual cuando como donde porque pero para por con sin sobre entre desde hasta
            según también tampoco muy más ese esa eso este esta esto estos estas ser son fue era están estar hay hacer hace hacen puede
            pueden poder podría tiene tienen tener así aun aunque pues luego antes después durante mientras otro otra otros otras algún
            alguna algunos algunas cada mismo misma sus les ella ellos ellas sí persona personas agua beber bebe bebes beba bebida bebidas
            bebido tomar toma bien
            """,
        negation: "no|nunca|nada|nadie|ningún|ninguno|ninguna|tampoco|ni",
        marks: ["más", "menos", "mejor", "peor", "siempre|todo|toda|todos|todas|completamente|totalmente|solo",
                "mayoría", "bastante|suficiente*|basta", "mucho|mucha|muchos|muchas|demasiad*", "sin"],
        neutral: "mejor si|mejor no|sobre todo",
        than: "que",
        careful: "puede|pueden|podría|algunos|algunas|a veces|a menudo|ensayo*|estudio*|análisis|según|estimación|mayoría|sabe|posible",
        nuance: "sobre todo|raro",
        effects: "ayud*|mejora*|cura*|evita*|previen*|proteg*|reduc*|baja*|aument*|caus*|provoc*|impid*|bloque*|quema*|limpia*|reempla*|favorec*",
        yes: "puede hacerlo|sí|claro|por supuesto", no: "no|para nada|en absoluto",
        person: """
            tú|tu|tus|ti|usted|has|estás|tienes|necesitas|vas|eres|llevas|bebes|hoy|ahora mismo|ya casi|casi lo|sigue así|bien hecho|buen trabajo\
            |falta poco|te falta
            """,
        impersonal: "si tienes|cuando tienes|si te|cuando te|puedes necesitar|tu médico|tu médica|tu matrona|tu ritmo habitual|tu ritmo")

    private static let italian = Words(
        functions: """
            gli del dello della dei degli delle nel nella nei nelle sul sulla dal dalla dai dalle alla allo alle agli col con per tra fra
            una uno che chi cui come quando dove perché anche ancora però quindi poi così molto bene essere sono era stato stata può possono
            potrebbe potere avere hanno aver fare fanno fatto questo questa questi queste quello quella quelle quelli altro altra altri
            altre alcuni alcune alcuna ogni stesso stessa suo sua suoi loro lei lui sì persona persone acqua bere beve bevi beva bevanda
            bevande bevuto prima dopo durante secondo circa pure preferenza
            """,
        negation: "non|no|mai|nulla|niente|nessun*|né|neanche",
        marks: ["più", "meno", "meglio|migliore", "peggio", "sempre|tutto|tutta|tutti|tutte|completamente|totalmente|solo",
                "maggior|maggioranza", "abbastanza|sufficiente*|basta", "molto|molta|tanto|troppo|troppa", "senza"],
        neutral: "meglio se|meglio non|soprattutto",
        than: "che|dell|del|della|di|dei",
        careful: "può|possono|potrebbe|alcuni|alcune|a volte|spesso|studio|studi|analisi|secondo|stima|maggior|sa|possibile",
        nuance: "soprattutto|raro",
        effects: """
            aiut*|miglior*|cura*|guari*|evita*|previen*|protegg*|riduc*|abbass*|aument*|caus*|provoc*|impedi*|blocc*|bruci*|pulisc*|sostitui*\
            |favori*
            """,
        yes: "può succedere|sì|certo|certamente|assolutamente", no: "no|per niente|affatto",
        person: "tu|tuo|tua|tuoi|tue|ti|hai|sei|stai|devi|vai|oggi|adesso|ci sei|quasi|continua così|ben fatto|bravo|brava|manca poco|ti manca",
        impersonal: "se hai|quando hai|se ti|quando ti|il tuo medico|la tua ostetrica|tuo ritmo abituale|tuo ritmo")

    private static let dutch = Words(
        functions: """
            het een van voor met bij aan uit over naar tot door dan dat die dit deze als wie wat waar wanneer hoe want maar ook nog wel dus
            toch zeer heel goed zijn was waren wordt worden heeft hebben had kan kunnen kon mag moet zal zou doet doen gaat gaan geeft geven
            ander andere sommige elke elk ieder zelf hun hen zij iets men mens mensen persoon persoon water drinken drinkt drink drinkend
            drank drankje drankjes gedronken hoort net liefst tijdens sinds omdat hierbij erbij
            """,
        negation: "niet|nee|geen|nooit|niets|niemand|noch",
        marks: ["meer", "minder", "beter", "slechter", "altijd|alle|alles|helemaal|volledig|alleen|iedereen", "meeste|meestal",
                "genoeg|voldoende", "veel|vele", "dubbel*", "zonder"],
        neutral: "liever niet",
        than: "dan",
        careful: "kan|kunnen|sommige|soms|vaak|onderzoek*|studie*|analyse|volgens|schatting|meeste|weten|misschien|mogelijk",
        nuance: "vooral|zeldzaam",
        effects: """
            help*|verbeter*|genees*|geneest|voorkom*|bescherm*|verlaag*|verlag*|verhoog*|verhog*|veroorza*|stop*|blokkeer*|verbrand*|reinig*\
            |vervang*|bevorder*
            """,
        yes: "bij sommige volwassenen wel|voor de meeste gezonde mensen wel|ja|zeker|natuurlijk", no: "nee|helemaal niet",
        person: "je|jij|jou|jouw|u|uw|jezelf|vandaag|nu even|bijna|ga zo door|goed bezig|goed gedaan|nog een klein",
        impersonal: """
            als je|wat je|wanneer je|of je|je kunt|kun je|je arts|je huisarts|je verloskundige|je normale tempo|je misschien|je hebt misschien
            """)

    private static let portuguese = Words(
        functions: """
            dos das uma umas uns que quem qual quando como onde porque mas para por com sem sobre entre desde até segundo também muito esse
            essa isso este esta isto ser são foi era está estar estão fazer faz fazem pode podem poder poderia tem têm ter assim embora pois
            depois antes durante enquanto outro outra outros outras algum alguma alguns algumas cada mesmo mesma seus suas ela eles elas sim
            pessoa pessoas água beber bebe beba bebeu bebida bebidas tomar toma bem seja dela dele pela pelo preferência
            """,
        negation: "não|nunca|nada|ninguém|nenhum|nenhuma|nem",
        marks: ["mais", "menos", "melhor", "pior", "sempre|tudo|todo|toda|todos|todas|completamente|totalmente|só",
                "maioria", "bastante|suficiente*|basta", "muito|muita|muitos|muitas|demais", "sem"],
        neutral: "melhor se|melhor não|sobretudo",
        than: "que",
        careful: "pode|podem|poderia|alguns|algumas|às vezes|muitas vezes|estudo*|análise|segundo|estimativa|maioria|sabe|possível",
        nuance: "sobretudo|raro",
        effects: "ajud*|melhor*|cura*|evita*|previn*|proteg*|reduz*|baixa*|aument*|caus*|provoc*|imped*|bloque*|queima*|limpa*|substitu*|favorec*",
        yes: "pode atrapalhar|sim|claro|com certeza", no: "não|de jeito nenhum",
        person: """
            você|vocês|tu|te|ti|teu|tua|teus|tuas|seu|sua|hoje|agora mesmo|falta só|falta pouco|quase|continue assim|muito bem|parabéns\
            |bom trabalho
            """,
        impersonal: "se você|quando você|o que você|você pode precisar|seu médico|sua médica|sua parteira|seu ritmo habitual|seu ritmo")

    private static let japanese = Words(
        functions: "場合 必要 一日 飲み物 飲物 飲料 水分 飲む 飲み 飲ん 飲め 水 日 人 方 事 時 中 私 出来 言",
        negation: "ません|でない|がない|はない|もない|らない|いいえ|ではなく|ずに|ず、|なし",
        marks: ["もっと|より多|さらに", "少な|控えめ|減ら", "よりよ|より良", "悪い", "いつでも|常に|必ず|すべて|全部|完全|絶対|だけ",
                "多くにとって|ほとんど", "十分|足り", "たくさん|多く|多め"],
        neutral: "少ないもの",
        than: "より",
        careful: "ことがあ|よっては|試験|研究|分析|推定|報告|多くにとって|目安|場合|でしょう",
        nuance: "まれ|特に",
        effects: "助け|改善|治|防|守|下げ|上げ|増や|引き起こ|止め|燃や|代わり|促",
        yes: "はい|ええ|もちろん", no: "いいえ|いや",
        person: "あなた|今日|飲めてい|飲めました|飲みました|飲んでいます|足りてい|あと少し|順調|達成|目標|がんばって|頑張って|その調子|よくできました",
        impersonal: "")

    private static let chinese = Words(
        functions: "喝水 饮水 一天 每天 可以 可能 的话 的 了 是 也 都 就 和 在 有 对 很 会 能 要 吗 呢 吧 把 被 与 及 或 而 且 但 虽然 因为 所以 如果 还 更 最 比 这 那 它 们 个 一 些 喝 水 饮品 饮",
        negation: "不|没|无|别|未必",
        marks: ["更多|多喝|较多|多于", "更少|少喝|较少|差", "更好|最好", "更差", "永远|总是|全部|完全|肯定|所有|一定|只|绝对", "大多数|大部分", "够|足", "很多|太多|太快"],
        neutral: "最好|不错",
        than: "比",
        careful: "可能|一些|有时|通常|研究|试验|分析|估算|报告|大多数|因人",
        nuance: "少见|尤其",
        effects: "帮助|改善|治|预防|保护|降低|提高|增加|导致|引起|阻止|燃烧|清除|代替|促进",
        yes: "是的|是|对|当然|算|会|能|可以", no: "不|不是|不会|不算|不能|没有",
        person: "你|您|今天|够了|快到了|达标|目标|差一点|继续保持|做得好|真棒|加油",
        impersonal: "如果你|当你|你可能需要更多|你的医生|你记录")
}

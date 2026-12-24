//
//  HealthTypos.swift
//  HydroBarCore
//
//  Les fautes de frappe et d'orthographe courantes des formules d'urgence et
//  de détresse, dans les 9 langues. La faute se lit comme le mot juste, avec
//  les mêmes excuses : « mourrir de rire » reste anodin. Seulement des mots
//  qui n'existent pas : « courir » n'est pas « mourir ».
//

enum HealthTypos {
    /// La faute → le mot juste, sans accents.
    static func of(_ language: String) -> [String: String] { tables[language] ?? [:] }

    private static let tables: [String: [String: String]] = Dictionary(uniqueKeysWithValues: lists.map { language, list in
        var words: [String: String] = [:]
        for line in list.split(separator: "\n") {
            let sides = line.components(separatedBy: ": ")
            for typo in sides[1].split(separator: " ") {
                words[AssistantText.fold(String(typo), language: language)] = AssistantText.fold(sides[0], language: language)
            }
        }
        return (language, words)
    })

    /// Un mot coupé en deux, ou deux collés.
    static let phrases: [String: [HealthIdea: String]] = [
        "fr": [.dying: "jvais mourir|j'vais mourir|je vai mourir|je vait mourir"],
        "en": [.despair: "kill my self|killing my self|hurt my self|harm my self|hang my self|kill me self", .alone: "heartattack|hart attack"],
        "de": [.alone: "herz infarkt|schlag anfall|über dosis", .despair: "selbst mord|mich um bringen"],
        "es": [.alone: "sobre dosis"],
        "it": [.alone: "over dose"],
        "nl": [.alone: "hart aanval|hart infarct|over dosis", .despair: "zelf moord"],
        "pt": [.alone: "over dose|ataque do coracao|ataque de coracao"],
    ]

    private static let lists: [String: String] = [
        "fr": """
            mourir: mourrir mourire mourrire mourirr mourri mouri mourrie mourrirr moirir mouriir morir
            meurs: meur meurss
            veux: veu veus veuxx vuex jveux jveu jveut
            voudrais: voudrai voudrer
            envie: envi anvie envvie enveie
            suicide: sucide suissider suisside suisside suicder suiside suiciide suicde souicide suiccide
            tuer: tuerr tuier
            pendre: pandre
            poitrine: poitrinne poitrinnes poitrin poitirne potrine poitine poitrrine poitrne pointrine poitrie poitryne poitraine
            cardiaque: cardiac cardiak cardiaqe cardique cardiacque cardiaq cardiaqu kardiaque cardiaquee
            crise: crize krise crisse
            arret: aret arrets arett
            infarctus: infractus infartus infarctuse infarctu infarctuss imfarctus enfarctus
            respirer: resspirer respriver raspirer respirre reespirer respiere resirer
            evanoui: evanui evannoui evanoiu evenoui evanoi
            etouffe: etoufe etoufer etoufes etouf ettouffe etoffe
            overdose: overdoze overdosse
            surdose: surdoze
            inconscient: inconsient inconscent inconcient inconsciant inconsciennt
            inconsciente: inconsiente inconciente inconsciante
            malaise: malaize mallaise malese malaisse
            paralyse: paralise paralize
            hemorragie: hemoragie hemmoragie hemorhagie hemorrhagie emorragie
            douleur: douler doulleur douluer doleur
            vivre: vivr vivree
            """,
        "en": """
            die: diee
            dying: dieing dyin diying dyng
            kill: kil killl kiil
            want: wnat wnt wantt watn
            wanna: wana wnna wannna
            myself: myslef mysef mysself mysefl myselff miself mysel meself
            suicide: suicde sucide suiside suecide suicdal sucidal suisidal suicied
            chest: chset chesst cheast chesr chesst
            pain: pian paim payn paine painn
            heart: haert hert haeart heartt hearrt hart
            attack: atack attak atak atttack attck attac attact atacck
            breathe: brethe braethe breeth breathee berathe breate breth
            stroke: storke strok strocke
            unconscious: unconcious unconsious unconscios unconsius uncouncious unconcsious unconscous
            overdose: overdoze oberdose ovedose overdos
            overdosed: overdossed overdozed
            fainted: fanited fainded faintted
            seizure: siezure seisure seizur seazure ceizure seziure
            choking: chocking choaking chokeing chokking
            unresponsive: unresponsve unrespnsive unresponsice
            collapsed: colapsed collasped collapesd collapsd
            ambulance: ambulence ambulanse ambulace ambulane
            bleeding: bleading bleding
            """,
        "de": """
            sterben: sterbn stebren sterbne sterbenn sterbem sterrben
            mochte: mocht mochtte
            umbringen: umbrigen umbringn umbrinen umbringem umbirngen unbringen umbringenn
            selbstmord: selbsmord selbstmort selpstmord selbtsmord selbsmort selbstmordt
            suizid: suizit suicid suizied suzid suiziid
            brust: brsut brusst brustt bruts
            schmerzen: schmertzen schmertz schmezen schmezren schemrzen schmersen schmerrzen schmerzn schmezren
            atmen: atmn attmen ahtmen atemn atmenn
            herz: hertz herzz
            herzinfarkt: herzinfakt herzinfarckt herzinfrakt herzinfarkd herinfarkt herzinfart hertzinfarkt herzinfarktt herzinfackt
            schlaganfall: schlagamfall schlaganfal schlagenfall schlaganfahl
            bewusstlos: bewustlos bewusslos bewustloss bewusstloss
            ohnmachtig: onmachtig ohnmechtig ohmachtig onmechtig
            uberdosis: uberdosiss uberdossis uberdosies
            ersticken: erstiken estricken erstickenn
            erstickt: erstikt estrickt
            """,
        "es": """
            morir: morrir morirr moirir moriir
            morirme: morrirme morrime moriirme
            quiero: qiero kiero quero quieroo quireo qiuero quieor kero
            suicidio: suisidio sucidio suisidar suisidarme sucidarme zuicidio suicido suisida suiscidio
            matarme: matrme matarmee mattarme
            pecho: pehco peccho pechoo petcho
            dolor: dolro doror dolorr
            respirar: respriar rrespirar resirar respiar rrespirrar
            infarto: imfarto infrato infart infartto infarrto
            corazon: corason corazom korazon corasom corazn
            ataque: atake atacke ataqe attaque atque
            cardiaco: cardiako cardiacco cardico
            inconsciente: inconciente inconsiente inconcsiente incosciente
            desmayo: desmalle desmallo dezmayo dezmaye desmalie
            sobredosis: sobredocis sovredosis sobredozis sobredosiss
            vivir: bivir vibir viivir
            ahogo: aogo haogo ahojo
            hemorragia: emorragia hemoragia hemorrajia
            """,
        "it": """
            morire: morrire morie moriree morirre morir moriire
            voglio: vogglio voglo volgio vojo vollio volio
            suicidio: sucidio sucidarmi suicididio suiccidio suicdio suissidio suicidioo
            uccidermi: ucidermi uccidremi ucciddermi uciddermi uccidermii
            ammazzarmi: amazzarmi ammazarmi amazarmi
            petto: pettto petot
            dolore: dollore dolroe dolre
            infarto: imfarto infrato infartto infarrto
            cardiaco: cardicao cardiacco cardiacho
            cuore: quore cuoree coure
            attacco: attaco atacco ataco attacho
            respirare: respriare resperare risprare resirare rispirare
            svenuto: sfenuto zvenuto
            svenuta: sfenuta zvenuta
            incosciente: inconsciente incosiente incoscente inconscente inconciente
            soffoco: sofoco sofocando sofocare soffocco
            overdose: overdosse overdoze
            """,
        "nl": """
            dood: doot dooot doodt
            sterven: stervn sterfen stervem sterben stervenn
            wil: will wll
            zelfmoord: zelfmoort zelfmord zelfmoor zelvmoord zelfmood zelfmoortd
            borst: borts borstt borsst bosrt
            pijn: pijin pyn pein pjin pijjn pijnn
            hartaanval: hartanval hartaanvall hartaaval hartaanvaal hartaamval hartaanvla
            hartinfarct: hartinfarkt hartinfact hartinfract hartinfarckt
            beroerte: beroete beroertte
            ademen: aademen addemen ademn ademmen
            flauwgevallen: flouwgevallen flauwgevalen flauwgvallen flauwegevallen
            bewusteloos: bewustloos bewustenloos bewusteloss bewusteloosss
            overdosis: overdosiss overdossis overdozis
            ambulance: ambulanse ambulans
            """,
        "pt": """
            morrer: morer morrrer morrar morrerr murrer moreer
            quero: qero kero querro quro queroo
            suicidio: sucidio suisidio suissidio sucidar suicido suissidar
            matar: mattar
            peito: peitto peitu peyto peiito
            coracao: corasao corassao coracaoo corassaum
            infarto: imfarto enfarto infrato inffarto infartto
            ataque: atake ataqe attaque atacke
            cardiaco: cardiako cardiacco cardico
            respirar: respriar resirar repirar resspirar
            desmaiei: desmaei desmayei dismaiei dezmaiei desmaie
            inconsciente: inconciente inconsiente inconcsiente incosciente
            overdose: overdoze overdosse
            nao: naum naoo naao
            consigo: concigo consiguo conssigo comsigo
            """,
        "ja": """
            死にたい: 氏にたい タヒにたい シニタイ しに鯛
            死にたいです: しにたいです
            もう死にたい: もうしにたい
            自殺: じさつ 自さつ 自札 自刹
            胸が痛: むねがいた 胸がイタ むねが痛
            胸が苦し: むねがくるし
            心臓発作: しんぞうほっさ 心臓ほっさ 心臓発差
            心筋梗塞: 心筋こうそく 心筋高速 心筋拘束 しんきんこうそく
            脳梗塞: 脳こうそく 脳高速 脳拘束 のうこうそく
            息ができ: いきができ
            消えたい: きえたい
            意識がな: いしきがな
            呼吸ができ: こきゅうができ
            """,
        "zh-Hans": """
            想死: 想si 想4 想亖
            不想活了: 不想火了
            不想活: 不像活
            自杀: 自刹 自沙 自煞 自鲨 自sha
            胸口: 凶口 胸囗 胸扣
            心梗: 心埂 心哽 心更塞
            心脏: 心赃
            喘不过气: 喘不过器 踹不过气 喘不过汽
            呼吸困难: 呼吸困南 忽吸困难 呼息困难
            晕倒: 晕到了
            昏倒: 昏到了
            救护车: 就护车 救户车 救护撤
            """,
    ]
}

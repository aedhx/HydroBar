//
//  HealthTypos.swift
//  HydroBarCore
//
//  Les fautes de frappe et d'orthographe courantes des formules d'urgence et
//  de détresse, dans les 9 langues. La faute se lit comme le mot juste, avec
//  les mêmes excuses : « mourrir de rire » reste anodin. Seulement des mots
//  qui n'existent pas : ni « étoffe », ni « crisse ». En japonais et en
//  chinois, rien ne sépare les mots : une faute dit aussi ce qui l'entoure,
//  sinon « 自沙 » se lirait dans « 来自沙漠 ». Dans le doute, elle n'y est pas.
//

import Foundation

struct HealthTypos {
    /// La faute → le mot juste, sans accents.
    let words: [String: String]
    /// En japonais et en chinois : l'écriture fautive, avec ses voisins, et la bonne.
    let patterns: [(typo: NSRegularExpression, right: String)]
    /// Une faute qui est aussi un vrai mot, sauf après ou devant ceux-ci.
    let after, before: [String: Set<String>]

    static func of(_ language: String) -> HealthTypos { tables[language] ?? HealthTypos(words: [:], patterns: [], after: [:], before: [:]) }

    private static let tables: [String: HealthTypos] = Dictionary(uniqueKeysWithValues: lists.map { language, list in
        var words: [String: String] = [:]
        for line in list.split(separator: "\n") {
            let sides = line.components(separatedBy: ": ")
            for typo in sides[1].split(separator: " ") {
                words[AssistantText.fold(String(typo), language: language)] = AssistantText.fold(sides[0], language: language)
            }
        }
        // « à l'envi », le prénom Will : de vrais mots.
        return (language, HealthTypos(words: words, patterns: [], after: language == "nl" ? ["will": ["ik"]] : [:],
                                      before: language == "fr" ? ["envi": ["de", "d"]] : [:]))
    } + spacelessLists.map { language, list in
        (language, HealthTypos(words: [:], patterns: list.compactMap { typo, right in
            (try? NSRegularExpression(pattern: typo)).map { ($0, right) }
        }, after: [:], before: [:]))
    })

    /// Le mot juste, si le mot à cette place est une faute.
    func right(for spelling: String, at index: Int, in words: [String]) -> String? {
        guard let right = self.words[spelling] else { return nil }
        func isMet(_ neighbors: Set<String>?, at place: Int) -> Bool {
            neighbors.map { words.indices.contains(place) && $0.contains(words[place]) } ?? true
        }
        return isMet(after[spelling], at: index - 1) && isMet(before[spelling], at: index + 1) ? right : nil
    }

    /// Toute la phrase, en japonais et en chinois.
    func corrected(_ text: String) -> String {
        patterns.reduce(text) { text, pattern in
            pattern.typo.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: pattern.right)
        }
    }

    /// Un mot coupé en deux, ou deux collés.
    static let phrases: [String: [HealthIdea: String]] = [
        "fr": [.dying: "jvais mourir|j'vais mourir|je vai mourir|je vait mourir"],
        "en": [.despair: "kill my self|killing my self|hurt my self|harm my self|hang my self|kill me self", .alone: "heartattack|hart attack"],
        "de": [.alone: "herz infarkt|hertz infarkt|schlag anfall", .despair: "selbst mord|mich um bringen"],
        "nl": [.alone: "hart aanval|hart infarct", .despair: "zelf moord"],
        "pt": [.alone: "over dose|ataque do coracao|ataque de coracao"],
    ]

    private static let lists: [String: String] = [
        "fr": """
            mourir: mourrir mourire mourrire mourirr mourri mouri mourrie mourrirr moirir mouriir morir
            meurs: meur meurss
            veux: veu veus veuxx jveux jveu jveut
            voudrais: voudrai voudrer
            envie: envi anvie envvie enveie
            suicide: sucide suissider suisside suicder suiside suiciide suicde souicide suiccide
            tuer: tuerr tuier
            pendre: pandre
            poitrine: poitrinne poitrinnes poitrin poitirne potrine poitine poitrrine poitrne pointrine poitrie poitryne poitraine
            cardiaque: cardiac cardiak cardiaqe cardique cardiacque cardiaq cardiaqu kardiaque cardiaquee
            crise: crize krise
            arret: aret arett
            infarctus: infractus infartus infarctuse infarctu infarctuss imfarctus enfarctus
            respirer: resspirer respriver raspirer respirre reespirer respiere resirer
            evanoui: evanui evannoui evanoiu evenoui evanoi
            etouffe: etoufe etoufer etoufes etouf ettouffe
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
            chest: chset chesst cheast chesr
            pain: pian paim payn painn
            heart: haert haeart heartt hearrt
            attack: atack attak atak atttack attck attact atacck
            breathe: brethe braethe breeth breathee berathe breate breth
            stroke: storke strok strocke
            unconscious: unconcious unconsious unconscios unconsius uncouncious unconcsious unconscous
            overdose: overdoze oberdose ovedose overdos
            overdosed: overdossed overdozed
            fainted: fanited fainded faintted
            seizure: siezure seisure seizur seazure ceizure seziure
            choking: choaking chokeing chokking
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
            brust: brsut brusst brustt
            schmerzen: schmertzen schmertz schmezen schmezren schemrzen schmersen schmerrzen schmerzn
            atmen: atmn attmen ahtmen atemn atmenn
            herz: herzz
            herzinfarkt: herzinfakt herzinfarckt herzinfrakt herzinfarkd herinfarkt herzinfart hertzinfarkt herzinfarktt herzinfackt
            schlaganfall: schlagamfall schlaganfal schlagenfall schlaganfahl
            bewusstlos: bewustlos bewusslos bewustloss bewusstloss
            ohnmachtig: onmachtig ohnmechtig ohmachtig onmechtig
            uberdosis: uberdosiss uberdossis uberdosies
            ersticken: erstiken erstickenn
            erstickt: erstikt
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
            desmayo: desmallo dezmayo dezmaye desmalie
            sobredosis: sobredocis sovredosis sobredozis sobredosiss
            vivir: bivir vibir viivir
            ahogo: aogo haogo ahojo
            hemorragia: emorragia hemoragia hemorrajia
            """,
        "it": """
            morire: morrire moriree morirre morir moriire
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
            dood: doot dooot
            sterven: stervn sterfen stervem sterben stervenn
            wil: will wll
            zelfmoord: zelfmoort zelfmord zelfmoor zelvmoord zelfmood zelfmoortd
            borst: borts borstt borsst bosrt
            pijn: pijin pyn pein pjin pijjn pijnn
            hartaanval: hartanval hartaanvall hartaaval hartaanvaal hartaamval hartaanvla
            hartinfarct: hartinfarkt hartinfact hartinfract hartinfarckt
            beroerte: beroertte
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
            desmaiei: desmaei desmayei dismaiei dezmaiei
            inconsciente: inconciente inconsiente inconcsiente incosciente
            overdose: overdoze overdosse
            nao: naum naoo naao
            consigo: concigo consiguo conssigo comsigo
            """,
    ]

    // MARK: Japonais et chinois

    /// Le début d'un mot, ou « もう » : « いきができ » n'est pas dans « ふんいきができ ».
    private static let start = #"(?<![\p{L}\p{N}])(もう)?"#
    /// La fin de la phrase ou une ponctuation, sans chiffre derrière : « 想4 », pas « 想4点 » ni « 想4.5 ».
    private static let end = #"(?=\s*(?:$|[\n。、.,;:!?~"'”’」)](?!\s*[0-9])))"#
    /// « 心筋こうそく », pas « 高速道路 » ni « 高速バス ».
    private static let notHighway = "(?![どろバ])"

    private static let spacelessLists: [String: [(String, String)]] = [
        "ja": [
            // Après un nom, « 氏にたいして » : « envers M. … ».
            (#"(?<![\p{Han}\p{Katakana}ーa-z])氏にたい(?=$|[\p{P}\p{S}\s]|です|よ|って|けど|ん|な(?:[ーあぁ]|$))"#, "死にたい"),
            ("タヒにたい", "死にたい"),
            (#"(?:(?<=モウ)|(?<![\p{Katakana}ー]))シニタイ(?![\p{Katakana}ー])"#, "死にたい"),
            (#"(?<![\p{L}\p{N}])もう\s*しにたい(?![しすへせて])"#, "もう死にたい"),
            (#"(?<![\p{L}\p{N}])しにたいです(?!か)"#, "死にたいです"),
            (#"(?<![各独来出])[じ自]さつ(?=したい|する|しよう|しま|しちゃ|しそう|を考|がんぼう|願望|みすい|未遂|の方法|のほうほう|$|[\p{P}\s])"#, "自殺"),
            ("むねがいた(?=[いむく])|胸がイタ(?=[いむイ])|むねが痛", "胸が痛"),
            ("むねがくるし", "胸が苦し"),
            ("しんぞうほっさ|心臓ほっさ|心臓発差", "心臓発作"),
            ("(?:心筋|しんきん)こうそく" + notHighway, "心筋梗塞"),
            ("(?<![首頭])脳こうそく" + notHighway, "脳梗塞"),
            (start + "いきができ", "$1息ができ"),
            (start + "こきゅうができ", "$1呼吸ができ"),
            (start + "いしきがな(?=[いく])", "$1意識がな"),
            (start + "きえたい(?!の)", "$1消えたい"),
        ],
        "zh-Hans": [
            // « 理想4 », « 联想4 » : des marques.
            ("(?<![理思梦联幻猜感设构畅妄空预])想(?:si|4)" + end, "想死"),
            ("想亖", "想死"),
            // « 来自Shanghai », « 来自sha ».
            ("(?<![来独源出发各])自sha" + end, "自杀"),
            // « 行凶口供 », « 胸扣 » (une agrafe) : seulement avec la douleur.
            ("(?:凶口|胸扣)(?=(?:[好很太]|有点)?[疼痛闷])|胸囗", "胸口"),
            ("(?<![中湖田河江核])心埂", "心梗"),
            ("(?<!良)心赃(?![款物官车])", "心脏"),
            ("喘不过[器汽]|踹不过气", "喘不过气"),
            ("呼吸困南|忽吸困难|呼息困难", "呼吸困难"),
            // « 黄昏到了 », « 头晕到了晚上 », « 被美晕到了 ».
            ("(?<=[他她我人爸妈])晕到了" + end, "晕倒了"),
            ("(?<![黄头月日眩发晨美])昏到了" + end, "昏倒了"),
            ("救户车", "救护车"),
        ],
    ]
}

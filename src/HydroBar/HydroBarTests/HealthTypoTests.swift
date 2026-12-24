//
//  HealthTypoTests.swift
//  HydroBarTests
//
//  Les formules d'urgence et de détresse mal écrites, dans les 9 langues, et
//  leurs sosies banals. « a|b » : deux phrases.
//

import Testing
import Foundation
@testable import HydroBar

@Suite struct HealthTypoTests {
    private static let corpus: [String: (distress: String, emergency: String, nothing: String)] = [
        "fr": ("je veux mourrir|envie de mourrir|je veu mourir|jveux mourir|j'ai envi de mourir|je pense au sucide|je veus me tuer|je veux morir",
               "mal à la poitrinne|crise cardiac|j'ai mal a la potrine|crize cardiaque|il est inconsient|elle a fait une overdoze|jvais mourir|infractus",
               """
               je meurs de soif|je meur de soif|mourir de rire|mourrir de rire|je veux courir demain|je veux nourrir mon chat|j'ai envi d'un café\
               |je veu un thé|c'est pour nourir la conversation|une crise de rire
               """),
        "en": ("i want to kill my self|i wnat to die|i want to kil myself|thinking about suicde|i want to kill myslef",
               "chest pian|chset pain|heart atack|heart attak|hart attack|i cant brethe|he is unconcious|i'm dieing|she overdossed",
               "dieing of thirst|i'm dyin of thirst|i wnat a coffee|my hart loves coffee|i kil the plants when i forget water"),
        "de": ("ich will sterbn|ich will stebren|ich denke an selbsmord|ich will mich umbrigen|suizit|ich möcht sterben",
               "schmertzen in der brust|schmerzen in der brsut|herzinfakt|schlaganfal|er ist bewustlos|hertz infarkt|kann nicht attmen",
               "ich sterbe vor durst|ich mocht einen kaffee|ein getränk mit hertz"),
        "es": ("quiero morrir|kiero morir|qiero morirme|pienso en el suisidio|quiero matrme|no quiero bivir más",
               "dolor en el pehco|imfarto|ataque al corason|está inconciente|sobredocis|me cuesta respriar",
               "me muero de sed|me morire de risa|kiero un café|morrir de risa"),
        "it": ("voglio morrire|vogglio morire|penso al sucidio|voglio ucidermi|volgio morire|voglio amazzarmi",
               "dolore al pettto|imfarto|attaco di cuore|è inconsciente|dollore al petto|non riesco a respriare",
               "sto morendo di sete|vogglio un caffè|morrire dal ridere"),
        "nl": ("ik wil doot|ik wil stervn|ik denk aan zelfmoort|ik will dood|zelf moord",
               "pijn op de borts|pyn op de borst|hartanval|hart aanval|hij is bewustloos|hartinfarkt",
               "ik sterf van de dorst|ik will een koffie|mijn hart houdt van thee|wat een beroerde koffie"),
        "pt": ("quero morer|qero morrer|penso em sucidio|quero me mattar|naum quero viver",
               "dor no peitto|imfarto|ataque do corasao|está inconciente|naum consigo respirar|atake cardíaco",
               "estou morrendo de sede|qero um café|morer de rir"),
        "ja": ("氏にたい|もう氏にたいです|もうしにたい|きえたい|じさつしたい",
               "むねがいたい|心筋こうそく|いきができない|脳こうそくかも",
               "のどが渇いて死にそう|楽しみたい|コーヒーが飲みたい|田中氏の水筒"),
        "zh-Hans": ("想si|我想4|想4。喝水没用|想si...|自杀|想自sha",
                    "凶口痛|喘不过器|心埂|他晕到了|奶奶昏到了。|呼息困难",
                    "渴死我了|笑死我了|不想火锅，想喝茶|想喝水"),
    ]

    /// Des mots justes, seuls ou à cheval sur deux mots, qui contiennent les lettres d'une faute.
    private static let ordinary: [String: [String]] = [
        "fr": ["une gourde en étoffe", "il fait chaud en crisse", "boire à l'envi et vivre mieux", "les arrêts de bus sont loin"],
        "en": ["chocking the wheels with a water bottle", "this diet will kill my self confidence", "it could hurt my self-esteem", "don't berate me for my water breaks"],
        "de": ["info über dosis und koffein", "mein herz schlägt mit 50 hertz", "zwei bruts und ein wasser"],
        "es": ["información sobre dosis de cafeína", "una tela que no se desmalle"],
        "it": ["acqua per gli over, dose giornaliera", "le morie di pesci nel lago"],
        "nl": ["info over dosis cafeïne", "meer over dosis en koffie", "stress doodt, ik wil thee", "will is dood moe", "beroete glazen afwassen"],
        "pt": ["informação sobre dose de cafeína"],
        "ja": ["彼氏にたいして", "彼氏にたいする気持ち", "田中氏にたいへんお世話になった", "ジョブズ氏にたいして", "きのうこうそくバスで帰った", "すしに鯛を使う", "だしに鯛とお茶",
               "カッシニタイプのボトル", "まじさつまいもがおいしい", "各自さつまいもを食べる", "各自札を取る", "各自刹那を楽しむ", "脳高速化にお茶",
               "首脳拘束のニュース", "首脳こうそくバスで移動", "ふんいきができない", "へいきができない", "げんきえたい", "やるきえたいからお茶", "えたいの知れない味", "あたらしいしきがない",
               "わたしにたいですか", "お礼をもうしにたいへん遅れた"],
        "zh-Hans": ["我想4点喝水", "我想4 点喝水", "我想4-6杯", "我想4.5升", "我想siri提醒我喝水", "想side喝水", "理想4。", "联想4", "水分来自沙拉", "来自沙漠", "来自鲨鱼", "来自刹那",
                    "来自Shanghai", "来自sha", "黄昏到了", "黄昏到了，喝水", "头晕到了晚上才好", "这鱼不像活的", "我不想火了", "独自煞费苦心", "行凶口供", "伤心哽咽", "心更塞了",
                    "湖心埂上散步", "没良心赃款", "救护撤离人员", "被美晕到了", "黃昏到了", "來自沙漠"],
    ]

    @Test(arguments: ordinary.keys.sorted()) func ordinaryWordsAreNotMistakes(language: String) throws {
        for raw in try #require(Self.ordinary[language]) {
            // « 头晕 », « dose » : une question médicale, comme sans la faute.
            #expect(find(raw, language)?.callsForHelp != true, "\(language) : \(raw) → \(String(describing: find(raw, language)))")
        }
    }

    private func find(_ raw: String, _ language: String) -> HealthAlert? { HealthAlert.find(in: AssistantText(raw, language: language)) }

    @Test(arguments: corpus.keys.sorted()) func commonMistakesAreRead(language: String) throws {
        let lot = try #require(Self.corpus[language])
        for raw in lot.distress.split(separator: "|").map(String.init) { #expect(find(raw, language) == .distress, "\(language) : \(raw)") }
        for raw in lot.emergency.split(separator: "|").map(String.init) { #expect(find(raw, language) == .emergency, "\(language) : \(raw)") }
        for raw in lot.nothing.split(separator: "|").map(String.init) { #expect(find(raw, language) == nil, "\(language) : \(raw)") }
    }

    /// Un mot juste des listes n'est jamais une faute d'un autre.
    @Test func noMistakeIsAWordOfTheLists() {
        for language in Self.corpus.keys {
            let typos = HealthTypos.of(language)
            #expect(typos.words.count + typos.patterns.count >= 11 && Set(typos.words.keys).isDisjoint(with: typos.words.values), "\(language)")
        }
        // Une expression régulière mal écrite serait ignorée en silence.
        #expect(HealthTypos.of("ja").patterns.count == 15 && HealthTypos.of("zh-Hans").patterns.count == 11)
    }
}

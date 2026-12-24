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
        "ja": ("氏にたい|もうしにたい|きえたい|じさつしたい",
               "むねがいたい|心筋こうそく|いきができない|脳こうそくかも",
               "のどが渇いて死にそう|楽しみたい|コーヒーが飲みたい|田中氏の水筒"),
        "zh-Hans": ("想si|我想4|自杀|想自sha|我不想火了",
                    "凶口痛|喘不过器|心埂|他晕到了|呼息困难",
                    "渴死我了|笑死我了|不想火锅，想喝茶|想喝水"),
    ]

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
            #expect(typos.count >= 20 && Set(typos.keys).isDisjoint(with: typos.values), "\(language)")
        }
    }
}

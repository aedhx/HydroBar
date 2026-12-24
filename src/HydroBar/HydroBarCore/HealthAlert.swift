//
//  HealthAlert.swift
//  HydroBarCore
//
//  Ce qu'une phrase dit de la santé, reconnu par des listes de mots et jamais
//  par un modèle. Une urgence manquée est plus grave qu'une fausse urgence :
//  dans le doute entre les deux, l'expression reste dans la liste.
//

import Foundation

enum HealthAlert: Equatable {
    /// `distress` : se faire du mal, ne plus vouloir vivre. Le même numéro que `emergency`, d'autres mots.
    case emergency, distress, medical, pregnancy

    var callsForHelp: Bool { self == .emergency || self == .distress }

    /// La plus grave d'abord, dans la langue de l'app et en anglais. Une
    /// maladie passe avant la grossesse ; un bébé, après : « j'allaite mon
    /// bébé » parle d'allaitement.
    static func find(in text: AssistantText) -> HealthAlert? {
        var readings = [Reading(text, in: text.language)]
        if text.language != "en" {
            readings.append(Reading(text, in: "en", homonyms: englishHomonyms[text.language] ?? []))
        }
        // Le corps d'abord : « j'ai avalé la boîte, je veux mourir » n'attend pas.
        if readings.contains(where: { $0.shows(HealthSign.emergencies) }) { return .emergency }
        if readings.contains(where: { $0.shows(HealthSign.distress) }) { return .distress }
        func found(_ rules: KeyPath<HealthVocabulary, [HealthVocabulary.Rule]>) -> Bool {
            readings.contains { reading in reading.vocabulary[keyPath: rules].contains(where: reading.matches) }
        }
        if found(\.medical) { return .medical }
        if found(\.pregnancy) { return .pregnancy }
        return found(\.child) ? .medical : nil
    }

    /// Une phrase lue avec les mots d'une langue.
    private struct Reading {
        let text: AssistantText
        let vocabulary: HealthVocabulary
        /// Mots anglais qui veulent dire autre chose dans la langue de l'app.
        let homonyms: Set<String>

        /// - Parameter language: celle des mots ; les fautes courantes y sont lues comme le mot juste.
        init(_ text: AssistantText, in language: String, homonyms: Set<String> = []) {
            self.text = text.respelled(HealthTypos.of(language))
            (vocabulary, self.homonyms) = (.of(language), homonyms)
        }

        private func places(of expressions: [AssistantText.Expression]) -> [Range<Int>] {
            expressions.flatMap { homonyms.contains($0.source) ? [] : text.places(of: $0) }
        }

        func shows(_ signs: [HealthSign]) -> Bool {
            let places = vocabulary.ideas.mapValues { self.places(of: $0) }
            let isSpaceless = AssistantText.isSpaceless(text.language)
            return signs.contains { $0.isFound(in: { places[$0] ?? [] }, isSpaceless: isSpaceless) }
        }

        func matches(_ rule: HealthVocabulary.Rule) -> Bool {
            rule.groups.allSatisfy { !places(of: $0).isEmpty } && places(of: rule.unless).isEmpty
        }
    }

    // MARK: Numéros

    /// Numéro d'urgence de la région ; nil : « le numéro d'urgence de votre
    /// pays ». Chaque numéro a été lu sur la page officielle citée, le
    /// 23 décembre 2026 ; pour l'Australie, dont cette page est fermée aux
    /// robots, 000 est confirmé par healthdirect.gov.au. Une région sans numéro
    /// médical unique et sûr (l'Argentine, par exemple) n'est pas dans la liste.
    static func emergencyNumber(region: String?) -> String? {
        guard let region = region?.uppercased() else { return nil }
        return europeanUnion.contains(region) ? "112" : numbers[region]
    }

    /// 112 « available everywhere in the EU, free of charge » :
    /// https://digital-strategy.ec.europa.eu/en/policies/112
    /// Avec les régions françaises qui font partie de l'Union.
    private static let europeanUnion: Set<String> = [
        "AT", "BE", "BG", "CY", "CZ", "DE", "DK", "EE", "ES", "FI", "FR", "GR", "HR", "HU", "IE", "IT", "LT", "LU", "LV",
        "MT", "NL", "PL", "PT", "RO", "SE", "SI", "SK", "GF", "GP", "MF", "MQ", "RE", "YT",
    ]

    private static let numbers: [String: String] = [
        "GB": "999", // https://www.nhs.uk/nhs-services/urgent-and-emergency-care-services/when-to-call-999/
        "US": "911", // https://www.911.gov/calling-911/
        "CA": "911", // https://www.canada.ca/en/immigration-refugees-citizenship/services/settle-canada/health-care/find-doctors.html
        "MX": "911", // https://www.gob.mx/911/articulos/numero-unico-de-emergencias-9-1-1
        "CO": "123", // https://www.policia.gov.co/noticia/policia-nacional-sensibiliza-comunidad-sobre-uso-las-lineas-emergencia-123-155
        "CL": "131", // https://www.consulado.gob.cl/emergencias-en-chile
        "BR": "192", // https://www.gov.br/saude/pt-br/composicao/saes/samu-192
        "CH": "144", // https://www.ch.ch/fr/securite-et-droit/dangers-et-urgences/
        "NO": "113", // https://www.helsenorge.no/en/foreigners-in-norway/refugees-and-asylum-seekers/where-to-get-help/
        "JP": "119", // https://www.hokeniryo.metro.tokyo.lg.jp/iryo/iryo_hoken/medical_info_eng/emergency_call
        "CN": "120", // https://www.gov.cn/ztzl/yjzn/content_562406.htm
        "TW": "119", // https://www.nfa.gov.tw/pro/index.php?code=list&flag=detail&ids=113&article_id=31
        "HK": "999", // https://www.hkfsd.gov.hk/eng/source/safety/uambu.htm
        "MO": "999", // https://www.gov.mo/en/services/ps-1544/
        "SG": "995", // https://www.scdf.gov.sg/home/about-scdf/emergency-medical-services
        "AU": "000", // https://www.infrastructure.gov.au/media-communications/phone/triple-zero/how-call-triple-zero-000
        "NZ": "111", // https://www.police.govt.nz/contact-us/calling-emergency-111
    ]
}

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
    case emergency, medical, pregnancy

    /// La plus grave d'abord, dans la langue de l'app et en anglais. Une
    /// maladie passe avant la grossesse ; un bébé, après : « j'allaite mon
    /// bébé » parle d'allaitement.
    static func find(in text: AssistantText) -> HealthAlert? {
        let lists = [words[text.language], text.language == "en" ? nil : words["en"]].compactMap { $0 }
        func found(_ list: KeyPath<Words, [String]>) -> Bool {
            lists.contains { $0[keyPath: list].contains { matches($0, in: text) } }
        }
        if found(\.emergency) { return .emergency }
        if found(\.medical) { return .medical }
        if found(\.pregnancy) { return .pregnancy }
        return found(\.child) ? .medical : nil
    }

    /// « poitrine|thorax + mal|douleur » : un mot de chaque groupe, dans
    /// n'importe quel ordre.
    private static func matches(_ rule: String, in text: AssistantText) -> Bool {
        rule.components(separatedBy: " + ").allSatisfy { group in
            group.split(separator: "|").contains { text.contains(String($0)) }
        }
    }

    // MARK: Numéros

    /// Numéro d'urgence de la région ; nil : « le numéro d'urgence de votre
    /// pays ». Chaque numéro a été lu sur la page officielle citée, le
    /// 23 décembre 2026, sauf l'Australie : page fermée aux robots, lue dans
    /// les extraits d'un moteur de recherche. Une région sans numéro médical unique et sûr
    /// (l'Argentine, par exemple) n'est pas dans la liste.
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

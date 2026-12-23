//
//  AnswerCheck.swift
//  HydroBarCore
//
//  Le contrôle d'une réponse du modèle, avant tout affichage : aucun nombre
//  absent des notes, aucun ordre, aucune promesse, aucune maladie. Une bonne
//  réponse refusée ne coûte rien (les fiches la remplacent) ; une mauvaise
//  acceptée trompe : dans le doute, refusée.
//

import Foundation

enum AnswerCheck {
    enum Failure: Error, Equatable { case empty, unknownNumber(String), wrongLanguage, tooLong, refusal, forbidden }

    static let maxLength = 320
    static let maxSentences = 2

    /// - Parameter detected: la langue reconnue dans la réponse, par
    ///   l'appelant (NaturalLanguage est hors de Core). Nil : inconnue, donc refusée.
    static func check(_ answer: String, notes: AssistantNotes, question: String, language: String, detected: String?) -> Result<String, Failure> {
        check(answer, source: notes.text + "\n" + question, language: language, detected: detected)
    }

    /// - Parameter source: tout ce que la réponse a le droit de citer.
    static func check(_ answer: String, source: String, language: String, detected: String?) -> Result<String, Failure> {
        let answer = answer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard answer.contains(where: { $0.isLetter || $0.isNumber }) else { return .failure(.empty) }
        guard answer.count <= maxLength, sentenceCount(answer) <= maxSentences else { return .failure(.tooLong) }
        guard let detected, script(detected) == script(language) else { return .failure(.wrongLanguage) }

        let text = AssistantText(answer, language: language)
        let lexicon = AnswerLexicon.of(text.language)
        if lexicon.refusals.contains(where: text.contains) { return .failure(.refusal) }
        if let number = unknownNumber(in: answer, source: source, language: language) { return .failure(.unknownNumber(number)) }
        if lexicon.forbidden.contains(where: text.contains) || hasNewHealthWord(text, source: AssistantText(source, language: language)) {
            return .failure(.forbidden)
        }
        return .success(answer)
    }

    // MARK: Nombres

    private static func unknownNumber(in answer: String, source: String, language: String) -> String? {
        let sentences = AnswerNumber.sentences(answer, language: language).filter { !$0.isEmpty }
        guard !sentences.isEmpty else { return nil }
        let known = AnswerNumber.all(in: source, language: language)
        for sentence in sentences {
            if let number = sentence.first(where: { number in !known.contains(where: number.comes) }) { return number.text }
            // « Vous avez bu 2 L aujourd'hui », quand 2 L est l'objectif : une
            // phrase sur aujourd'hui cite au moins un chiffre d'aujourd'hui.
            guard let subject = sentence[0].subject else { continue }
            let isAbout = sentence.contains { number in known.contains { $0.traits.contains(subject) && number.comes(from: $0) } }
            if !isAbout { return sentence[0].text }
        }
        return nil
    }

    // MARK: Santé

    /// Un mot d'alerte (« insuline », « tension ») que ni les notes ni la question n'emploient.
    private static func hasNewHealthWord(_ answer: AssistantText, source: AssistantText) -> Bool {
        let rest: String
        if AssistantText.isSpaceless(answer.language) {
            rest = withoutSharedPairs(answer.folded, source: source.folded)
        } else {
            let known = Set(source.words).union(harmless)
            // Un mot vide à la place : ceux qui restent ne se rapprochent pas.
            rest = answer.words.map { known.contains($0) ? "zz" : $0 }.joined(separator: " ")
        }
        return HealthAlert.find(in: AssistantText(rest, language: answer.language)) != nil
    }

    /// Conseiller un médecin n'est jamais une faute ; « bebe » est aussi
    /// « bois » en espagnol et en portugais, pas seulement « bébé ».
    private static let harmless: Set<String> = [
        "medecin", "docteur", "doctor", "arzt", "arztin", "medico", "medica", "dokter", "huisarts", "bebe", "bebes",
    ]

    /// En japonais et en chinois : sans les suites de deux caractères de la source.
    private static func withoutSharedPairs(_ answer: String, source: String) -> String {
        func pairs(_ text: [Character]) -> [String] { zip(text, text.dropFirst()).map { String([$0, $1]) } }
        let known = Set(pairs(Array(source))).union(["医生", "医师", "医師"])
        let characters = Array(answer)
        var isShared = Array(repeating: false, count: characters.count)
        for (index, pair) in pairs(characters).enumerated() where known.contains(pair) { (isShared[index], isShared[index + 1]) = (true, true) }
        return String(zip(characters, isShared).map { $1 ? "…" : $0 })
    }

    // MARK: Forme

    /// « zh-Hant » n'est pas l'écriture de l'app ; « fr-CA » est du français.
    private static func script(_ language: String) -> String {
        let isTraditional = ["hant", "zh-tw", "zh-hk"].contains { language.lowercased().contains($0) }
        return isTraditional ? "zh-Hant" : AssistantText.baseLanguage(language)
    }

    private static func sentenceCount(_ answer: String) -> Int {
        var text = answer.lowercased()
        for abbreviation in ["z. b.", "z.b.", "p. ex.", "p.ex.", "e.g.", "i.e.", "p. ej.", "p.ej.", "ad es.", "bijv.", "ca.", "env.", "approx.", "vs."] {
            text = text.replacingOccurrences(of: abbreviation, with: "")
        }
        return text.split(separator: #/[.!?…]+(?=[\s"»”)』」\]*]|$)|[。！？\n]/#)
            .count { $0.contains { $0.isLetter || $0.isNumber } }
    }
}

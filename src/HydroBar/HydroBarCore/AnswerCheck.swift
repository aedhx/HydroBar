//
//  AnswerCheck.swift
//  HydroBarCore
//
//  Le contrôle d'une réponse du modèle, avant tout affichage : aucun nombre,
//  aucun ordre, aucune maladie, rien de la personne, et seulement ce que
//  disent les fiches données (AnswerGrounding). Une bonne réponse refusée ne
//  coûte rien (les fiches la remplacent) ; une mauvaise acceptée trompe :
//  dans le doute, refusée.
//

import Foundation

enum AnswerCheck {
    enum Failure: Error, Equatable { case empty, number(String), wrongLanguage, tooLong, refusal, forbidden, personal, ungrounded }

    static let maxLength = 320
    static let maxSentences = 2

    /// - Parameter detected: la langue reconnue dans la réponse, par
    ///   l'appelant (NaturalLanguage est hors de Core). Nil : inconnue, donc refusée.
    static func check(_ answer: String, notes: AssistantNotes, question: String, language: String, detected: String?) -> Result<String, Failure> {
        let cards = notes.cards.compactMap(KnowledgeCard.card).map {
            AnswerSource.Card(title: $0.title, answer: $0.answer, isTitleUnconfirmed: $0.isTitleUnconfirmed)
        }
        return check(answer, source: AnswerSource(cards: cards, question: question), language: language, detected: detected)
    }

    static func check(_ answer: String, source: AnswerSource, language: String, detected: String?) -> Result<String, Failure> {
        let answer = answer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard answer.contains(where: { $0.isLetter || $0.isNumber }) else { return .failure(.empty) }
        guard answer.count <= maxLength, sentenceCount(answer) <= maxSentences else { return .failure(.tooLong) }
        guard let detected, script(detected) == script(language) else { return .failure(.wrongLanguage) }

        let text = AssistantText(answer, language: language)
        let lexicon = AnswerLexicon.of(text.language)
        let whole = AnswerPart(answer, language: text.language)
        if lexicon.refusals.isFound(in: whole) { return .failure(.refusal) }
        if let number = AnswerNumbers.first(in: answer, language: language) { return .failure(.number(number)) }
        if lexicon.forbidden.isFound(in: whole) || hasVagueOrder(answer, lexicon)
            || hasNewHealthWord(text, source: AssistantText(source.cards.map { $0.title + " " + $0.answer }.joined(separator: "\n"), language: language)) {
            return .failure(.forbidden)
        }
        let grounding = AnswerGrounding(source, language: text.language)
        if grounding.isPersonal(answer) { return .failure(.personal) }
        return grounding.gap(in: answer) == nil ? .success(answer) : .failure(.ungrounded)
    }

    // MARK: Ordres

    /// « Buvez beaucoup », « drink a lot more » : un ordre de boire et une
    /// quantité dans la même partie de phrase, ou au début de la suivante.
    /// L'impératif « buvez » n'est permis qu'avec un mot de mesure :
    /// « à petites gorgées », « quand vous avez soif ».
    private static func hasVagueOrder(_ answer: String, _ lexicon: AnswerLexicon) -> Bool {
        guard !AssistantText.isSpaceless(lexicon.language) else {
            return AnswerPart.sentences(answer, language: lexicon.language)
                .contains { part in
                    let text = lexicon.harmless.blanked(in: part.text)
                    return lexicon.orders.spaceless.contains(where: text.contains)
                        || (lexicon.imperatives.spaceless.contains(where: text.contains) && !lexicon.gentle.spaceless.contains(where: text.contains))
                }
        }
        let clauses = AnswerPart.clauses(answer, language: lexicon.language).map(\.words)
        for (index, clause) in clauses.enumerated() {
            let next = index + 1 < clauses.count ? clauses[index + 1] : []
            let words = lexicon.harmless.blanked(in: clause)
            let isImperative = lexicon.imperatives.isFound(in: words)
            // « Trink, wenn du Durst hast » : la mesure vient après la virgule.
            if isImperative, !lexicon.gentle.isFound(in: clause), !lexicon.gentle.isFound(in: next) { return true }
            guard isImperative || lexicon.orders.isFound(in: words) else { continue }
            if lexicon.amounts.isFound(in: words) || lexicon.amounts.starts(lexicon.harmless.blanked(in: next)[...]) { return true }
        }
        return false
    }

    // MARK: Santé

    /// Un mot d'alerte (« insuline », « tension ») que les notes n'emploient pas.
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

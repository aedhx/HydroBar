//
//  AnswerGrounding.swift
//  HydroBarCore
//
//  Le contrôle par ce qui est permis : une réponse ne dit que ce que disent
//  les fiches données, dans le même sens et avec la même prudence, et jamais
//  rien de la personne, dont le modèle ne sait rien. Les listes interdites ne
//  suffisent pas : un modèle trouve toujours une autre tournure.
//

import Foundation

/// Ce que la réponse a le droit de reprendre.
struct AnswerSource {
    struct Card {
        let title, answer: String
        /// « L'alcool hydrate-t-il ? » : la réponse ne le confirme pas.
        var isTitleUnconfirmed = false
    }

    /// Les fiches données au modèle.
    var cards: [Card]
    var question = ""
}

struct AnswerGrounding {
    /// Ce qui éloigne une réponse des fiches.
    enum Gap: Equatable {
        case nothingFromCards, lead, unconfirmed, sense, comparison, certainty
        case newWords(Set<String>)
    }

    /// Un mot nouveau est toléré pour trois mots connus, deux au plus.
    static let maxNew = 2
    static let knownPerNew = 3
    /// En japonais et en chinois, des suites de deux caractères : un mot nouveau en change deux ou trois.
    static let maxNewPairs = 5
    static let knownPairsPerNew = 2

    private let lexicon: GroundingLexicon
    private let language: String
    private let facts: [Fact]
    /// « Oui » ou « non » au début de chaque fiche.
    private let leads: [GroundingLexicon.Lead?]
    private let question: Set<String>

    /// Une phrase d'une fiche ; le titre, une question, est joint à la première.
    private struct Fact {
        let part: AnswerPart
        let sense: GroundingLexicon.Sense
        let terms: Set<String>
        let card: Int
        /// Mots d'un titre que la fiche ne confirme pas.
        let unconfirmed: Set<String>
    }

    init(_ source: AnswerSource, language: String) {
        let language = AssistantText.baseLanguage(language)
        let lexicon = GroundingLexicon.of(language)
        (self.language, self.lexicon) = (language, lexicon)
        facts = source.cards.enumerated().flatMap { index, card in
            let title = AnswerPart(card.title, language: language)
            let body = lexicon.terms(AnswerPart(card.answer, language: language))
            let unconfirmed: Set<String> = card.isTitleUnconfirmed
                ? lexicon.terms(title).filter { !Self.isKnown($0, in: body, language) } : []
            return Self.statements(card.answer, language: language).enumerated().map { position, part in
                let part = position == 0 ? title + part : part
                return Fact(part: part, sense: lexicon.sense(part), terms: lexicon.terms(part), card: index, unconfirmed: unconfirmed)
            }
        }
        leads = source.cards.map { lexicon.lead($0.answer) }
        question = lexicon.terms(AnswerPart(source.question, language: language))
    }

    /// Vrai si la réponse affirme quelque chose sur la personne : ce qu'elle a bu, son état, son besoin.
    func isPersonal(_ answer: String) -> Bool {
        AnswerPart.sentences(answer, language: language).contains { part in
            guard !AssistantText.isSpaceless(language) else {
                let text = lexicon.impersonal.blanked(in: part.text)
                return lexicon.person.spaceless.contains(where: text.contains)
            }
            return lexicon.person.isFound(in: lexicon.impersonal.blanked(in: part.words))
        }
    }

    /// Nil si la réponse ne dit que ce que disent les fiches.
    func gap(in answer: String) -> Gap? {
        let whole = lexicon.terms(AnswerPart(answer, language: language))
        let known = facts.reduce(into: Set<String>()) { $0.formUnion($1.terms) }
        let fromCards = whole.filter { isKnown($0, in: known) }
        let new = whole.subtracting(fromCards).filter { !isKnown($0, in: question) }
        let isSpaceless = AssistantText.isSpaceless(language)
        if fromCards.isEmpty { return .nothingFromCards }
        if new.count > (isSpaceless ? Self.maxNewPairs : Self.maxNew)
            || new.count * (isSpaceless ? Self.knownPairsPerNew : Self.knownPerNew) > whole.count - new.count { return .newWords(new) }
        let effects = lexicon.effects.expressions.isEmpty ? new.filter { pair in lexicon.effects.spaceless.contains { pair.contains($0) } }
            : new.filter { lexicon.effects.isFound(in: [$0]) }
        if !effects.isEmpty { return .newWords(effects) }
        if !hasSameLead(answer, whole) { return .lead }
        return Self.statements(answer, language: language).lazy.compactMap(gap).first
    }

    /// « Oui » et « non » : comme la fiche dont parle la réponse.
    private func hasSameLead(_ answer: String, _ terms: Set<String>) -> Bool {
        guard let lead = lexicon.lead(answer) else { return true }
        let byCard = Dictionary(grouping: facts, by: \.card).mapValues { facts in
            shared(terms, facts.reduce(into: []) { $0.formUnion($1.terms) })
        }
        let best = byCard.values.max() ?? 0
        return leads.indices.contains { byCard[$0] == best && leads[$0] == lead }
    }

    /// Une phrase, face aux phrases de fiche les plus proches.
    private func gap(_ part: AnswerPart) -> Gap? {
        if facts.contains(where: { $0.part.text == part.text }) { return nil }
        let (sense, terms) = (lexicon.sense(part), lexicon.terms(part))
        let scores = facts.map { shared(terms, $0.terms) }
        guard let best = scores.max(), best > 0 else { return sense.marks.isEmpty ? nil : .sense }
        let closest = zip(facts, scores).filter { $1 == best }.map(\.0)
        if closest.contains(where: { shared(terms, $0.unconfirmed) > 0 }) { return .unconfirmed }

        // « Personne ne peut le promettre » ne permet pas « des essais promettent ».
        let affirmed = facts.reduce(into: Set<String>()) { $0.formUnion($1.terms.subtracting($1.sense.denied)) }
        if !sense.isNegative, terms.contains(where: { term in !isKnown(term, in: affirmed) && facts.contains { isKnown(term, in: $0.sense.denied) } }) {
            return .sense
        }

        // Même négation, sur le même mot ; ni « moins », ni « toujours », ni « tout » en plus.
        let alike = closest.filter { fact in
            guard fact.sense.isNegative == sense.isNegative else { return false }
            return !sense.isNegative || sense.denied.isEmpty || sense.denied.contains { isKnown($0, in: fact.sense.denied) }
        }
        guard !alike.isEmpty, sense.marks.isSubset(of: alike.reduce(into: []) { $0.formUnion($1.sense.marks) }) else { return .sense }
        // « Le lait mieux que l'eau » n'est pas « l'eau mieux que le lait ».
        if !sense.compared.isEmpty, !alike.contains(where: { fact in sense.compared.contains { isKnown($0, in: fact.sense.compared) } }) { return .comparison }
        // « Peut », « certains adultes », « un essai » : la prudence de la fiche reste.
        return !sense.isCareful && !sense.isNuanced && alike.allSatisfy(\.sense.isCareful) ? .certainty : nil
    }

    // MARK: Mots

    private func shared(_ terms: Set<String>, _ others: Set<String>) -> Int { terms.count { isKnown($0, in: others) } }

    private func isKnown(_ term: String, in others: Set<String>) -> Bool { Self.isKnown(term, in: others, language) }

    private static func isKnown(_ term: String, in others: Set<String>, _ language: String) -> Bool {
        others.contains(term) || (!AssistantText.isSpaceless(language) && others.contains { isSameWord(term, $0) })
    }

    /// À la terminaison près : « rein » et « reins », « varie » et « varient ».
    static func isSameWord(_ one: String, _ other: String) -> Bool {
        let shared = zip(one, other).prefix { $0 == $1 }.count
        let (short, long) = (min(one.count, other.count), max(one.count, other.count))
        return shared >= 4 ? long - shared <= 3 : shared == 3 && short == 3 && long == 4
    }

    /// Une phrase japonaise ou chinoise enchaîne souvent plusieurs affirmations : la virgule les sépare.
    private static func statements(_ raw: String, language: String) -> [AnswerPart] {
        AssistantText.isSpaceless(language) ? AnswerPart.clauses(raw, language: language) : AnswerPart.statements(raw, language: language)
    }
}
